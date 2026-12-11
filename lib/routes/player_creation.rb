require 'json'
require_relative '../player_creation'

# The app's New Character flow (docs/project/player_creation.md). Only a
# device the DM marked "New character" on the Status page may use it.
helpers do
  def creation_device!
    api_error(409, 'not creating') unless DeviceRegistry.instance.new_character?(current_device_id)
  end

  # The draft's Items section, in api_sheet_inventory's shape: the picked
  # equipment equipped, the starting gear carried. Nothing can be done to it.
  def creation_inventory(choices)
    cat = Equipment.catalog
    stacks = PlayerCreation.items(choices).map { |h| Equipment::Stack.normalize(h) }
    rows = stacks.each_with_index.map do |s, i|
      desc = (Equipment::Details.item_details(s, cat)[:description] rescue nil)
      inventory_row(s, i, cat).merge(description: desc.to_s)
    end
    worn = ->(r) { r[:equipped] && r[:equippable] }
    { creature_id: PlayerCreation::DRAFT_ID, manageable: false,
      equipped: rows.select(&worn), inventory: rows.reject(&worn), sell: [] }
  end

  def creation_choices
    body = (JSON.parse(request.body.read) rescue nil)
    api_error(400, 'invalid payload') unless body.is_a?(Hash) && body['choices'].is_a?(Hash)
    body['choices']
  end
end

get '/api/creation' do
  creation_device!
  api_json(PlayerCreation.catalog)
end

# The choices so far: what each step still lacks, and once race and class
# are chosen, the sheet they make.
post '/api/creation/preview' do
  @reads_only = true
  creation_device!
  choices = creation_choices
  acc = PlayerCreation.draft(choices)
  sheet = acc && api_sheet(acc).merge(inventory: creation_inventory(choices))
  api_json(ok: true, errors: PlayerCreation.errors(choices), sheet: sheet,
           feat_slots: PlayerCreation.feat_slots(choices))
end

# Every version of a spell series, lowest Tier first: a Cleric knows each
# version of a series it picks (docs/common/creatures/deities.yaml).
get '/api/creation/spell_versions' do
  creation_device!
  info  = CreatureSheet.spell_info(params[:name].to_s)
  entry = info && Abilities.catalog.ability(info[:base])
  count = entry ? Array(entry['tier']).size : 0
  versions = (0...count).filter_map do |i|
    v = (Abilities.lookup(info[:base], axis_index: i) rescue nil)
    v && SpellDetail.view(v)
  end
  api_json(ok: true, name: params[:name].to_s, versions: versions)
end

post '/api/creation' do
  creation_device!
  begin
    id = PlayerCreation.create!(creation_choices, current_device_id)
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true, id: id)
end
