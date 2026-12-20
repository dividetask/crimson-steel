# frozen_string_literal: true

require 'spec_helper'
require 'rack/test'
require 'tmpdir'
require_relative '../app'

# A player's device changes only its own Character's gear
# (lib/routes/inventory.rb → plays_creature?).
RSpec.describe 'Inventory routes: whose gear a device may change', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:tmp)    { Dir.mktmpdir('inventory-ownership') }
  let(:pcs)    { Creatures.player_controlled }
  let(:mine)   { pcs[0] }
  let(:theirs) { pcs[1] }
  let(:player) { { 'REMOTE_ADDR' => '192.168.1.50' } }
  let(:dm)     { { 'REMOTE_ADDR' => '127.0.0.1' } }
  let(:inst)   { Equipment.instance }

  before do
    header 'Host', '192.168.1.10:4567'
    DeviceRegistry.instance_variable_set(:@instance, DeviceRegistry.new(File.join(tmp, 'devices.json')))
    get '/api/hello', {}, player
    @device = rack_mock_session.cookie_jar['crimson_device_id']
    @added = []
  end

  after do
    @added.each do |owner|
      idx = inst.get_inventory(owner).find_index { |st| st.item_type == 'Bedroll' }
      inst.remove_item(owner, idx) if idx
    end
    DeviceRegistry.reset!
    FileUtils.remove_entry(tmp) if File.exist?(tmp)
  end

  def give_bedroll(owner)
    inst.add_item(owner, Equipment::Stack.normalize(item: 'Bedroll'))
    @added << owner << 'party'
    inst.get_inventory(owner).find_index { |st| st.item_type == 'Bedroll' }
  end

  def bedrolls(owner) = inst.get_inventory(owner).select { |st| st.item_type == 'Bedroll' }.sum { |st| st.quantity.to_i }

  context 'a device assigned a Character' do
    before { DeviceRegistry.instance.assign_character(@device, mine[:id]) }

    it 'is refused on every route for another Character' do
      %w[equip unequip discard claim claim_equip].each do |route|
        post "/inventory/#{route}", { creature_id: theirs[:id], index: 0 }, player
        expect(last_response.status).to eq(403), route
      end
    end

    it 'cannot discard another Character\'s gear' do
      owner = "creature:#{theirs[:id]}"
      idx = give_bedroll(owner)
      before = bedrolls(owner)
      post '/inventory/discard', { creature_id: theirs[:id], index: idx }, player
      expect(bedrolls(owner)).to eq(before)
    end

    it 'discards its own Character\'s gear' do
      owner = "creature:#{mine[:id]}"
      idx = give_bedroll(owner)
      before = bedrolls(owner)
      post '/inventory/discard', { creature_id: mine[:id], index: idx, quantity: 1 }, player
      expect(last_response.status).to eq(302)
      expect(bedrolls(owner)).to eq(before - 1)
    end
  end

  it 'refuses a device with no Character' do
    post '/inventory/discard', { creature_id: mine[:id], index: 0 }, player
    expect(last_response.status).to eq(403)
  end

  it 'lets a Shared tablet change any Character no device is assigned to, and no other' do
    DeviceRegistry.instance.assign_shared(@device)
    DeviceRegistry.instance.assign_character('someone-elses-phone', theirs[:id])
    owner = "creature:#{mine[:id]}"
    idx = give_bedroll(owner)
    before = bedrolls(owner)
    post '/inventory/discard', { creature_id: mine[:id], index: idx, quantity: 1 }, player
    expect(bedrolls(owner)).to eq(before - 1)
    post '/inventory/discard', { creature_id: theirs[:id], index: 0 }, player
    expect(last_response.status).to eq(403)
  end

  it 'lets the DM change any Character\'s gear' do
    owner = "creature:#{theirs[:id]}"
    idx = give_bedroll(owner)
    before = bedrolls(owner)
    post '/inventory/discard', { creature_id: theirs[:id], index: idx, quantity: 1 }, dm
    expect(bedrolls(owner)).to eq(before - 1)
  end
end
