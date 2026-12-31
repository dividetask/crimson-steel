require 'spec_helper'
require 'rack/test'
require 'json'
require_relative '../../app'

# equipment_design.md → Items above your tier.
RSpec.describe 'Items above their user\'s Tier', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:inst)  { Equipment.instance }
  let(:owner) { 'creature:4' }
  let(:tier)  { 1 }
  let(:helper) { app.new! }

  def stack(item, **opts) = Equipment::Stack.normalize({ item: item }.merge(opts))
  def carry(*stacks) = allow(inst).to receive(:read_inventory).and_return(stacks)

  before do
    allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
    allow(Equipment).to receive(:owner_tier) { |o| tier if o.start_with?('creature:') }
    header 'Host', 'localhost'
  end

  it 'takes an item\'s own Tier, or the Tier its Guidance Bonus takes' do
    expect(inst.item_tier(stack('Long sword', tier: 2))).to eq(2)
    expect(inst.item_tier(stack('Belt of Strength', guidance_bonus: 4))).to eq(2)
    expect(inst.item_tier(stack('Drums', guidance_bonus: 3, guidance_attribute: 'perform_percussion'))).to eq(3)
    expect(inst.item_tier(stack('Long sword'))).to eq(0)
  end

  it 'gives no weapon, armor or bonus from one above the Tier, and all from one at it' do
    carry(stack('Long sword', tier: 2, equipped: true), stack('Leather armor', tier: 2, equipped: true),
          stack('Drums', guidance_bonus: 2, guidance_attribute: 'perform_percussion', equipped: true),
          stack('Rapier', tier: 1, equipped: true))
    expect(inst.equipped_effects(owner)).to eq([])
    expect(inst.inventory_in_effect(owner).select(&:equipped).map(&:item_type)).to eq(['Rapier'])
    expect(helper.equipped_weapons('4').map { |w| w[:item_type] }).to include('Rapier')
    expect(helper.equipped_weapons('4').map { |w| w[:item_type] }).not_to include('Long sword')
    allow(Equipment).to receive(:owner_tier).and_return(2)
    expect(inst.equipped_effects(owner).map { |e| e[:target_key] }).to include('perform_percussion')
    expect(helper.equipped_weapons('4').map { |w| w[:item_type] }).to include('Long sword')
  end

  it 'refuses to equip one, and says why' do
    carry(stack('Long sword', tier: 2))
    expect(inst).not_to receive(:equip_stack)
    post '/inventory/equip', creature_id: '4', index: 0, reply: 'json'
    expect(last_response.status).to eq(409)
    expect(last_response.body).to eq('It does not work for you: Tier 2 item, Tier 1 user.')
  end

  it 'refuses a Potion or a Scroll above the Tier' do
    carry(stack('Potion of Heal', tier: 2, stored_spell: 'Heal'))
    expect(helper.consumable_spell_items('4').first[:beyond]).to eq('Tier 2 item, Tier 1 user')
    status, out = helper.resolve_cast_request('spell_name' => 'Heal', 'spell' => { 'name' => 'Heal', 'tier' => 2 },
                                              'caster' => { 'id' => 1 }, 'targets' => [],
                                              'item' => { 'ref' => 0, 'owner_id' => owner, 'form' => 'potion', 'tier' => 2 })
    expect([status, out[:error]]).to eq([422, 'Tier 2 item, Tier 1 user'])
  end

  it 'leaves what a pile or a shop holds alone' do
    expect(inst.beyond_tier('party', stack('Long sword', tier: 5))).to be_nil
  end
end
