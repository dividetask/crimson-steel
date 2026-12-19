require 'spec_helper'
require 'creatures'
require 'feats'
require 'creature_sheet'
require 'dice_resolution'
require_relative '../../lib/action_flow'
require_relative '../creatures/fixtures'

# Methodical in the dice (feats.yaml → Skill Feats).
RSpec.describe 'Methodical in the dice' do
  fx = CreaturesFixtures

  def acc(record) = Creatures::Accessor.new(record)

  let(:feated) { fx.vex.merge(feats: [{ name: 'Methodical', grant: 'skill_feat', skill: 'larceny' }]) }

  it 'holds for its own Skill only, and its roll carries the Fumble Threshold' do
    a = acc(feated)
    expect([Feats.fumble_threshold(a, 'larceny'), Feats.fumble_threshold(a, 'stealth')]).to eq([3, nil])
    expect(CreatureSheet.skill_roll(a, 'larceny')).to include(fumble_threshold: 3)
    expect(CreatureSheet.skill_roll(a, 'stealth')).to include(fumble_threshold: 2)
  end

  it 'moves the Fumble line' do
    expect(DiceResolution.outcome_label(-2)).to eq('Fumble')
    expect(DiceResolution.outcome_label(-2, 3)).to eq('Failure')
    expect(DiceResolution.outcome_label(-3, 3)).to eq('Fumble')
    expect(DiceResolution.outcome_label(2, 3)).to eq('Success')
  end

  it "sets a combat builder Roll's Fumble Threshold for its Skill only" do
    flow = ActionFlow.new(kind: 'attack', actor_id: 9, actor_name: 'Vex', turn_key: 't', blob: nil, dm_started: true)
    attack = { 'id' => 'attacker', 'side' => 'supporting', 'creature_name' => 'Vex', 'roll_name' => 'Attack',
               'dice_count' => 3, 'tn' => 7, 'starting_value' => 0, 'bonus_penalty_list' => [] }
    sync = lambda do |traits|
      flow.sync!({ 'choices' => {}, 'step' => nil, 'rolls' => [attack] }, claimed: ->(_) { false }, traits: traits)
      flow.roll_tasks.first['roll']
    end
    expect(sync.call(->(_c, s) { s == 'martial' ? { fumble_threshold: 3 } : nil })).to include('fumble_threshold' => 3)
    expect(sync.call(->(_c, _s) { nil })).not_to have_key('fumble_threshold')
  end
end
