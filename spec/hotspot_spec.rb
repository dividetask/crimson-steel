require 'spec_helper'
require 'tmpdir'
require_relative '../lib/hotspot'

# The server's own hotspot (lib/hotspot.rb, docs/project/hotspot.md), driven
# here against a scripted system: no Wi-Fi card is touched.
RSpec.describe Hotspot do
  HELPER = Hotspot::HELPER
  CARD_MAC = 'a6:b1:c2:0d:ee:fe'.freeze

  # Stands in for the computer: files, tools, and an answer for each command.
  class FakeSystem
    attr_reader :commands, :files
    attr_accessor :tools

    def initialize
      @files = {}
      @links = {}
      @tools = %w[nmcli iw sudo journalctl]
      @commands = []
      @answers = []
    end

    def tool?(name) = @tools.include?(name)
    def exist?(path) = @files.keys.any? { |k| k == path || k.start_with?("#{path}/") }
    def glob(pattern) = @files.keys.flat_map { |k| k.split('/').each_index.map { |i| k.split('/')[0..i].join('/') } }.uniq.select { |k| File.fnmatch(pattern, k, File::FNM_PATHNAME) }
    def read(path) = @files[path]
    def link(path) = @links[path]
    def pause(_seconds) = nil
    def driver(card, name) = (@links["/sys/class/net/#{card}/device/driver"] = name)

    # The newest matching answer wins. A block gets the command's words.
    def on(matcher, out = '', ok = true, &block)
      @answers.unshift([matcher, block || ->(_) { [out, ok] }])
    end

    def run(*cmd, timeout: 10)
      line = cmd.join(' ')
      @commands << line
      _, answer = @answers.find { |matcher, _| matcher === line }
      out, ok = answer ? answer.call(cmd) : ['', true]
      Hotspot::Shell::Result.new(out.to_s, ok)
    end

    def ran?(matcher) = @commands.any? { |c| matcher === c }
  end

  def iw_info(combinations: one_channel, modes: %w[managed AP], ch48: ' (no IR)')
    <<~IW
      Wiphy phy0
      \tSupported interface modes:
      #{modes.map { |m| "\t\t * #{m}" }.join("\n")}
      \tBand 1:
      \t\tFrequencies:
      \t\t\t* 2412.0 MHz [1] (16.0 dBm)
      \t\t\t* 2437.0 MHz [6] (16.0 dBm)
      \t\t\t* 2462.0 MHz [11] (16.0 dBm)
      \t\t\t* 2467.0 MHz [12] (16.0 dBm) (no IR)
      \t\t\t* 2484.0 MHz [14] (disabled)
      \tBand 2:
      \t\tFrequencies:
      \t\t\t* 5180 MHz [36] (17.0 dBm)
      \t\t\t* 5240.0 MHz [48] (23.0 dBm)#{ch48}
      \t\t\t* 5260 MHz [52] (17.0 dBm) (no IR, radar detection)
      #{combinations}
      \tHT Capability overrides:
      \t\t * MCS: ff ff ff ff ff ff ff ff ff ff
    IW
  end

  let(:one_channel) do
    "\tvalid interface combinations:\n" \
      "\t\t * \#{ managed } <= 2048, \#{ AP, mesh point } <= 8, \#{ P2P-client, P2P-GO } <= 1,\n" \
      "\t\t   total <= 2048, #channels <= 1"
  end
  let(:two_channels) do
    "\tvalid interface combinations:\n" \
      "\t\t * \#{ managed } <= 1, \#{ AP, P2P-client, P2P-GO } <= 1, \#{ P2P-device } <= 1,\n" \
      "\t\t   total <= 3, #channels <= 2"
  end
  let(:one_at_a_time) do
    "\tvalid interface combinations:\n\t\t * \#{ managed, AP } <= 1,\n\t\t   total <= 1, #channels <= 1"
  end

  let(:dir) { Dir.mktmpdir }
  let(:default_password) { JSON.parse(File.read(Hotspot::EXAMPLE_PATH)).fetch('password') }
  let(:system) { FakeSystem.new }
  let(:hotspot) { described_class.new(shell: system, data_path: File.join(dir, 'hotspot.json'), log_path: File.join(dir, 'hotspot.log')) }
  let(:log) { File.read(File.join(dir, 'hotspot.log')) }

  # A set-up computer with one card, wlp1s0, on a network at +mhz+ (nil: on none).
  def computer(mhz: 2437, info: iw_info)
    system.files[HELPER] = "#!/bin/sh\nVERSION=#{Hotspot::HELPER_VERSION}\n"
    system.files['/sys/class/net/wlp1s0/phy80211/name'] = 'phy0'
    system.driver('wlp1s0', 'ath9k')
    @card_mhz = mhz
    @up = false
    system.on('iw phy phy0 info', info)
    system.on('iw dev wlp1s0 info') do
      text = "Interface wlp1s0\n\taddr a4:b1:c2:0d:ee:ff\n\tssid Venue Guest\n\ttype managed\n"
      text += "\tchannel #{Hotspot::Wifi.channel(@card_mhz)} (#{@card_mhz} MHz), width: 20 MHz, center1: #{@card_mhz} MHz\n" if @card_mhz
      [text, true]
    end
    system.on('nmcli -t -f NAME connection show') { [system.files.key?('profile') ? "Venue Guest\n#{Hotspot::CONNECTION}\n" : "Venue Guest\n", true] }
    system.on("sudo -n #{HELPER} add wlp1s0") do
      system.files['/sys/class/net/crimson0/phy80211/name'] = 'phy0'
      ["#{CARD_MAC}\n", true]
    end
    system.on("sudo -n #{HELPER} del") { system.files.delete('/sys/class/net/crimson0/phy80211/name'); ['', true] }
    system.on('nmcli -t -f DEVICE,STATE device status', "wlp1s0:connected\ncrimson0:disconnected\n")
    system.on(/\Anmcli connection add /) { system.files['profile'] = ''; ['Connection added', true] }
    system.on(/\Anmcli connection delete /) { system.files.delete('profile'); @up = false; ['', true] }
    system.on(/\Anmcli -w 30 connection up id /) { @up = true; ['Connection successfully activated', true] }
    system.on('nmcli -g GENERAL.STATE device show crimson0') { [@up ? '100 (connected)' : '30 (disconnected)', true] }
    system.on('nmcli -g GENERAL.CONNECTION device show crimson0') { [@up ? Hotspot::CONNECTION : '', true] }
    system.on('nmcli -g IP4.ADDRESS device show crimson0', "10.42.0.1/24\n")
    system.on('iw dev crimson0 station dump', "Station 11:22:33:44:55:66 (on crimson0)\n\tsignal: -40\nStation 11:22:33:44:55:77 (on crimson0)\n")
  end

  describe 'what the Status page is told' do
    it 'is unsupported without NetworkManager' do
      system.tools = []
      expect(hotspot.status).to eq(state: :unsupported)
    end

    it 'needs the setup until the helper and iw are there' do
      expect(hotspot.status).to eq(state: :needs_setup, outdated: false)
      computer
      system.tools = %w[nmcli sudo]
      expect(hotspot.status).to eq(state: :needs_setup, outdated: true)
    end

    it 'needs the setup again when the helper is older than this code' do
      computer
      system.files[HELPER] = "#!/bin/sh\nVERSION=#{Hotspot::HELPER_VERSION - 1}\n"
      expect(hotspot.status).to eq(state: :needs_setup, outdated: true)
      expect(hotspot.start).to eq(state: :needs_setup, outdated: true)
      expect(system.ran?(/sudo|connection add/)).to be(false)
    end

    it 'is off on a set-up computer, having run nothing that changes it' do
      computer
      expect(hotspot.status).to eq(state: :off, error: nil, movable: false, nearby: [])
      expect(system.commands).to be_empty
    end
  end

  describe 'starting' do
    it 'hosts beside the Wi-Fi connection, on its channel, and leaves that connection alone' do
      computer(mhz: 2437)
      status = hotspot.start
      expect(status).to include(state: :on, ssid: 'Crimson Steel', password: default_password, address: '10.42.0.1', phones: 2)

      add = system.commands.find { |c| c.start_with?('nmcli connection add ') }
      expect(add).to include('ifname crimson0', 'ssid Crimson Steel', '802-11-wireless.mode ap',
                             '802-11-wireless.band bg 802-11-wireless.channel 6',
                             "802-11-wireless.cloned-mac-address #{CARD_MAC}", 'ipv4.method shared', "psk #{status[:password]}")
      expect(system.ran?('nmcli device set crimson0 autoconnect no')).to be(true)
      expect(system.ran?(/ wlp1s0 .*\bap\b|connection up uuid/)).to be(false)
    end

    it 'shares a 5 GHz channel the card may host on' do
      computer(mhz: 5180)
      expect(hotspot.start).to include(state: :on)
      expect(system.commands.find { |c| c.start_with?('nmcli connection add ') }).to include('802-11-wireless.band a 802-11-wireless.channel 36')
    end

    it 'picks a free 2.4 GHz channel when the card is on no network' do
      computer(mhz: nil)
      expect(hotspot.start).to include(state: :on)
      expect(system.commands.find { |c| c.start_with?('nmcli connection add ') }).to include('802-11-wireless.band bg 802-11-wireless.channel 6')
    end

    it 'keeps the password out of the record, and MAC addresses and network names too' do
      computer
      password = hotspot.start[:password]
      expect(log).to include('Result: ok', '$ sudo -n', '802-11-wireless-security.psk (hidden)')
      expect(log).not_to include(password)
      expect(log).not_to match(/Venue|a4:b1|#{CARD_MAC}/)
    end

    it 'keeps the name of the network this computer is on out of the record' do
      computer
      system.on('iw dev wlp1s0 link', "Connected to aa:aa:aa:aa:aa:01 (on wlp1s0)\n\tSSID: Venue Guest\n\tfreq: 2437\n\tbeacon int: 100\n")
      hotspot.start
      expect(log).to include("\tbeacon int: 100", 'Connected to xx:xx:xx:xx:xx:xx')
      expect(log).not_to include('Venue Guest')
    end

    it 'uses the defaults every checkout shares, and writes no file of its own' do
      computer
      expect(hotspot.start.values_at(:ssid, :password)).to eq(['Crimson Steel', default_password])
      hotspot.stop
      again = described_class.new(shell: system, data_path: File.join(dir, 'hotspot.json'), log_path: File.join(dir, 'hotspot.log'))
      expect(again.start.values_at(:ssid, :password)).to eq(['Crimson Steel', default_password])
      expect(File.exist?(File.join(dir, 'hotspot.json'))).to be(false)
    end

    it 'ships defaults Wi-Fi accepts' do
      expect(default_password).to match(/\A[\x20-\x7e]{8,63}\z/)
      expect(hotspot.settings).to eq(['Crimson Steel', default_password])
    end

    it 'uses the name and password the DM wrote in data/hotspot.json' do
      computer
      File.write(File.join(dir, 'hotspot.json'), JSON.generate(ssid: 'Tavern', password: 'ale and dice'))
      expect(hotspot.start).to include(ssid: 'Tavern', password: 'ale and dice')
    end

    it 'takes from data/hotspot.json only what it gives' do
      File.write(File.join(dir, 'hotspot.json'), JSON.generate(password: 'ale and dice'))
      expect(hotspot.settings).to eq(['Crimson Steel', 'ale and dice'])
      File.write(File.join(dir, 'hotspot.json'), JSON.generate(ssid: 'Tavern', password: ''))
      expect(hotspot.settings).to eq(['Tavern', default_password])
    end

    it 'never replaces what the DM wrote, even when it cannot be used' do
      File.write(File.join(dir, 'hotspot.json'), '{"ssid": "Tavern", "passw')
      expect { hotspot.settings }.to raise_error(Hotspot::Failure, 'data/hotspot.json is not valid JSON.')
      expect(File.read(File.join(dir, 'hotspot.json'))).to eq('{"ssid": "Tavern", "passw')
    end

    it 'names the defaults file when the mistake is there' do
      bad = File.join(dir, 'example.json')
      File.write(bad, JSON.generate(ssid: 'Crimson Steel', password: 'short'))
      own = described_class.new(shell: system, data_path: File.join(dir, 'hotspot.json'), example_path: bad, log_path: File.join(dir, 'hotspot.log'))
      expect { own.settings }.to raise_error(Hotspot::Failure, 'docs/project/hotspot.example.json: the password must be 8 to 63 plain characters.')
    end

    it 'refuses a password Wi-Fi would not accept' do
      computer
      File.write(File.join(dir, 'hotspot.json'), JSON.generate(password: 'short'))
      expect(hotspot.start).to include(state: :off, error: 'data/hotspot.json: the password must be 8 to 63 plain characters.')
      expect(system.ran?(/sudo/)).to be(false)
    end

    it 'clears away what an earlier run left before starting again' do
      computer
      hotspot.start
      system.commands.clear
      expect(hotspot.start).to include(state: :on)
      expect(system.commands.index { |c| c.start_with?('nmcli connection delete') }).to be < system.commands.index { |c| c.start_with?('nmcli connection add') }
    end
  end

  describe 'when it cannot start' do
    it 'says the setup is missing, and changes nothing' do
      computer
      system.files.delete(HELPER)
      expect(hotspot.start).to eq(state: :needs_setup, outdated: false)
      expect(system.ran?(/sudo|connection add/)).to be(false)
    end

    it 'says the setup is out of date when sudo asks for a password' do
      computer
      system.on("sudo -n #{HELPER} add wlp1s0", 'sudo: a password is required', false)
      expect(hotspot.start).to include(state: :off, error: Hotspot::SETUP)
    end

    it 'says so when the card can host only instead of its connection' do
      computer(info: iw_info(combinations: one_at_a_time))
      expect(hotspot.start[:error]).to eq('This Wi-Fi card (ath9k) can host a hotspot only instead of its Wi-Fi connection, not beside it.')
      computer(info: iw_info(combinations: "\tinterface combinations are not supported"))
      expect(hotspot.start[:error]).to include('only instead of its Wi-Fi connection')
      expect(system.ran?(/sudo/)).to be(false)
    end

    it 'has no card to use when none can host' do
      computer(info: iw_info(modes: %w[managed monitor]))
      expect(hotspot.start[:error]).to eq('This computer has no Wi-Fi card that can host a hotspot.')
    end

    it 'explains a channel the card may not host on, and offers the move' do
      computer(mhz: 5260)
      status = hotspot.start
      expect(status).to include(state: :off, movable: true)
      expect(status[:error]).to eq("This computer's Wi-Fi is on channel 52 (5 GHz), where its card may not host " \
                                   '(no IR, radar detection), and the hotspot has to share that channel.')
      expect(system.ran?(/sudo|connection up|connection add/)).to be(false)
    end

    it 'lists the networks in range that this computer could join instead, on the DM\'s screen only' do
      computer(mhz: 5260)
      system.on(/\Anmcli -t -f SSID,FREQ,SIGNAL device wifi list ifname wlp1s0 --rescan no/,
                "Venue Guest:5260 MHz:80\nCafe Legacy:2437 MHz:40\nLibrary:2412 MHz:75\nLibrary:2462 MHz:60\n:2437 MHz:90\nFar Away:5180 MHz:30\n")
      status = hotspot.start
      expect(status[:nearby]).to eq(['Library', 'Cafe Legacy', 'Far Away'])
      expect(log).not_to match(/Library|Cafe Legacy|Far Away/)
    end

    it 'takes down what it put up when NetworkManager cannot start it, and says why' do
      computer
      system.on(/\Anmcli -w 30 connection up id /, "Error: Connection activation failed: 802.1X supplicant took too long to authenticate.\n", false)
      system.on(/\Ajournalctl /, "Dec 02 wpa_supplicant[1]: crimson0: Failed to start AP functionality\nDec 02 NetworkManager[2]: <info> device (wlp1s0): other news SSID='Venue Guest'\n")
      status = hotspot.start
      expect(status).to include(state: :off, movable: false)
      expect(status[:error]).to eq('The hotspot did not start: Connection activation failed: 802.1X supplicant took too long to authenticate. ' \
                                   'The steps are in device-logs/hotspot.log.')
      expect(system.files).not_to include('profile', '/sys/class/net/crimson0/phy80211/name')
      expect(log).to include('crimson0: Failed to start AP functionality')
      expect(log).not_to include('other news')
    end

    it 'keeps no record unless the server was asked to' do
      expect(Hotspot::LOG_PATH).to be_nil
      computer
      quiet = described_class.new(shell: system, data_path: File.join(dir, 'hotspot.json'), log_path: nil)
      system.on(/\Anmcli -w 30 connection up id /, "Error: Connection activation failed: no luck.\n", false)
      expect(quiet.start[:error]).to eq('The hotspot did not start: Connection activation failed: no luck.')
      expect(system.ran?(/journalctl/)).to be(false)
      expect(Dir.children(dir)).to be_empty
    end

    it 'gives up when NetworkManager never takes up the interface' do
      computer
      system.on('nmcli -t -f DEVICE,STATE device status', "wlp1s0:connected\ncrimson0:unavailable\n")
      expect(hotspot.start[:error]).to eq('NetworkManager did not take up the new interface.')
      expect(system.exist?('/sys/class/net/crimson0')).to be(false)
    end

    it 'tries anyway when iw says nothing about the channel or the combinations' do
      computer(mhz: 5745, info: "Wiphy phy0\n\tSupported interface modes:\n\t\t * managed\n\t\t * AP\n")
      expect(hotspot.start).to include(state: :on)
      expect(system.commands.find { |c| c.start_with?('nmcli connection add ') }).to include('802-11-wireless.band a 802-11-wireless.channel 149')
    end
  end

  describe 'a channel the card may only listen on' do
    # The card's answer changes once the region is "world".
    def card_on_channel_48(lifts:)
      computer(mhz: 5240)
      system.on('iw phy phy0 info') { [iw_info(ch48: @world && lifts ? '' : ' (no IR)'), true] }
      system.on("sudo -n #{HELPER} world") { @world = true; ['', true] }
      system.on('iw reg get') { [@world ? "global\ncountry 98: DFS-UNSET\n" : "global\ncountry US: DFS-FCC\n", true] }
    end

    it 'sets the region to "world" and hosts there once the card allows it' do
      card_on_channel_48(lifts: true)
      expect(hotspot.start).to include(state: :on)
      expect(system.commands.find { |c| c.start_with?('nmcli connection add ') }).to include('802-11-wireless.band a 802-11-wireless.channel 48')
      expect(system.commands.index("sudo -n #{HELPER} world")).to be < system.commands.index("sudo -n #{HELPER} add wlp1s0")
      expect(system.ran?(/connection up uuid/)).to be(false)
      expect(log).to include('country US: DFS-FCC', 'country 98: DFS-UNSET', 'after the region change, channel 48 may be hosted on')
    end

    it 'says so when that does not lift it, and still offers the move' do
      card_on_channel_48(lifts: false)
      status = hotspot.start
      expect(status).to include(state: :off, movable: true)
      expect(status[:error]).to eq("This computer's Wi-Fi is on channel 48 (5 GHz), where its card may not host (no IR), " \
                                   'and the hotspot has to share that channel. Setting the Wi-Fi region to "world" did not lift that.')
      expect(system.ran?(/ add wlp1s0|connection add/)).to be(false)
      expect(log).to include('after the region change, channel 48 still may not be hosted on')
    end

    it 'leaves the region alone on a channel kept for radar' do
      computer(mhz: 5260)
      hotspot.start
      expect(system.ran?(/ world\z/)).to be(false)
    end

    it 'asks for the setup when the helper will not do it' do
      card_on_channel_48(lifts: true)
      system.on("sudo -n #{HELPER} world", "usage: #{HELPER} check | add <wifi interface> | del", false)
      expect(hotspot.start).to include(state: :off, error: Hotspot::SETUP)
    end
  end

  describe 'the move start' do
    def networks(*rows) = system.on(/\Anmcli -t -f IN-USE,BSSID,SSID,FREQ,SIGNAL device wifi list ifname wlp1s0/, rows.join("\n") + "\n")

    before do
      computer(mhz: 5260)
      system.on('nmcli -g GENERAL.CON-UUID device show wlp1s0', "1b2c3d4e-0000-4000-8000-000000000001\n")
    end

    it 'reconnects through the strongest access point of the same network on a channel it may host on' do
      networks('*:AA\:AA\:AA\:AA\:AA\:01:Venue Guest:5260 MHz:70', ' :AA\:AA\:AA\:AA\:AA\:02:Venue Guest:2412 MHz:40',
               ' :AA\:AA\:AA\:AA\:AA\:03:Venue Guest:2462 MHz:55', ' :BB\:BB\:BB\:BB\:BB\:01:Someone Else:2437 MHz:90')
      system.on(/\Anmcli -w 40 connection up uuid \S+ ifname wlp1s0 ap /) { @card_mhz = 2462; ['', true] }
      expect(hotspot.start(move: true)).to include(state: :on)
      expect(system.ran?('nmcli -w 40 connection up uuid 1b2c3d4e-0000-4000-8000-000000000001 ifname wlp1s0 ap AA:AA:AA:AA:AA:03')).to be(true)
      expect(system.commands.find { |c| c.start_with?('nmcli connection add ') }).to include('802-11-wireless.band bg 802-11-wireless.channel 11')
      expect(log).to include('(not kept)').and include('same network seen on: 5260 MHz (signal 70), 2412 MHz (signal 40), 2462 MHz (signal 55)')
      expect(log).not_to match(/Someone Else|Venue Guest/)
    end

    it 'does not touch the connection when no such access point is in reach' do
      networks('*:AA\:AA\:AA\:AA\:AA\:01:Venue Guest:5260 MHz:70', ' :BB\:BB\:BB\:BB\:BB\:01:Someone Else:2437 MHz:90')
      expect(hotspot.start(move: true)).to include(state: :off, movable: false,
                                                   error: 'No access point of this network is on a channel the card may host on: ' \
                                                          'here it is on channel 52 only.')
      expect(system.ran?(/connection up/)).to be(false)
    end

    it 'does not touch the connection when it cannot tell which one is in use' do
      networks('*:AA\:AA\:AA\:AA\:AA\:01:Venue Guest:5260 MHz:70', ' :AA\:AA\:AA\:AA\:AA\:02:Venue Guest:2412 MHz:40')
      system.on('nmcli -g GENERAL.CON-UUID device show wlp1s0', "\n")
      expect(hotspot.start(move: true)[:error]).to eq('Could not see which connection this computer is using.')
      expect(system.ran?(/connection up/)).to be(false)
    end

    it 'puts the connection back when the move does not work' do
      networks('*:AA\:AA\:AA\:AA\:AA\:01:Venue Guest:5260 MHz:70', ' :AA\:AA\:AA\:AA\:AA\:02:Venue Guest:2412 MHz:40')
      system.on(/\Anmcli -w 40 connection up uuid \S+ ifname wlp1s0 ap /, 'Error: Connection activation failed: (53) The Wi-Fi network could not be found.', false)
      status = hotspot.start(move: true)
      expect(status[:error]).to eq('This computer could not reconnect on a channel it may host on: Connection activation failed: ' \
                                   '(53) The Wi-Fi network could not be found. It is back on its Wi-Fi.')
      expect(system.commands.last(12)).to include('nmcli -w 40 connection up uuid 1b2c3d4e-0000-4000-8000-000000000001 ifname wlp1s0')
      expect(system.ran?(/sudo|connection add/)).to be(false)
    end
  end

  describe 'stopping' do
    it 'removes the hotspot and its interface, and only those' do
      computer
      hotspot.start
      system.commands.clear
      expect(hotspot.stop).to eq(state: :off, error: nil, movable: false, nearby: [])
      expect(system.commands).to include("nmcli connection down id #{Hotspot::CONNECTION}", "nmcli connection delete id #{Hotspot::CONNECTION}", "sudo -n #{HELPER} del")
      expect(system.commands.grep(/wlp1s0/)).to be_empty
      expect(system.exist?('/sys/class/net/crimson0')).to be(false)
    end

    it 'is harmless when nothing is running' do
      computer
      expect(hotspot.stop).to eq(state: :off, error: nil, movable: false, nearby: [])
      expect(system.ran?(/sudo|connection d/)).to be(false)
    end

    it 'says so when the interface will not go' do
      computer
      hotspot.start
      system.on("sudo -n #{HELPER} del", 'sudo: a password is required', false)
      expect(hotspot.stop[:error]).to eq("The hotspot's interface could not be removed.")
    end
  end

  describe Hotspot::Wifi do
    it 'reads the supported modes without running into the next heading' do
      expect(described_class.modes(iw_info(modes: %w[IBSS managed AP AP/VLAN monitor]))).to eq(%w[IBSS managed AP AP/VLAN monitor])
    end

    it 'tells whether a card can be on a network and host one at once, and on how many channels' do
      both = ->(combos) { described_class.both_at_once(described_class.combinations(iw_info(combinations: combos))) }
      expect(both.call(one_channel)).to eq(1)
      expect(both.call(two_channels)).to eq(2)
      expect(both.call(one_at_a_time)).to be_nil
      expect(both.call("\tinterface combinations are not supported")).to be_nil
    end

    it 'reads each frequency with its restrictions, in either of iw\'s spellings' do
      expect(described_class.frequencies(iw_info)).to eq(
        2412 => '', 2437 => '', 2462 => '', 2467 => 'no IR', 2484 => 'disabled', 5180 => '', 5240 => 'no IR', 5260 => 'no IR, radar detection'
      )
      expect([''].map { |f| described_class.hostable?(f) }).to eq([true])
      expect(['no IR', 'disabled', 'radar detection', 'passive scanning'].map { |f| described_class.hostable?(f) }).to eq([false] * 4)
    end

    it 'reads the channel an interface is on' do
      expect(described_class.link("Interface wlp1s0\n\ttype managed\n\tchannel 36 (5180 MHz), width: 80 MHz, center1: 5210 MHz\n")).to eq(channel: 36, mhz: 5180)
      expect(described_class.link("Interface wlp1s0\n\ttype managed\n")).to be_nil
    end

    it 'turns a frequency into NetworkManager\'s band and channel' do
      expect([2412, 2437, 2462, 2484, 5180, 5745].map { |f| [described_class.band(f), described_class.channel(f)] })
        .to eq([['bg', 1], ['bg', 6], ['bg', 11], ['bg', 14], ['a', 36], ['a', 149]])
    end

    it 'splits nmcli\'s terse rows on the colons that are not part of a value' do
      expect(described_class.terse("*:AA\\:BB\\:CC\\:DD\\:EE\\:FF:Cafe\\: Guest:2437 MHz:55\n :11\\:22\\:33\\:44\\:55\\:66::5180 MHz:20\n"))
        .to eq([['*', 'AA:BB:CC:DD:EE:FF', 'Cafe: Guest', '2437 MHz', '55'], [' ', '11:22:33:44:55:66', '', '5180 MHz', '20']])
    end
  end

  describe Hotspot::Shell do
    it 'answers for a missing tool and kills a command that hangs, without raising' do
      shell = described_class.new
      expect(shell.run('no-such-tool-here').to_a).to eq(['(no-such-tool-here is not installed)', false])
      expect(shell.run('sleep', '30', timeout: 0.3).to_a).to eq(['(no answer within 0.3s)', false])
      expect(shell.run('sh', '-c', 'echo out; echo err >&2; exit 3').to_a).to eq(["out\nerr\n", false])
    end
  end
end
