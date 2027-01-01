require 'json'
require_relative '../player_creation'

# The app's New Character flow (docs/project/player_creation.md). Only a
# device the DM marked "New character" on the Status page may use it.
helpers do
  def creation_device!
    return if rebuild_id
    api_error(409, 'not creating') unless DeviceRegistry.instance.new_character?(current_device_id)
  end

  # The device's character, while the DM's rebuild waits on its New Character steps
  # (docs/project/rebuild_characters.md).
  def rebuild_id
    return nil if dm_tablet?
    id = assigned_character_id
    id if id && Rebuilds.creating?(id)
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

# Before a race and class are both chosen: the sheet with each top number at
# the lowest they could give, and nothing that names the race or class
# standing in for them (no math or pop-ups, which would).
def lowest_sheet(choices)
  acc, n = PlayerCreation.lowest(choices)
  s = api_sheet(acc)
  race = CharacterCreation.playable_race?(choices['race'].to_s) ? CharacterCreation.race_entry(choices['race'].to_s)[:label] : nil
  cls = PlayerCreation.class_entry(choices)&.dig(:label)
  s.merge(
    title: ["Tier #{PlayerCreation.tier}, Level #{CharacterCreation.creation_level}", race, cls].compact.join(' '),
    summary: '', abilities: [], spells: [], skills: [], inventory: nil,
    vitals: s[:vitals].merge(hp: { current: n[:hp], max: n[:hp] }, mana: { current: n[:mana], max: n[:mana], regen: 0 },
                             toxicity: { current: 0, threshold: n[:toxicity] },
                             damage_reduction: n[:damage_reduction], damage_resilience: n[:damage_resilience],
                             combat_pool: n[:combat_pool], math: {}, cards: {}),
    speed: n[:speed], initiative_dice: n[:initiative_dice], perception_prowess: n[:perception]
  )
end

  # A rebuilt character keeps its pictures and Items (docs/project/rebuild_characters.md).
  def rebuild_keeps(id)
    rec = Creatures::Dataset.get(id) or return {}
    acc = Creatures::Accessor.new(rec)
    { icon: acc.creature_token, portrait: acc.portrait,
      inventory: api_sheet_inventory(acc).merge(manageable: false, sell: []) }
  end

  # The tutorial's Items page (CreationTutorial.gear): a rebuilt character's
  # own Items, else the ones it is created with.
  def creation_gear(choices)
    stacks = if rebuild_id
               CreatureSheet.inventory(Creatures::Accessor.new(Creatures::Dataset.get(rebuild_id)))
             else
               PlayerCreation.items(choices).map { |h| Equipment::Stack.normalize(h) }
             end
    CreationTutorial.wire(CreationTutorial.gear(stacks, icon: ->(stack) { stack_icon_web_path(stack) }))
  rescue StandardError
    []
  end

  def creation_body
    @creation_body ||= begin
      body = (JSON.parse(request.body.read) rescue nil)
      api_error(400, 'invalid payload') unless body.is_a?(Hash) && body['choices'].is_a?(Hash)
      body
    end
  end

  def creation_choices = creation_body['choices']

  # The answers to the levels' questions (POST /api/creation/levels).
  def creation_answers = Array(creation_body['answers']).map(&:to_s)
end

# Also read by a player levelling up, for the Classes' descriptions.
get '/api/creation' do
  # Level up and the Spot Check draw their questions from it too.
  id = assigned_character_id.to_s
  creation_device! unless levels_owed(id).positive? || (!dm_device? && SpotChecks.open(id).any?)
  api_json(PlayerCreation.catalog)
end

# The choices so far: what each step still lacks, and once race and class
# are chosen, the sheet they make.
post '/api/creation/preview' do
  @reads_only = true
  creation_device!
  choices = creation_choices
  acc = PlayerCreation.draft(choices)
  # With the levels' answers, the sheet as they leave it.
  if acc && creation_body.key?('answers') && (walk = PlayerCreation.level_walk(choices, creation_answers, rebuild_id))
    acc = Creatures::Accessor.new(walk[:work])
  end
  sheet = acc ? api_sheet(acc).merge(inventory: creation_inventory(choices)) : lowest_sheet(choices)
  sheet = sheet.merge(rebuild_keeps(rebuild_id)) if rebuild_id
  api_json(ok: true, errors: PlayerCreation.errors(choices), sheet: sheet,
           feat_slots: PlayerCreation.feat_slots(choices), levels_owed: PlayerCreation.levels_owed(rebuild_id),
           gear: creation_gear(choices))
end

# A tutorial diagram (lib/tutorial_diagrams.rb). The digest in the name only
# makes a changed picture a new path for the tablets, which keep pictures.
get %r{/api/tutorial/diagram/([a-z]+)-\h+\.svg} do |name|
  svg = TutorialDiagrams.render(name) or halt 404
  content_type 'image/svg+xml'
  svg
end

# The levels a new character is built up to, asked on the New Character steps
# like a level up (docs/project/player_creation.md → Levels).
post '/api/creation/levels' do
  @reads_only = true
  creation_device!
  walk = PlayerCreation.level_walk(creation_choices, creation_answers, rebuild_id) or api_error(409, 'choose a race and class')
  api_json(ok: true, owed: PlayerCreation.levels_owed(rebuild_id), answers: walk[:answers], summary: walk[:summary],
           question: walk[:question], error: walk[:error],
           sheet: api_sheet(Creatures::Accessor.new(walk[:work])).merge(rebuild_id ? rebuild_keeps(rebuild_id) : {}))
end

# Every version of a spell series, lowest Tier first: a Cleric knows each
# version of a series it picks (docs/common/creatures/deities.yaml).
get '/api/creation/spell_versions' do
  # Level up and the Spot Check draw their questions from it too.
  id = assigned_character_id.to_s
  creation_device! unless levels_owed(id).positive? || (!dm_device? && SpotChecks.open(id).any?)
  info  = CreatureSheet.spell_info(params[:name].to_s)
  entry = info && Abilities.catalog.ability(info[:base])
  count = entry ? Array(entry['tier']).size : 0
  versions = (0...count).filter_map do |i|
    v = (Abilities.lookup(info[:base], axis_index: i) rescue nil)
    v && SpellDetail.view(v)
  end
  api_json(ok: true, name: params[:name].to_s, versions: versions)
end

# A rebuilt character's old choices, filled in (docs/project/rebuild_characters.md).
get '/api/creation/rebuild' do
  id = rebuild_id or api_error(409, 'not rebuilding')
  old = Rebuilds.old_record(id) or api_error(409, 'not rebuilding')
  api_json(ok: true, id: id.to_i, **PlayerCreation.rebuild_prefill(old))
end

post '/api/creation' do
  creation_device!
  begin
    id = if (rid = rebuild_id)
           PlayerCreation.rebuild!(rid, creation_choices, creation_answers)
         else
           PlayerCreation.create!(creation_choices, current_device_id, creation_answers)
         end
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true, id: id)
end
