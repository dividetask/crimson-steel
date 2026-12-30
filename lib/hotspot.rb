require_relative 'data_dir'
require 'open3'
require 'json'
require 'fileutils'

# The server's own Wi-Fi hotspot (docs/project/hotspot.md): a network hosted
# by this computer's Wi-Fi card beside the Wi-Fi it is already on, for places
# whose Wi-Fi keeps devices apart. The DM switches it on the Status page.
#
# Starting it gives the Wi-Fi card a second interface (through the root helper
# bin/hotspot-setup installs once) and runs a NetworkManager hotspot on it;
# stopping removes both. The computer's own connection is left alone, except
# by the explicit "move" start, which reconnects it on another channel.
#
# The DM's choice is remembered: while the hotspot is enabled the keeper
# starts it when the server starts, and starts it again when it has stopped.
class Hotspot
  INTERFACE  = 'crimson0'.freeze
  CONNECTION = 'Crimson Steel hotspot'.freeze
  HELPER     = '/usr/local/sbin/crimson-steel-hotspot-if'.freeze
  # What this code needs of the helper; bin/hotspot-setup writes its VERSION.
  HELPER_VERSION = 3
  DATA_PATH  = DataDir.path('hotspot.json').freeze
  # The default name and password. Tracked, so every branch and checkout has
  # the same ones; data/hotspot.json, when there is one, takes their place.
  EXAMPLE_PATH = File.expand_path('../docs/project/hotspot.example.json', __dir__).freeze
  # The two files as the DM knows them, for messages.
  DEFAULTS_FILE = 'docs/project/hotspot.example.json'.freeze
  OWN_FILE      = 'data/hotspot.json'.freeze
  # Whether the DM has the hotspot enabled. Its own file: the server never
  # writes data/hotspot.json.
  STATE_PATH = DataDir.path('hotspot_state.json').freeze
  LOG_PATH   = File.expand_path('../device-logs/hotspot.log', __dir__).freeze
  # Past this many bytes the record is cut back to its newer half.
  LOG_LIMIT  = 400_000
  # Seconds between the keeper's looks, and its wait after a start that failed.
  KEEP_EVERY  = 15
  RETRY_AFTER = 60
  # Lines of the system log worth keeping when the hotspot fails or stops: its
  # interface, region changes, and the computer's own Wi-Fi coming and going.
  WATCHED = Regexp.union(/crimson0|Crimson Steel hotspot|nl80211|dnsmasq|regdom|regulatory|cfg80211|ath9k|ath:|deauth|disassoc/i,
                         /CTRL-EVENT-(?:CONNECTED|DISCONNECTED|REGDOM|CHANNEL|BEACON)|AP-(?:ENABLED|DISABLED|STA)/).freeze
  # A card whose PCIe link corrects errors logs three kernel lines for each,
  # many times a second: counted, not kept, or nothing else fits the excerpt.
  BUS_ERROR = Regexp.union(/PCIe Bus Error/, %r{error status/mask=}, /\h{4}:\h\h:\h\h\.\h:\s+\[\s*\d+\]\s+\w+/).freeze
  # Where to host when the card is on no network: the 2.4 GHz channels that do not overlap.
  FREE_CHANNELS = [2437, 2412, 2462].freeze
  SETUP = 'The one-time setup is missing or out of date: run `sudo bin/hotspot-setup` in a terminal.'.freeze
  # Asks NetworkManager whether this computer reaches the internet: full, limited, portal, none or unknown.
  CONNECTIVITY = %w[nmcli networking connectivity].freeze

  # Why the hotspot cannot start, worded for the DM. +kind+ :channel means
  # the "move" start may get around it.
  class Failure < StandardError
    attr_reader :kind

    def initialize(message, kind = nil)
      super(message)
      @kind = kind
    end
  end

  # Reads what `iw` says about a Wi-Fi card.
  module Wifi
    module_function

    # The lines indented under a heading of iw's output.
    def block(info, title)
      lines = info.to_s.lines
      at = lines.index { |l| l.strip == title } or return ''
      indent = lines[at][/\A\s*/].length
      lines[(at + 1)..].take_while { |l| l.strip.empty? || l[/\A\s*/].length > indent }.join
    end

    def modes(info)
      block(info, 'Supported interface modes:').scan(/^\s*\*\s*(\S.*?)\s*$/).flatten
    end

    # Each "valid interface combination": the interface types that may exist
    # together ([types, how many] per group), how many in total, on how many channels.
    def combinations(info)
      block(info, 'valid interface combinations:').split(/^\s*\*/).map { |c| c.gsub(/\s+/, ' ').strip }.reject(&:empty?).map do |c|
        { groups: c.scan(/#\{\s*([^}]*?)\s*\}\s*<=\s*(\d+)/).map { |types, max| [types.split(/\s*,\s*/), max.to_i] },
          total: c[/total <= (\d+)/, 1].to_i,
          channels: c[/#channels <= (\d+)/, 1].to_i }
      end
    end

    # How many channels the card can use while it is both on a network
    # ("managed") and hosting one ("AP"): 1 means the hotspot must share the
    # network's channel. nil when it cannot be both.
    def both_at_once(combos)
      combos.filter_map do |c|
        clients = c[:groups].select { |types, max| types.include?('managed') && max >= 1 }
        hosts   = c[:groups].select { |types, max| types.include?('AP') && max >= 1 }
        next unless c[:total] >= 2 && clients.product(hosts).any? { |a, b| !a.equal?(b) || a[1] >= 2 }

        [c[:channels], 1].max
      end.max
    end

    # { 2412 => '', 5260 => 'no IR, radar detection', … }: each frequency's restrictions.
    def frequencies(info)
      info.to_s.scan(/^\s*\*\s*(\d+)(?:\.\d+)?\s*MHz\s*\[\d+\]\s*(.*)$/).to_h do |mhz, rest|
        [mhz.to_i, rest.scan(/\(([^)]*)\)/).flatten.reject { |f| f.include?('dBm') }.join(', ')]
      end
    end

    # May the card start a network on a frequency with these restrictions?
    def hostable?(flags) = flags !~ /disabled|no ir|radar|passive/i

    # The channel an interface is on, from `iw dev <if> info`; nil when on none.
    def link(info)
      m = info.to_s.match(/^\s*channel (\d+) \((\d+)(?:\.\d+)? MHz\)/) or return nil
      { channel: m[1].to_i, mhz: m[2].to_i }
    end

    def channel(mhz)
      return 14 if mhz == 2484

      mhz < 3000 ? (mhz - 2407) / 5 : (mhz - 5000) / 5
    end

    # NetworkManager's name for the band.
    def band(mhz) = mhz < 3000 ? 'bg' : 'a'

    def band_name(mhz) = mhz < 3000 ? '2.4 GHz' : '5 GHz'

    # nmcli's terse rows: fields split on ":", a ":" inside a value written "\:".
    def terse(text)
      text.to_s.lines.map { |l| l.chomp.split(/(?<!\\):/, -1).map { |f| f.gsub(/\\(.)/, '\1') } }
    end
  end

  # Runs the system's commands and reads its files; scripted in the specs.
  class Shell
    # iw lives in sbin, which is not on every user's PATH.
    PATH = (%w[/usr/local/sbin /usr/sbin /sbin] + ENV.fetch('PATH', '').split(':')).uniq.freeze
    ENVIRONMENT = { 'LC_ALL' => 'C', 'PATH' => PATH.join(':') }.freeze
    Result = Struct.new(:out, :ok)

    def find(name) = PATH.map { |d| File.join(d, name) }.find { |f| File.file?(f) && File.executable?(f) }
    def tool?(name) = !find(name).nil?
    def exist?(path) = File.exist?(path)
    def glob(pattern) = Dir.glob(pattern)
    def read(path) = (File.read(path).strip rescue nil)
    def link(path) = (File.basename(File.readlink(path)) rescue nil)
    def pause(seconds) = sleep(seconds)

    # Never raises; a command that hangs is killed.
    def run(*cmd, timeout: 10)
      exe = find(cmd.first) or return Result.new("(#{cmd.first} is not installed)", false)
      Open3.popen2e(ENVIRONMENT, exe, *cmd.drop(1)) do |stdin, out, wait|
        stdin.close
        reader = Thread.new { out.read }
        reader.report_on_exception = false
        finished = wait.join(timeout)
        (Process.kill('KILL', wait.pid) rescue nil) unless finished
        text = reader.join(2) ? (reader.value rescue '').to_s : (reader.kill && '')
        finished ? Result.new(text, wait.value.success?) : Result.new("(no answer within #{timeout}s)", false)
      end
    rescue StandardError => e
      Result.new("(failed: #{e.message})", false)
    end
  end

  class << self
    def instance = (@instance ||= new)
    def reset! = (@instance = nil)

    # Looks after the hotspot for as long as the server runs (app.rb, config.ru).
    def keeper!(every: KEEP_EVERY, logger: $stderr)
      @keeper ||= Thread.new do
        loop do
          begin
            did = instance.keep
            logger&.puts("[hotspot] #{did}") if did
          rescue StandardError => e
            logger&.puts("[hotspot] keeper: #{e.class}: #{e.message}")
          end
          sleep every
        end
      end
    end
  end

  def initialize(shell: Shell.new, data_path: DATA_PATH, example_path: EXAMPLE_PATH, log_path: LOG_PATH,
                 state_path: STATE_PATH, clock: -> { Time.now })
    @shell = shell
    @data_path = data_path
    @example_path = example_path
    @log_path = log_path
    @state_path = state_path
    @clock = clock
    @lock = Mutex.new
    @journal = []
    @error = nil
    @movable = false
    @heard = Hash.new(0)
    @heard_lock = Mutex.new
  end

  # What the Status page shows. state is one of:
  #   :unsupported  no NetworkManager on this computer
  #   :needs_setup  bin/hotspot-setup has not been run (outdated: it has, before the helper changed)
  #   :off          not hosting (enabled: the DM wants it on, so the keeper is trying;
  #                 error: why the last start failed; movable: the "move" start may work;
  #                 nearby: networks this computer could join to get past a blocked channel)
  #   :on           hosting (enabled, ssid, password, address, phones on it,
  #                 heard: the searches and requests that reached the server over it,
  #                 and internet: whether this computer has any to share; nil when unknown)
  def status
    return { state: :unsupported } unless @shell.tool?('nmcli')
    return { state: :needs_setup, outdated: @shell.exist?(HELPER) } unless set_up?
    return { state: :off, enabled: enabled?, error: @error, movable: @movable, nearby: nearby } unless running?

    ssid, password = settings
    mark_up
    { state: :on, enabled: enabled?, ssid: ssid, password: password, address: address, phones: phones, internet: internet?,
      heard: @heard_lock.synchronize { { searches: @heard[:searches], requests: @heard[:requests], last: @heard_at } } }
  rescue Failure => e
    { state: :off, enabled: enabled?, error: e.message, movable: false, nearby: [] }
  end

  # Whether the DM has the hotspot enabled: remembered across restarts, so the
  # keeper starts it again by itself whenever the server starts.
  def enabled?
    File.exist?(@state_path) && JSON.parse(File.read(@state_path))['enabled'] == true
  rescue JSON::ParserError, SystemCallError
    false
  end

  # +move+: see #start.
  def enable(move: false)
    remember(true)
    @lock.synchronize { running? && !move ? status : start_locked(move, 'start') }
  end

  def disable
    remember(false)
    stop
  end

  # +move+: when the computer's Wi-Fi is on a channel the card may not host
  # on, reconnect it through an access point of the same network that is on
  # one it may. Only ever on the DM's explicit request.
  def start(move: false)
    @lock.synchronize { start_locked(move, 'start') }
  end

  def stop
    @lock.synchronize do
      attempt('stop') do
        teardown
        raise Failure, "The hotspot's interface could not be removed." if @shell.exist?(sys(INTERFACE))
      end
      @was_up = false
      @subnet = nil
      @devices = nil
      @connectivity = nil
      status
    end
  end

  # One look by the keeper: start the hotspot the DM has enabled when it is
  # not up, and hold the region while it is. Says what it did, in a few
  # words, or nil when there was nothing to do.
  def keep
    return unless set_up? && @lock.try_lock

    begin
      # A hotspot started before there was a checkbox counts as enabled.
      remember(true) if !File.exist?(@state_path) && running?
      return unless enabled?

      if running?
        mark_up
        hold_region || note_devices || note_internet
      elsif @retry_at.nil? || @clock.call >= @retry_at
        stopped = @was_up
        @was_up = false
        @subnet = nil
        @devices = nil
        @connectivity = nil
        start_locked(false, stopped ? 'start again: it had stopped by itself' : 'start: it is enabled', record_stop: stopped)
        @error ? "did not start: #{@error}" : "on#{' again' if stopped}: #{settings.first}"
      end
    ensure
      @lock.unlock
    end
  end

  # A search or a request reached the server from +ip+. Counted when it came
  # over the hotspot, so the card shows whether the phones on it get through.
  def heard(kind, ip)
    prefix = @subnet
    return unless prefix && ip.to_s.start_with?(prefix)

    @heard_lock.synchronize do
      @heard[kind] += 1
      @heard_at = @clock.call
    end
  end

  # What rejoins the hotspot, when +ip+ reached the server over it; else nil.
  # The app remembers it and, once the phone has left the hotspot, has Android
  # put it back (docs/project/hotspot.md, "When a phone drops off it"). Only a
  # phone on the hotspot is told, and that one has the password already.
  def join_for(ip)
    prefix = @subnet
    return nil unless prefix && ip.to_s.start_with?(prefix)

    ssid, password = settings
    { ssid: ssid, password: password, bssid: bssid }
  rescue Failure
    nil
  end

  # The access point's own address, which is its interface's.
  def bssid = @shell.read(sys(INTERFACE, 'address')).to_s.downcase[/\A(?:\h{2}:){5}\h{2}\z/]

  # The network's name and password: the defaults every checkout shares, or
  # what data/hotspot.json gives in their place (either one, or both). Nothing
  # writes these files, so the password changes only when the DM changes it,
  # and a phone that joined once rejoins by itself.
  def settings
    defaults = read_settings(@example_path, DEFAULTS_FILE)
    own = read_settings(@data_path, OWN_FILE)
    pick = ->(key) { own[key].to_s.strip.empty? ? [defaults[key].to_s, DEFAULTS_FILE] : [own[key].to_s, OWN_FILE] }
    ssid, ssid_from = pick.call('ssid')
    password, password_from = pick.call('password')
    ssid = ssid.strip
    raise Failure, "#{ssid_from}: the network name must be 1 to 32 characters." unless (1..32).cover?(ssid.bytesize)
    raise Failure, "#{password_from}: the password must be 8 to 63 plain characters." unless password.match?(/\A[\x20-\x7e]{8,63}\z/)

    [ssid, password]
  end

  private

  def remember(enabled)
    FileUtils.mkdir_p(File.dirname(@state_path))
    File.write("#{@state_path}.tmp", JSON.pretty_generate('enabled' => enabled) + "\n")
    File.rename("#{@state_path}.tmp", @state_path)
    @retry_at = nil
  end

  def start_locked(move, action, record_stop: false)
    attempt(action) do
      note_stop if record_stop
      bring_up(move)
    rescue Failure => e
      @movable = e.kind == :channel
      teardown
      raise
    end
    @retry_at = @error ? @clock.call + RETRY_AFTER : nil
    @heard_lock.synchronize { @heard.clear; @heard_at = nil } unless @error
    status
  end

  # Seen up: remember it, and which addresses are the hotspot's phones.
  def mark_up
    @was_up = true
    @subnet ||= address.to_s[/\A\d+\.\d+\.\d+\./]
  end

  def read_settings(path, name)
    return {} unless File.exist?(path)

    saved = JSON.parse(File.read(path))
    saved.is_a?(Hash) ? saved : raise(Failure, "#{name} must hold a name and a password.")
  rescue JSON::ParserError
    raise Failure, "#{name} is not valid JSON."
  end

  def set_up?
    @shell.tool?('iw') && @shell.read(HELPER).to_s[/^VERSION=(\d+)/, 1].to_i >= HELPER_VERSION
  end

  def sys(name, *rest) = File.join('/sys/class/net', name, *rest)

  def attempt(action)
    @journal = []
    @error = nil
    @movable = false
    @blocked = nil
    yield
  rescue Failure => e
    @error = e.message
  ensure
    write_log(action)
  end

  def bring_up(move)
    raise Failure, SETUP unless set_up?

    ssid, password = settings
    card = pick_card or raise Failure, 'This computer has no Wi-Fi card that can host a hotspot.'
    run('iw', 'dev', card[:name], 'link') if card[:link]
    mhz = host_frequency(card, move)
    @blocked = nil
    teardown
    mac = create_interface(card[:name])
    note_card_link
    wait_for_network_manager
    run('nmcli', 'device', 'set', INTERFACE, 'autoconnect', 'no')
    add_profile(ssid, password, mhz, mac)
    up = run('nmcli', '-w', '30', 'connection', 'up', 'id', CONNECTION, 'ifname', INTERFACE, timeout: 45)
    if up.ok && running?
      # In the record: a hotspot with no internet is one phones treat differently.
      run(*CONNECTIVITY)
      return
    end

    note_system_log if @log_path
    raise Failure, "The hotspot did not start#{detail(up)}.#{' The steps are in device-logs/hotspot.log.' if @log_path}"
  end

  # Wi-Fi cards that can host, each with what iw says about it and the channel it is on.
  def cards
    @shell.glob(sys('*', 'phy80211')).map { |p| File.basename(File.dirname(p)) }.reject { |n| n == INTERFACE }.sort.filter_map do |name|
      phy = @shell.read(sys(name, 'phy80211', 'name')) or next
      info = run('iw', 'phy', phy, 'info').out
      modes = Wifi.modes(info)
      next unless modes.empty? || modes.include?('AP')

      { name: name, phy: phy, info: info, driver: @shell.link(sys(name, 'device', 'driver')) || 'unknown driver',
        link: Wifi.link(run('iw', 'dev', name, 'info').out) }
    end
  end

  # A card that is on no network first: it can host on any channel.
  def pick_card = cards.min_by { |c| c[:link] ? 1 : 0 }

  # The frequency to host on. A card that is on a network must share its
  # channel. What iw does not say is tried anyway: the kernel has the last word.
  def host_frequency(card, move)
    known = Wifi.frequencies(card[:info])
    allowed = known.select { |_, flags| Wifi.hostable?(flags) }.keys
    link = card[:link]
    return FREE_CHANNELS.find { |f| allowed.include?(f) } || allowed.min || FREE_CHANNELS.first unless link

    combos = Wifi.combinations(card[:info])
    if Wifi.both_at_once(combos).nil? && (combos.any? || card[:info].include?('interface combinations are not supported'))
      raise Failure, "This Wi-Fi card (#{card[:driver]}) can host a hotspot only instead of its Wi-Fi connection, not beside it."
    end
    return link[:mhz] if allowed.include?(link[:mhz]) || !known.key?(link[:mhz])

    why = known[link[:mhz]]
    @blocked = { card: card[:name], allowed: allowed }
    tried = listen_only?(why)
    return link[:mhz] if tried && lift_listen_only(card, link[:mhz])

    unless move
      raise Failure.new("This computer's Wi-Fi is on channel #{link[:channel]} (#{Wifi.band_name(link[:mhz])}), where its card " \
                        "may not host#{" (#{why})" unless why.empty?}, and the hotspot has to share that channel." \
                        "#{' Setting the Wi-Fi region to "world" did not lift that.' if tried}", :channel)
    end
    move_connection(card, allowed)
  end

  # A channel the card may only listen on, not one that is off or kept for radar.
  def listen_only?(flags) = flags.match?(/no ir|passive/i) && !flags.match?(/radar|disabled/i)

  # A card sold for any country may only listen on 5 GHz, except on a channel
  # where it has heard an access point. Linux drops that exception while it
  # follows the country an access point announces; with the region set to
  # "world", its most cautious, the exception is back (docs/project/hotspot.md).
  # True when the card may now host on +mhz+.
  def lift_listen_only(card, mhz)
    run('iw', 'reg', 'get')
    world = run('sudo', '-n', HELPER, 'world')
    raise Failure, SETUP if !world.ok && world.out =~ /password|sudoers|not allowed|usage:/i

    lifted = false
    if world.ok
      10.times do
        @shell.pause(0.3)
        flags = Wifi.frequencies(run('iw', 'phy', card[:phy], 'info', quiet: true).out)[mhz]
        break lifted = true if flags && Wifi.hostable?(flags)
      end
      run('iw', 'reg', 'get')
    end
    note("after the region change, channel #{Wifi.channel(mhz)} #{lifted ? 'may be hosted on' : 'still may not be hosted on'}")
    lifted
  end

  # Other networks in range on channels the card may host on: with the
  # computer on one of them, the hotspot could start. For the DM's screen
  # only, so it is read outside the record.
  def nearby
    return [] unless @blocked

    list = @shell.run('nmcli', '-t', '-f', 'SSID,FREQ,SIGNAL', 'device', 'wifi', 'list', 'ifname', @blocked[:card], '--rescan', 'no')
    Wifi.terse(list.out).select { |r| r.length == 3 && !r[0].empty? && @blocked[:allowed].include?(r[1].to_i) }
        .sort_by { |r| -r[2].to_i }.map(&:first).uniq.first(6)
  end

  # Reconnect the computer's own Wi-Fi through an access point of the same
  # network on a frequency the card may host on. Nothing saved is changed: the
  # choice of access point lasts for this connection only. A listen-only
  # channel counts too, after an allowed one: once on it, the region "world"
  # lets the card host there (2026-12-14: a venue with access points on 56,
  # radar, and 48, listen-only).
  def move_connection(card, allowed)
    name = card[:name]
    liftable = Wifi.frequencies(card[:info]).select { |_, flags| listen_only?(flags) }.keys
    scan = run('nmcli', '-t', '-f', 'IN-USE,BSSID,SSID,FREQ,SIGNAL', 'device', 'wifi', 'list', 'ifname', name, '--rescan', 'yes',
               timeout: 30, private: true)
    rows = Wifi.terse(scan.out).select { |r| r.length == 5 }.map { |r| { now: r[0] == '*', bssid: r[1], ssid: r[2], mhz: r[3].to_i, signal: r[4].to_i } }
    here = rows.find { |r| r[:now] } or raise Failure, 'Could not see which network this computer is on.'
    same = rows.select { |r| r[:ssid] == here[:ssid] }
    target = same.select { |r| allowed.include?(r[:mhz]) }.max_by { |r| r[:signal] } ||
             same.select { |r| liftable.include?(r[:mhz]) }.max_by { |r| r[:signal] }
    note("same network seen on: #{same.map { |r| "#{r[:mhz]} MHz (signal #{r[:signal]})" }.join(', ')}")
    unless target
      on = same.map { |r| Wifi.channel(r[:mhz]) }.uniq.sort
      raise Failure, 'No access point of this network is on a channel the card may host on: here it is on ' \
                     "#{on.length > 1 ? "channels #{on[0..-2].join(', ')} and #{on.last}" : "channel #{on.first}"} only."
    end

    uuid = run('nmcli', '-g', 'GENERAL.CON-UUID', 'device', 'show', name).out.strip
    raise Failure, 'Could not see which connection this computer is using.' if uuid.empty?

    moved = run('nmcli', '-w', '40', 'connection', 'up', 'uuid', uuid, 'ifname', name, 'ap', target[:bssid], timeout: 55)
    link = Wifi.link(run('iw', 'dev', name, 'info').out)
    why =
      if !moved.ok then detail(moved)
      elsif !link then ': could not see which channel it joined'
      elsif allowed.include?(link[:mhz]) then return link[:mhz]
      elsif !liftable.include?(link[:mhz])
        ": it joined channel #{link[:channel]}, not #{Wifi.channel(target[:mhz])}"
      elsif lift_listen_only(card, link[:mhz]) then return link[:mhz]
      else ": it joined channel #{link[:channel]}, but the region \"world\" did not free that channel"
      end

    # Back to wherever NetworkManager would put it by itself.
    back = run('nmcli', '-w', '40', 'connection', 'up', 'uuid', uuid, 'ifname', name, timeout: 55)
    raise Failure, "This computer could not reconnect on a channel it may host on#{why}. " \
                   "#{back.ok ? 'It is back on its Wi-Fi.' : 'It may need reconnecting to its Wi-Fi.'}"
  end

  def create_interface(parent)
    added = run('sudo', '-n', HELPER, 'add', parent)
    raise Failure, SETUP if !added.ok && added.out =~ /password|sudoers|not allowed/i
    raise Failure, "The Wi-Fi card refused a second interface#{detail(added)}." unless added.ok

    added.out[/\b(?:\h{2}:){5}\h{2}\b/] or raise Failure, SETUP
  end

  # NetworkManager needs a moment to adopt a new interface.
  def wait_for_network_manager
    state = ''
    24.times do |try|
      state = Wifi.terse(run('nmcli', '-t', '-f', 'DEVICE,STATE', 'device', 'status', quiet: true).out).find { |r| r[0] == INTERFACE }&.at(1).to_s
      return note("NetworkManager has #{INTERFACE} as \"#{state}\" after #{try * 0.5}s") if state.start_with?('disconnected', 'connecting', 'connected')

      run('nmcli', 'device', 'set', INTERFACE, 'managed', 'yes') if state == 'unmanaged'
      @shell.pause(0.5)
    end
    note("NetworkManager still has #{INTERFACE} as \"#{state}\" after 12s")
    raise Failure, 'NetworkManager did not take up the new interface.'
  end

  def add_profile(ssid, password, mhz, mac)
    added = run('nmcli', 'connection', 'add', 'type', 'wifi', 'ifname', INTERFACE, 'con-name', CONNECTION,
                'autoconnect', 'no', 'ssid', ssid,
                '802-11-wireless.mode', 'ap',
                '802-11-wireless.band', Wifi.band(mhz), '802-11-wireless.channel', Wifi.channel(mhz).to_s,
                '802-11-wireless.cloned-mac-address', mac,
                '802-11-wireless-security.key-mgmt', 'wpa-psk',
                '802-11-wireless-security.proto', 'rsn',
                '802-11-wireless-security.pairwise', 'ccmp', '802-11-wireless-security.group', 'ccmp',
                '802-11-wireless-security.psk', password,
                'ipv4.method', 'shared', 'ipv6.method', 'disabled')
    raise Failure, "NetworkManager refused the hotspot's settings#{detail(added)}." unless added.ok
  end

  def teardown
    3.times do
      # The list names every network this computer has saved.
      break unless run('nmcli', '-t', '-f', 'NAME', 'connection', 'show', private: true).out.lines.map(&:chomp).include?(CONNECTION)

      run('nmcli', 'connection', 'down', 'id', CONNECTION)
      run('nmcli', 'connection', 'delete', 'id', CONNECTION)
    end
    run('sudo', '-n', HELPER, 'del') if @shell.exist?(sys(INTERFACE))
  end

  def device_field(field)
    run('nmcli', '-g', field, 'device', 'show', INTERFACE, quiet: true).out.strip
  end

  # NetworkManager can go on showing the hotspot as connected after the kernel
  # has stopped it, so the card itself is asked whether it is still hosting.
  def running?
    @shell.exist?(sys(INTERFACE)) && device_field('GENERAL.STATE').start_with?('100') &&
      device_field('GENERAL.CONNECTION') == CONNECTION && hosting?
  end

  def hosting?
    info = run('iw', 'dev', INTERFACE, 'info', quiet: true).out
    info.match?(/^\s*type AP\b/) && !Wifi.link(info).nil?
  end

  # The kernel takes the hotspot down about a minute after its channel turns
  # listen-only again, which happens when the computer's own Wi-Fi reconnects
  # and the access point's country takes over. Seen in time, setting the
  # region to "world" again keeps the hotspot up.
  def hold_region
    link = Wifi.link(run('iw', 'dev', INTERFACE, 'info', quiet: true).out) or return
    phy = @shell.read(sys(INTERFACE, 'phy80211', 'name')) or return
    flags = Wifi.frequencies(run('iw', 'phy', phy, 'info', quiet: true).out)[link[:mhz]]
    return unless flags && listen_only?(flags)

    held = false
    attempt('hold the region') do
      note("channel #{link[:channel]} is listen-only again (#{flags}): the region changed back")
      note_system_log
      held = lift_listen_only({ phy: phy }, link[:mhz])
    end
    held ? 'the region had changed back; set to "world" again' : 'the region changed back and could not be set again'
  end

  # A device joining or leaving goes into the record with what the system
  # logged at that moment: only that tells whether the access point dropped
  # the device or the device left by itself.
  def note_devices
    now = phones
    was = @devices
    @devices = now
    return if was.nil? || was == now

    change = "devices on the hotspot: #{was} to #{now}"
    attempt(change) do
      run('iw', 'dev', INTERFACE, 'station', 'dump')
      run(*CONNECTIVITY)
      note_card_link
      note_system_log('-1min')
    end
    change
  end

  # This computer's internet coming or going goes into the record too, with
  # what the system logged at that moment. A phone with mobile data on stops
  # sending its connections to a hotspot that has lost its internet
  # (docs/project/hotspot.md, "Without internet"), so a venue Wi-Fi that cuts
  # out shows at the table as phones losing the server.
  def note_internet
    now = run(*CONNECTIVITY, quiet: true).out.strip
    return if now.empty?

    was = @connectivity
    @connectivity = now
    return if was.nil? || was == now

    change = "this computer's internet: #{was} to #{now}"
    attempt(change) do
      run('iw', 'dev')
      note_card_link
      note_system_log('-1min')
    end
    change
  end

  # What the system shows when the hotspot is found stopped.
  def note_stop
    note("NetworkManager has #{INTERFACE} as \"#{device_field('GENERAL.STATE')}\"")
    run('iw', 'dev')
    run('iw', 'reg', 'get')
    note_system_log
  end

  def address = device_field('IP4.ADDRESS')[/\d+\.\d+\.\d+\.\d+/]

  # Whether this computer has internet for the hotspot to share, as
  # NetworkManager last found it; nil when it does not say. A phone with
  # mobile data on does not send its connections to a Wi-Fi that has none
  # (docs/project/hotspot.md, "Without internet").
  def internet?
    case run(*CONNECTIVITY, quiet: true).out.strip
    when 'full' then true
    when 'none', 'limited', 'portal' then false
    end
  end

  def phones = run('iw', 'dev', INTERFACE, 'station', 'dump', quiet: true).out.scan(/^Station /).length

  # --- The record of an attempt (device-logs/hotspot.log) --------------------

  # +private+: the output names other people's networks, so it is not kept.
  # +quiet+: a status read, not part of an attempt.
  def run(*cmd, timeout: 10, private: false, quiet: false)
    started = Time.now
    result = @shell.run(*cmd, timeout: timeout)
    unless quiet
      shown = cmd.each_cons(2).map { |before, arg| before.end_with?('.psk') ? '(hidden)' : arg }.unshift(cmd.first).join(' ')
      @journal << "$ #{shown}\n[#{result.ok ? 'ok' : 'FAILED'}, #{(Time.now - started).round(1)}s]\n#{private ? '(not kept)' : result.out.rstrip}"
    end
    result
  end

  def note(text) = @journal << "# #{text}"

  # The last line a failed command said, as ": …" for the end of a sentence.
  def detail(result)
    line = result.out.to_s.lines.map(&:strip).reject(&:empty?).last.to_s.sub(/\AError: /, '').sub(/\.\z/, '')
    line.empty? ? '' : ": #{line[0, 200]}"
  end

  # What the system logged lately about the Wi-Fi (WATCHED), oldest first.
  # Names in quotes are other networks' and other people's, so they go.
  def note_system_log(since = '-4min')
    logs = [%w[-u NetworkManager -u wpa_supplicant], %w[-k]].map do |which|
      @shell.run('journalctl', *which, '--since', since, '--no-pager', '-o', 'short', timeout: 10).out.lines
    end
    errors, kept = logs.flatten.grep(WATCHED).sort.partition { |line| line.match?(BUS_ERROR) }
    lines = kept.last(150).map do |line|
      line.gsub(/'[^']*'|"[^"]*"/) { |quoted| quoted[1..-2] == CONNECTION ? quoted : "#{quoted[0]}(hidden)#{quoted[0]}" }
          .sub(/(DHCP[A-Z]+\(\w+\) \S+ \S+) \S+$/, '\1')
    end
    note("system log, lines about the Wi-Fi:\n#{lines.join.rstrip}")
    note_bus_errors(errors, since) unless errors.empty?
  end

  def note_bus_errors(lines, since)
    count = lines.count { |line| line.include?('PCIe Bus Error') }
    kinds = lines.filter_map { |line| line[/severity=\w+, type=[\w ]+/] }.uniq
    note("the Wi-Fi card's PCIe link logged #{count} errors in the last #{since.delete('-').sub('min', ' min')}" \
         "#{" (#{kinds.join('; ')})" unless kinds.empty?}; their lines are left out")
  end

  # The card's own count of the errors its PCIe link corrected, and whether
  # the link saves power (ASPM), which is what usually causes them.
  def note_card_link
    device = sys(INTERFACE, 'device')
    counts = @shell.read(File.join(device, 'aer_dev_correctable')).to_s
    total  = counts[/TOTAL_ERR_COR (\d+)/, 1]
    saving = { 'L0s' => 'l0s_aspm', 'L1' => 'l1_aspm' }.filter_map do |name, file|
      value = @shell.read(File.join(device, 'link', file)) or next
      "#{name} #{value == '1' ? 'on' : 'off'}"
    end
    return if total.nil? && saving.empty?

    kinds = counts.scan(/^(\w+) (\d+)$/).reject { |name, n| name.start_with?('TOTAL') || n == '0' }.map { |name, n| "#{name} #{n}" }
    note("Wi-Fi card PCIe link: #{total || 'an unknown number of'} errors corrected since the computer started" \
         "#{" (#{kinds.join(', ')})" unless kinds.empty?}; power saving: #{saving.empty? ? 'not shown' : saving.join(', ')}")
  end

  # Each attempt is added to the end of the record.
  def write_log(action)
    return unless @log_path

    entry = ["=== #{@clock.call.strftime('%Y-%m-%d %H:%M:%S %z')} #{action}: #{@error || 'ok'}", '',
             *@journal.flat_map { |e| [e, ''] }, ''].join("\n")
    FileUtils.mkdir_p(File.dirname(@log_path))
    File.open(@log_path, 'a') { |f| f.write(redact(entry)) }
    return unless File.size(@log_path) > LOG_LIMIT

    newer = File.read(@log_path)[-(LOG_LIMIT / 2)..]
    File.write(@log_path, newer[(newer.index("\n=== ") || -1) + 1..])
  rescue StandardError => e
    warn "[hotspot] could not write #{@log_path}: #{e.class}: #{e.message}"
  end

  # MAC addresses and other networks' names stay out of the log.
  def redact(text)
    text.gsub(/\b(?:\h{2}:){5}\h{2}\b/, 'xx:xx:xx:xx:xx:xx')
        .gsub(/^(\s*ssid:?[ \t]+)\S.*$/i, '\1(hidden)')
        .gsub(/(ssid[=:]\s*)(?:'[^']*'|"[^"]*")/i, '\1(hidden)')
  end
end
