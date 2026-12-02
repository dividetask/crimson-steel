require 'open3'
require 'etc'

# TEMPORARY — remove once the hotspot design is settled.
#
# A read-only look at what this machine's Wi-Fi can do: can the card host a
# hotspot, and can it do that while staying on the Wi-Fi it is connected to?
# Every command here only reads (nmcli, iw, bluetoothctl show, systemctl
# is-active, lspci, /sys), so nothing is changed and there is nothing to undo.
# The report goes to device-logs/hotspot-probe.log and the verdict to the
# console. MAC addresses and network names are left out of both.
module HotspotProbe
  FILE = 'hotspot-probe.log'.freeze
  # iw lives in sbin, which is not on every user's PATH (Debian).
  PATH = (%w[/usr/local/sbin /usr/sbin /sbin] + ENV.fetch('PATH', '').split(':')).uniq.freeze
  ENVIRONMENT = { 'LC_ALL' => 'C', 'PATH' => PATH.join(':') }.freeze
  SERVICES = %w[NetworkManager wpa_supplicant iwd firewalld ufw nftables bluetooth].freeze
  TOOLS = %w[nmcli iw dnsmasq hostapd bluetoothctl].freeze

  module_function

  # Runs in the background so the server never waits on it or fails with it.
  def start(dir:, logger: $stderr)
    Thread.new do
      text, verdicts = report
      path = File.join(dir, FILE)
      File.write(path, text)
      logger&.puts("[hotspot probe] read-only check of this machine's Wi-Fi; nothing was changed.")
      verdicts.each { |v| logger&.puts("[hotspot probe] #{v}") }
      logger&.puts("[hotspot probe] full report: #{path}")
    rescue StandardError => e
      logger&.puts("[hotspot probe] skipped: #{e.class}: #{e.message}")
    end
  end

  # [the report text, the verdict lines].
  def report(now: Time.now, sys: '/sys/class/net')
    cards = wifi_interfaces(sys).map { |name| card(name, sys) }
    verdicts = cards.empty? ? ['No Wi-Fi card found.'] : cards.map { |c| "#{c[:name]} (#{c[:driver]}): #{c[:verdict]}" }
    out = ['Crimson Steel hotspot probe: read-only, nothing on this machine was changed.',
           "Taken: #{now.strftime('%Y-%m-%d %H:%M:%S %z')}",
           "System: #{os_name}; #{Etc.uname.values_at(:sysname, :release, :machine).join(' ')}"]
    section(out, 'Verdict', verdicts.join("\n"))
    section(out, 'Tools', TOOLS.map { |t| "#{t}: #{tool(t) || 'not installed'}" }.join("\n"))
    section(out, 'nmcli --version', run('nmcli', '--version'))
    section(out, 'Services', SERVICES.map { |s| "#{s}: #{run('systemctl', 'is-active', s).strip}" }.join("\n"))
    section(out, 'nmcli device status', run('nmcli', '-t', '-f', 'DEVICE,TYPE,STATE', 'device', 'status'))
    section(out, 'nmcli general permissions', run('nmcli', 'general', 'permissions'))
    cards.each do |c|
      section(out, "#{c[:name]}: card", "driver: #{c[:driver]}\nphy: #{c[:phy]}\n#{c[:ids]}")
      section(out, "#{c[:name]}: nmcli WIFI-PROPERTIES", c[:nm])
      section(out, "#{c[:name]}: iw dev info", run('iw', 'dev', c[:name], 'info'))
      section(out, "#{c[:name]}: iw dev link", run('iw', 'dev', c[:name], 'link'))
      section(out, "#{c[:name]}: iw phy #{c[:phy]} info", c[:info] || '(no answer from iw)')
    end
    section(out, 'iw reg get', run('iw', 'reg', 'get'))
    pci = run('lspci', '-nn')
    section(out, 'lspci (network)', pci.start_with?('(') ? pci : pci.lines.grep(/network|wireless|802\.11|wi-?fi|bluetooth/i).join)
    section(out, 'bluetoothctl show', run('bluetoothctl', 'show'))
    [redact(out.join("\n")) + "\n", verdicts]
  end

  def section(out, title, body)
    out << '' << "== #{title} ==" << body.to_s.rstrip
  end

  def wifi_interfaces(sys)
    Dir.glob(File.join(sys, '*', 'phy80211')).map { |p| File.basename(File.dirname(p)) }.sort
  end

  def card(name, sys)
    dir   = File.join(sys, name)
    phy   = (File.read(File.join(dir, 'phy80211', 'name')).strip rescue '?')
    iw    = run('iw', 'phy', phy, 'info')
    info  = iw.include?('Supported interface modes') ? iw : nil
    nm    = run('nmcli', '-f', 'WIFI-PROPERTIES', 'device', 'show', name)
    { name: name, phy: phy, info: info, nm: nm,
      driver: (File.basename(File.readlink(File.join(dir, 'device', 'driver'))) rescue '?'),
      ids: (File.read(File.join(dir, 'device', 'uevent')).lines.grep(/\A(PCI_ID|PCI_SUBSYS_ID|PRODUCT|DRIVER)=/).join rescue ''),
      verdict: verdict(info, nm_ap: nm[/WIFI-PROPERTIES\.AP:\s*(\w+)/, 1]) }
  end

  # --- Reading iw's answer -------------------------------------------------

  # What the card can do, in a sentence. +info+ is `iw phy <phy> info`, nil without iw.
  def verdict(info, nm_ap: nil)
    return "cannot tell: iw gave no answer#{" (NetworkManager says hotspot mode: #{nm_ap})" if nm_ap}" if info.nil?
    return 'cannot host a hotspot (no AP mode)' unless modes(info).include?('AP')

    case both_at_once(combinations(info))
    when nil then 'can host a hotspot, but only instead of its Wi-Fi connection, not alongside it'
    when 1   then 'can host a hotspot and stay on Wi-Fi, on the same channel as that network'
    else          'can host a hotspot and stay on Wi-Fi, on any channel'
    end
  end

  # The lines indented under a heading of iw's output.
  def block(info, title)
    lines = info.lines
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

  # How many channels the card can use while it is both on a Wi-Fi network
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

  # --- Plumbing --------------------------------------------------------------

  def redact(text)
    text.gsub(/\b(?:\h{2}:){5}\h{2}\b/, 'xx:xx:xx:xx:xx:xx')
        .gsub(/^(\s*(?:ssid|name|alias):?[ \t]+)\S.*$/i, '\1(hidden)')
  end

  def os_name
    File.read('/etc/os-release')[/^PRETTY_NAME="?([^"\n]*)/, 1] || 'unknown system'
  rescue SystemCallError
    'unknown system'
  end

  def tool(name)
    PATH.map { |d| File.join(d, name) }.find { |f| File.file?(f) && File.executable?(f) }
  end

  # A command's output, or why there is none. Never raises; a hung command is killed.
  def run(name, *args, timeout: 6)
    exe = tool(name) or return "(#{name} is not installed)"
    Open3.popen2e(ENVIRONMENT, exe, *args) do |stdin, out, wait|
      stdin.close
      reader = Thread.new { out.read }
      reader.report_on_exception = false
      finished = wait.join(timeout)
      (Process.kill('KILL', wait.pid) rescue nil) unless finished
      # Killed, its pipe closes and the read ends; a reader still stuck is dropped.
      text = reader.join(2) ? (reader.value rescue '').to_s : (reader.kill && '')
      finished ? text : "(#{name} did not answer within #{timeout}s)"
    end
  rescue StandardError => e
    "(#{name} failed: #{e.message})"
  end
end
