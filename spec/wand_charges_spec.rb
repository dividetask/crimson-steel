require 'spec_helper'
require 'tmpdir'
require 'rack/test'
require_relative '../app'

# equipment_design.md → Wand charges.
RSpec.describe 'Wand charges' do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:helpers) { Sinatra::Application.new! }
  let(:tmp) { Dir.mktmpdir('wands') }
  let(:wand) { '{ item: Wand of Benign Transposition, tier: 1, equipped: true }' }
  let(:spells) { [{ tier: 1, names: ['Minor Recharge'] }, { tier: 2, names: ['Basic Recharge'] }] }
  let(:acc) { creature('r1', 'Cottonballs') }
  let(:ally) { creature('r2', 'Lysander') }
  let(:spent) { Hash.new(0) }

  def creature(id, name)
    a = Object.new
    { max_mana: 20, tier: 2, id: id, name: name, tags: [], granted_abilities: [], trained_skills: [], record: { tags: [] },
      total_level: 4 }.each { |m, v| a.define_singleton_method(m) { v } }
    a.define_singleton_method(:ranks_for) { |_k| 6 }
    a.define_singleton_method(:attribute_value) { |_x| 12 }
    a.define_singleton_method(:has_ability) { |_x| false }
    a.define_singleton_method(:skill_modifiers) { |_x| [] }
    a
  end

  before do
    File.write(File.join(tmp, 'equipment_data.yaml'), <<~YAML)
      characters:
        r1:
          inventory:
          - #{wand}
        r2:
          inventory: []
    YAML
    ds = Equipment::Dataset.load(data_path: File.join(tmp, 'equipment_data.yaml'))
    Equipment.instance_variable_set(:@instance, Equipment::Instance.new(
      catalog: Equipment.catalog, store: Equipment::Dataset::StoreAdapter.new(ds),
      creature_accessor: Equipment::Dataset::CreatureAdapter.new(ds), loot: Equipment::LootTables.load))
    who = { 'r1' => acc, 'r2' => ally }
    allow(Creatures).to receive(:lookup) { |id| who[id.to_s] }
    allow(Creatures).to receive(:player_controlled).and_return([{ id: 'r1' }, { id: 'r2' }])
    allow(CreatureSheet).to receive(:spells) { |a| a.id == 'r1' ? spells : [] }
    @conditions = Hash.new { |h, id| h[id] = Conditions::Instance.new(state: Conditions::State.new, catalog: Conditions::Catalog.load) }
    allow(Conditions.store).to receive(:instance_for) { |id| @conditions[id.to_s] }
    allow(Conditions.store).to receive(:persist!)
    Encounter.state = Encounter::State.new(
      {}, data_path: File.join(tmp, 'enc.json'), creature_lookup: ->(id) { who[id.to_s] },
      conditions_for: ->(id) { @conditions[id.to_s] },
      current_timestamp_fn: -> { { day_index: 0, round_of_day: 0 } }, rounds_per_day: 1000)
    @cid = Encounter.state.add_combatant('r1')
    @aid = Encounter.state.add_combatant('r2')
  end

  after do
    Equipment.reset!
    FileUtils.remove_entry(tmp)
  end

  def stack(owner = 'r1') = Equipment.instance.get_inventory("creature:#{owner}").first
  def charges(owner = 'r1') = Wands.view(stack(owner)).values_at(:charges, :max)
  def mana_spent(id = 'r1') = @conditions[id].state.mana_spent

  def cast(name, caster: @cid, commit: true, targets: [{ 'id' => @aid[:id] }])
    helpers.send(:resolve_cast_request, 'commit' => commit, 'spell_name' => name, 'spell' => { 'name' => name },
                                        'caster' => { 'id' => caster[:id], 'dice' => 0, 'speed' => 0, 'successes' => 0 },
                                        'targets' => targets)
  end

  def castables(who = @cid, a = acc) = helpers.send(:spell_castables, who, a, 10, 20)

  it 'is full at the default maximum until its charges are recorded' do
    expect(charges).to eq([3, 3])
    expect(stack.to_h).not_to include('max_charges', 'stored_mana')
  end

  it 'casts for one charge and none of the caster’s Mana' do
    status, res = cast('Benign Transposition')
    expect([status, res[:committed]]).to eq([200, true])
    expect(charges).to eq([2, 3])
    expect(stack.stored_mana).to eq(8)
    expect(mana_spent).to eq(0)
  end

  it 'takes nothing for a preview' do
    _, res = cast('Benign Transposition', commit: false)
    expect(res[:wand]).to eq(label: 'Wand of Benign Transposition', value: '1 charge (2 of 3 left)')
    expect(charges).to eq([3, 3])
  end

  it 'takes the charge when a request with nothing to roll is applied out of combat' do
    flow = double(declared: { 'spell' => 'Benign Transposition', 'target' => @aid[:id].to_s }, actor_id: @cid[:id],
                  actor_name: 'Cottonballs', declared_pool_cost: 0, done!: nil, kind: 'cast')
    allow(helpers).to receive(:flow_names).and_return(Hash.new('someone'))
    expect(helpers.send(:commit_plain_cast!, flow)).to be_nil
    expect(charges).to eq([2, 3])
    expect(mana_spent).to eq(0)
  end

  context 'empty' do
    let(:wand) { '{ item: Wand of Benign Transposition, tier: 1, equipped: true, max_charges: 3, stored_mana: 3 }' }

    it 'cannot be cast from, with 3 mana short of a charge' do
      expect(cast('Benign Transposition')).to eq([422, { ok: false, error: 'Wand of Benign Transposition is empty' }])
      expect(castables.find { |s| s[:name] == 'Benign Transposition' }[:suppressed]).to eq('the wand is empty')
      expect(stack.stored_mana).to eq(3)
    end

    it 'is recharged by the Mana the Spell restores, for the Spell’s own cost' do
      sp = castables.find { |s| s[:key] == 'Minor Recharge@wand:r1:0' }
      expect(sp).to include(requires_roll: false, no_target: true, mana_cost: 4)
      status, res = cast(sp[:key], targets: [])
      expect([status, res[:committed]]).to eq([200, true])
      expect(stack.stored_mana).to eq(7)
      expect(charges).to eq([1, 3])
      expect(mana_spent).to eq(4)
    end

    it 'stores no more than its maximum' do
      2.times { cast('Basic Recharge@wand:r1:0', targets: []) }
      expect(stack.stored_mana).to eq(12)
      expect(cast('Basic Recharge@wand:r1:0', targets: []).first).to eq(422)
    end

    it 'is recharged when a request to do so is applied out of combat' do
      flow = double(declared: { 'spell' => 'Minor Recharge@wand:r1:0', 'target' => 'none' }, actor_id: @cid[:id],
                    actor_name: 'Cottonballs', declared_pool_cost: 0, kind: 'cast')
      expect(flow).to receive(:done!).with('Cottonballs cast Minor Recharge on Wand of Benign Transposition.', any_args)
      expect(helpers.send(:plain_cast_flow?, flow)).to be true
      expect(helpers.send(:commit_plain_cast!, flow)).to be_nil
      expect(stack.stored_mana).to eq(7)
      expect(mana_spent).to eq(4)
    end
  end

  context 'asked for on a tablet' do
    let(:wand) { '{ item: Wand of Benign Transposition, tier: 1, equipped: true, stored_mana: 8 }' }

    it 'offers the cast with its charges, and the recharge, each as a request the DM approves' do
      allow(helpers).to receive(:hidden_combatant_ids).and_return([])
      allow(Encounter.state).to receive(:creature_can_act?).and_return(true)
      opts = helpers.send(:api_turn_options, @cid)
      through = opts.find { |o| o[:key] == 'cast:Benign Transposition' }
      expect(through).to include(mana_cost: 0, disabled: false)
      expect(through[:detail]).to start_with('wand: 2 of 3 charges')
      refill = opts.find { |o| o[:key] == 'cast:Minor Recharge@wand:r1:0' }
      expect(refill).to include(mana_cost: 4, target: 'none', disabled: false, dice: [])
      flow, err = helpers.send(:start_cast_flow, @cid, refill, nil, nil)
      expect(err).to be_nil
      expect(flow.declared['spell']).to eq('Minor Recharge@wand:r1:0')
    end
  end

  it 'offers no recharge of a full Wand' do
    expect(castables.map { |s| s[:key] }.grep(/@wand/)).to be_empty
  end

  context 'a Wand of Recharge' do
    let(:spells) { [] }
    let(:wand) { "{ item: Wand of Recharge, tier: 2, equipped: true, stored_mana: 6 }\n    - { item: Wand of Benign Transposition, tier: 1, stored_mana: 0 }" }

    it 'recharges no Wand' do
      expect(castables.map { |s| s[:key] }.grep(/@wand/)).to be_empty
      expect(cast('Basic Recharge@wand:r1:1', targets: [])).to eq([422, { ok: false, error: 'a wand cannot recharge a wand' }])
    end
  end

  context 'the Ring of Shooting Stars' do
    let(:wand) { '{ item: Ring of Shooting Stars, tier: 2, equipped: true }' }

    it 'still costs its wearer Mana' do
      expect(castables.find { |s| s[:name] == 'Spark Shower' }).to include(mana_cost: 1)
      cast('Spark Shower')
      expect(mana_spent).to eq(1)
    end
  end

  describe 'the crafter’s check' do
    it 'sets the Wand’s inherent bonus against the crafter’s' do
      roll = helpers.send(:wand_check_roll, acc, stack)
      expect(roll[:bonus_penalty_list]).to include(['Inherent', 2], ['Inherent', -1])
    end

    it 'makes its net successes the maximum, and the Wand full' do
      allow(RollLog.store).to receive(:add)
      allow(ActionFlow).to receive(:dois).and_return(7)
      post '/inventory/wand_check', { creature_id: 'r1', index: 0, crafter_id: 'r2' }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
      expect(last_response.status).to eq(302)
      expect(charges).to eq([7, 7])
    end

    it 'gives at least one charge' do
      allow(RollLog.store).to receive(:add)
      allow(ActionFlow).to receive(:dois).and_return(-2)
      post '/inventory/wand_check', { creature_id: 'r1', index: 0, crafter_id: 'r2' }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
      expect(charges).to eq([1, 1])
    end

    context 'of a Tier 2 Wand' do
      let(:wand) { '{ item: Wand of Recharge, tier: 2 }' }

      it 'takes the Tier’s successes before it gives charges' do
        allow(RollLog.store).to receive(:add)
        allow(ActionFlow).to receive(:dois).and_return(7)
        post '/inventory/wand_check', { creature_id: 'r1', index: 0, crafter_id: 'r2' }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
        expect(charges).to eq([5, 5])
      end
    end

    context 'of a Wand above the crafter’s Tier' do
      let(:wand) { '{ item: Wand of Recharge, tier: 3 }' }

      it 'is refused' do
        post '/inventory/wand_check', { creature_id: 'r1', index: 0, crafter_id: 'r2' }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
        expect(last_response.status).to eq(422)
        expect(charges).to eq([3, 3])
      end
    end

    it 'gives no more than the most a Wand holds' do
      allow(RollLog.store).to receive(:add)
      allow(ActionFlow).to receive(:dois).and_return(13)
      post '/inventory/wand_check', { creature_id: 'r1', index: 0, crafter_id: 'r2' }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
      expect(charges).to eq([10, 10])
    end

    it 'is the DM’s' do
      %w[wand wand_check].each do |path|
        post "/inventory/#{path}", { creature_id: 'r1', index: 0, crafter_id: 'r2', max: 9, charges: 9 }, 'REMOTE_ADDR' => '192.168.1.9', 'HTTP_HOST' => 'localhost'
        expect(last_response.status).to eq(403)
      end
      expect(charges).to eq([3, 3])
    end
  end

  it 'the DM sets by hand' do
    post '/inventory/wand', { creature_id: 'r1', index: 0, max: 6, charges: 2 }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
    expect(charges).to eq([2, 6])
    post '/inventory/wand', { creature_id: 'r1', index: 0, max: 12, charges: 12 }, 'REMOTE_ADDR' => '127.0.0.1', 'HTTP_HOST' => 'localhost'
    expect(charges).to eq([10, 10])
  end

  it 'reads on the Item’s card' do
    expect(ItemMechanics.for(stack, Equipment.catalog)[:lines]).to eq(['3 of 3 charges, 4 mana each.'])
  end
end
