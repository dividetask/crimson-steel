require 'dice_resolution'

# dice_resolution_design.md → Tell a Critical.
RSpec.describe 'DiceResolution.critical?' do
  let(:cfg) { DiceResolution::Config.new('Critical Ace Threshold' => 3, 'Critical Success Threshold' => 4) }

  def critical?(aces, degree, config = cfg)
    DiceResolution.critical?(ace_count: aces, degree_of_success: degree, cfg: config)
  end

  it 'is a Check with Aces enough and a Degree of Success enough' do
    expect(critical?(3, 4)).to be true
    expect(critical?(4, 7)).to be true
  end

  it 'is none short of the Aces' do
    expect(critical?(2, 9)).to be false
  end

  it 'is none short of the Degree of Success' do
    expect(critical?(5, 3)).to be false
  end

  it 'reads both thresholds from the config' do
    looser = DiceResolution::Config.new('Critical Ace Threshold' => 2, 'Critical Success Threshold' => 4)
    expect(critical?(2, 4, looser)).to be true
    expect(critical?(2, 4)).to be false
  end

  it 'has both thresholds in dice_resolution_config.yaml' do
    data = YAML.safe_load_file(DiceResolution::Config::DEFAULT_PATH)
    expect(data).to include('Critical Ace Threshold', 'Critical Success Threshold')
    expect(DiceResolution.config.critical_ace_threshold).to eq(data['Critical Ace Threshold'])
    expect(DiceResolution.config.critical_success_threshold).to eq(data['Critical Success Threshold'])
  end
end
