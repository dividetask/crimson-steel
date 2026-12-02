require 'spec_helper'
require 'tmpdir'
require_relative '../lib/hotspot_probe'

# TEMPORARY, with lib/hotspot_probe.rb.
RSpec.describe HotspotProbe do
  def iw(modes, combinations)
    <<~IW
      Wiphy phy0
      \twiphy index: 0
      \tSupported interface modes:
      #{modes.map { |m| "\t\t * #{m}" }.join("\n")}
      \tBand 1:
      \t\tFrequencies:
      \t\t\t* 2412 MHz [1] (22.0 dBm)
      #{combinations}
      \tHT Capability overrides:
      \t\t * MCS: ff ff ff ff ff ff ff ff ff ff
    IW
  end

  let(:two_channels) do
    "\tvalid interface combinations:\n" \
      "\t\t * \#{ managed } <= 1, \#{ AP, P2P-client, P2P-GO } <= 1, \#{ P2P-device } <= 1,\n" \
      "\t\t   total <= 3, #channels <= 2"
  end
  let(:one_channel) do
    "\tvalid interface combinations:\n" \
      "\t\t * \#{ managed } <= 2048, \#{ AP, mesh point } <= 8, \#{ IBSS } <= 1,\n" \
      "\t\t   total <= 2048, #channels <= 1"
  end
  let(:one_at_a_time) do
    "\tvalid interface combinations:\n\t\t * \#{ managed, AP } <= 1,\n\t\t   total <= 1, #channels <= 1"
  end

  it 'reads the supported modes without running into the next heading' do
    expect(described_class.modes(iw(%w[IBSS managed AP AP/VLAN monitor], two_channels))).to eq(%w[IBSS managed AP AP/VLAN monitor])
  end

  it 'says a card can host and stay on Wi-Fi on any channel' do
    expect(described_class.verdict(iw(%w[managed AP P2P-GO], two_channels))).to eq('can host a hotspot and stay on Wi-Fi, on any channel')
  end

  it 'says when the hotspot must share the Wi-Fi network\'s channel' do
    expect(described_class.verdict(iw(%w[managed AP], one_channel)))
      .to eq('can host a hotspot and stay on Wi-Fi, on the same channel as that network')
  end

  it 'says when a card can only do one at a time' do
    alone = 'can host a hotspot, but only instead of its Wi-Fi connection, not alongside it'
    expect(described_class.verdict(iw(%w[managed AP], one_at_a_time))).to eq(alone)
    expect(described_class.verdict(iw(%w[managed AP], "\tinterface combinations are not supported"))).to eq(alone)
  end

  it 'does not mistake AP/VLAN for hotspot mode' do
    expect(described_class.verdict(iw(%w[managed AP/VLAN monitor], two_channels))).to eq('cannot host a hotspot (no AP mode)')
  end

  it 'says so when iw gave no answer' do
    expect(described_class.verdict(nil, nm_ap: 'yes')).to eq('cannot tell: iw gave no answer (NetworkManager says hotspot mode: yes)')
    expect(described_class.verdict(nil)).to eq('cannot tell: iw gave no answer')
  end

  it 'leaves MAC addresses and network names out' do
    text = "Interface wlp1s0\n\taddr a4:b1:c2:0d:ee:ff\n\tssid Venue Guest\n\ttype managed\n" \
           "Connected to 00:11:22:33:44:55 (on wlp1s0)\n\tSSID: Venue Guest\n\tfreq: 5180\n\tName: tardis\n"
    out = described_class.redact(text)
    expect(out).not_to match(/Venue|tardis|a4:b1|00:11/)
    expect(out).to include("\tfreq: 5180", "\ttype managed", 'Connected to xx:xx:xx:xx:xx:xx')
  end

  it 'reports on a machine with no Wi-Fi card and none of the tools, without failing' do
    Dir.mktmpdir do |dir|
      text, verdicts = described_class.report(sys: dir)
      expect(verdicts).to eq(['No Wi-Fi card found.'])
      expect(text).to include('nothing on this machine was changed', '== Verdict ==', '== Tools ==')
    end
  end

  it 'reads a card from /sys' do
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, 'wlp1s0', 'phy80211'))
      File.write(File.join(dir, 'wlp1s0', 'phy80211', 'name'), "phy0\n")
      allow(described_class).to receive(:run).and_return('(not installed)')
      allow(described_class).to receive(:run).with('iw', 'phy', 'phy0', 'info').and_return(iw(%w[managed AP], two_channels))
      _text, verdicts = described_class.report(sys: dir)
      expect(verdicts).to eq(['wlp1s0 (?): can host a hotspot and stay on Wi-Fi, on any channel'])
    end
  end

  it 'kills a command that hangs' do
    stub_const('HotspotProbe::PATH', ['/bin', '/usr/bin'])
    expect(described_class.run('sleep', '30', timeout: 0.3)).to eq('(sleep did not answer within 0.3s)')
  end
end
