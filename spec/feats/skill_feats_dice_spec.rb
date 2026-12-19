require 'spec_helper'
require 'creatures'
require 'feats'
require 'creature_sheet'
require 'dice_resolution'
require_relative '../../lib/action_flow'
require_relative '../creatures/fixtures'

# Fortune's Favor and Methodical in the dice (feats.yaml → Skill Feats).
RSpec.describe "Fortune's Favor and Methodical in the dice" do
  fx = CreaturesFixtures

  def acc(record) = Creatures::Accessor.new(record)

  let(:vex) { fx.vex }
  let(:feated) do
    vex.merge(feats: [{ name: "Fortune's Favor", grant: 'skill_feat', skill: 'stealth' },
                      { name: 'Methodical', grant: 'skill_feat', skill: 'larceny' }])
  end

  it 'each holds for its own Skill only' do
    a = acc(feated)
    expect([Feats.fortune(a, 'stealth'), Feats.fortune(a, 'larceny')]).to eq([1, 0])
    expect([Feats.fumble_threshold(a, 'larceny'), Feats.fumble_threshold(a, 'stealth')]).to eq([3, nil])
  end

  it "a Skill's roll carries its Luck and Fumble Threshold" do
    a = acc(feated)
    expect(CreatureSheet.skill_roll(a, 'stealth')).to include(luck: 1, fumble_threshold: 2)
    expect(CreatureSheet.skill_roll(a, 'larceny')).to include(luck: 0, fumble_threshold: 3)
  end

  it 'Methodical moves the Fumble line' do
    expect(DiceResolution.outcome_label(-2)).to eq('Fumble')
    expect(DiceResolution.outcome_label(-2, 3)).to eq('Failure')
    expect(DiceResolution.outcome_label(-3, 3)).to eq('Fumble')
    expect(DiceResolution.outcome_label(2, 3)).to eq('Success')
  end

  describe 'in a combat builder Roll' do
    let(:flow) { ActionFlow.new(kind: 'attack', actor_id: 9, actor_name: 'Vex', turn_key: 't', blob: nil, dm_started: true) }
    let(:traits) { ->(_cid, skill) { skill == 'martial' ? { luck: 1, fumble_threshold: 3 } : nil } }

    def sync(flow, roll, traits)
      flow.sync!({ 'choices' => {}, 'step' => nil, 'rolls' => [roll] }, claimed: ->(_) { false }, traits: traits)
      flow.roll_tasks.first['roll']
    end

    def attack(pos: 0, neg: 0)
      net = pos - neg
      { 'id' => 'attacker', 'side' => 'supporting', 'creature_name' => 'Vex', 'roll_name' => 'Attack', 'dice_count' => 3,
        'tn' => 7, 'starting_value' => 0, 'bonus_penalty_list' => [], 'luck_pos' => pos, 'luck_neg' => neg,
        'positive_reroll' => [net, 0].max, 'negative_reroll' => [-net, 0].max }
    end

    it 'adds the Luck without stacking, then the hampering cancels it' do
      expect(sync(flow, attack, traits)).to include('positive_reroll' => 1, 'fumble_threshold' => 3)
      expect(sync(flow, attack(pos: 2), traits)).to include('positive_reroll' => 2)
      expect(sync(flow, attack(neg: 1), traits)).to include('positive_reroll' => 0, 'negative_reroll' => 0)
      expect(sync(flow, attack(neg: 2), traits)).to include('positive_reroll' => 0, 'negative_reroll' => 1)
    end

    it 'leaves a Roll of another Skill alone' do
      spec = sync(flow, attack, ->(_c, _s) { nil })
      expect(spec).to include('positive_reroll' => 0)
      expect(spec).not_to have_key('fumble_threshold')
    end
  end
end
