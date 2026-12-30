require 'spec_helper'
require_relative '../lib/dice_resolution'
require_relative '../lib/server_builder'

# docs/project/action_flow.md → On the server: the builder's steps, as the
# page's builder plays them (public/js/ui/actionBuilder.js).
RSpec.describe ServerBuilder do
  def roll(id, side, bpl = [])
    { id: id, side: side, creature_name: id.capitalize, roll_name: id, die_size: 10, base_tn: 5, tn: 5, starting_value: 0,
      bonus_penalty_list: bpl, dice_count: 3, speed: 0 }
  end

  let(:blob) do
    { title: 'Attack', kind: 'test',
      rolls: [roll('attacker', 'supporting', [['Competency', 2, 'Martial']]), roll('defender', 'opposing').merge(excluded: true)],
      steps: [
        { key: 'target', label: 'Target',
          options: [{ value: 7, key: 7, label: 'Wolf', patch: { set_name: [{ id: 'defender', creature_name: 'Wolf' }] } },
                    { value: 8, key: 8, label: 'Gone', disabled: true }] },
        { key: 'action', label: 'Action',
          options: [{ value: 'Sword|4', key: 'Sword', label: '4', patch: { set_dice: [{ id: 'attacker', count: 4 }] } }] },
        { key: 'defense', label: 'Defense', options_by: %w[target action],
          options_map: { '7|Sword' => [
            { value: 'none', label: 'No defense', patch: { set_excluded: [{ id: 'defender', excluded: true }] } },
            { value: 'dodge|2', label: '2',
              patch: { set_excluded: [{ id: 'defender', excluded: false }], set_dice: [{ id: 'defender', count: 2 }],
                       set_bpl: [{ id: 'defender', bonus_penalty_list: [['Circumstance', 1, 'High ground']] }] } }
          ] } },
        { key: 'luck:dm', label: 'Luck', dynamic: 'luck', heading: 'DM',
          luck: { source: { id: nil, sid: 'dm', label: 'DM', amount: 2, penalty: true, title: 'Luck' },
                  targets: [{ roll_id: 'attacker', label: 'Attack' }, { roll_id: 'defender', label: 'Defense' }] } }
      ] }
  end
  subject(:b) { described_class.new(blob) }

  it 'starts on the first step and takes only what that step offers' do
    expect(b.active_step['key']).to eq('target')
    expect(b.pick('action', 'Sword|4')).to be(false)
    expect(b.pick('target', 8)).to be(false)
    expect(b.pick('target', 99)).to be(false)
    expect(b.pick('target', 7)).to be(true)
    expect(b.roll('defender')['creature_name']).to eq('Wolf')
  end

  it 'makes a lone automatic option by itself' do
    blob[:steps][1][:options][0][:auto] = true
    b.pick('target', 7)
    expect(b.active_step['key']).to eq('defense')
    expect(b.roll('attacker')['dice_count']).to eq(4)
  end

  it "offers a step's options by the choices before it, and applies its patches" do
    b.pick('target', 7)
    b.pick('action', 'Sword|4')
    expect(b.sync_state['step']['options'].map { |o| o['value'] }).to eq(%w[none dodge|2])
    b.pick('defense', 'dodge|2')
    expect(b.in_play.map { |r| r['id'] }).to eq(%w[attacker defender])
    expect(b.roll('defender')['dice_count']).to eq(2)
  end

  it "crosses each Roll's Bonuses to the other side as Penalties (check_resolution)" do
    b.replay([['target', 7], ['action', 'Sword|4'], ['defense', 'dodge|2']])
    own = DiceResolution.compute_target_number([['Competency', 2, 'Martial'], ['Circumstance', -1, 'x']])[:tn]
    expect(b.roll('attacker')['tn']).to eq(own)
    theirs = DiceResolution.compute_target_number([['Circumstance', 1, 'High ground'], ['Competency', -2, 'x']])[:tn]
    expect(b.roll('defender')['tn']).to eq(theirs)
  end

  it "replaces a Roll's Circumstance with the one the DM set" do
    b.replay([['target', 7], ['action', 'Sword|4'], ['defense', 'none']])
    plain = b.roll('attacker')['tn']
    b.circumstances = { 'attacker' => -3 }
    expect(b.roll('attacker')['tn']).to eq(DiceResolution.compute_target_number([['Competency', 2, 'x'], ['Circumstance', -3, 'DM']])[:tn])
    b.circumstances = {}
    expect(b.roll('attacker')['tn']).to eq(plain)
  end

  it 'asks Luck last, on the Rolls in play, and turns it into rerolls' do
    b.replay([['target', 7], ['action', 'Sword|4'], ['defense', 'dodge|2']])
    expect(b.active_step['key']).to eq('luck:dm')
    # The flow turns these into the options it asks (ActionFlow#sync!).
    expect(b.sync_state['step']['luck']['targets']).to eq([{ 'roll_id' => 'attacker', 'label' => 'Attacker’s attacker', 'cap' => 2 },
                                                            { 'roll_id' => 'defender', 'label' => 'Wolf’s defender', 'cap' => 2 }])
    expect(b.pick('luck:dm', 'dm|pos|3|attacker')).to be(false)
    expect(b.pick('luck:dm', 'dm|neg|2|defender')).to be(true)
    expect(b.roll('defender')).to include('positive_reroll' => 0, 'negative_reroll' => 2)
    expect(b.dice_up?).to be(true)
  end

  it "replays a request's choices and reports the ones it could not make" do
    expect(b.replay([['target', 7], ['action', 'Axe|9']])).to eq(['action'])
    expect(b.active_step['key']).to eq('action')
  end

  it 'reports the finished action as the page does: choices, and each Roll in play with its result' do
    b.replay([['target', 7], ['action', 'Sword|4'], ['defense', 'none'], ['luck:dm', 'dm|none']])
    d = b.detail({ 'attacker' => { 'successes' => 3, 'crits' => 1, 'final' => [9, 9, 10, 1] } })
    expect(d['choices']).to include('target' => 7, 'action' => 'Sword|4', 'defense' => 'none')
    expect(d['rolls'].map { |r| r['id'] }).to eq(['attacker'])
    expect(d['rolls'].first).to include('successes' => 3, 'crits' => 1, 'dice_count' => 4, 'dice' => [9, 9, 10, 1])
  end
end
