require 'json'
require 'fileutils'

# One-time changes to the campaign data in data/ (which is not in the
# repository, so it cannot be edited by a commit). Each runs once, when the
# server starts, and is recorded in data/migrations.json so it never runs
# again. Each is careful: it only adds what is missing.
module DataMigrations
  DONE_PATH = File.expand_path('../data/migrations.json', __dir__).freeze

  MIGRATIONS = {
    # Lira Duskmoor gets a Scroll of Fireball to test the new spell.
    '2026-11-19-lira-scroll-of-fireball' => lambda do
      lira = Creatures.player_controlled.find { |c| c[:name].to_s.start_with?('Lira') }
      next 'no Lira in this campaign; nothing to do' unless lira
      owner = "character:#{lira[:id]}"
      inv = Equipment.instance.get_inventory(owner)
      next "#{lira[:name]} already has a Scroll of Fire" if inv.any? { |s| %w[Scroll\ of\ Fire Scroll\ of\ Fireball].include?(s.item_type.to_s) }
      Equipment.instance.add_item(owner, { 'item' => 'Scroll of Fire', 'tier' => 3, 'quantity' => 1 })
      "gave #{lira[:name]} a Scroll of Fireball"
    end,

    # Shield became Spiritual Shield (Invocation only) for Clerics and Arcane
    # Shield for everyone else, both on the Trivial / Lesser / Standard ladder;
    # Spiritual Weapon / Hammer became Tier 1 "Lesser" spells.
    '2026-11-25-shield-and-spiritual-weapon-renames' => lambda do
      DataMigrations.rename_known_spells!(SPELL_RENAMES, shields: true)
    end,

    # Silence (was Tier 2) and Divine Favor (was Tier 1) became Tier 0-5 series.
    '2026-11-26-silence-and-divine-favor-series' => lambda do
      DataMigrations.rename_known_spells!(SERIES_RENAMES)
    end,

    # Spiritual Hammer was the same spell as Spiritual Weapon; it is gone.
    '2026-11-27-spiritual-hammer-is-spiritual-weapon' => lambda do
      DataMigrations.rename_known_spells!(HAMMER_RENAMES)
    end,

    # Healing Word (was Tier 1) became a Tier 0-5 series.
    '2026-11-29-healing-word-series' => lambda do
      DataMigrations.rename_known_spells!({ 'healing_word' => 'lesser_healing_word' })
    end,

    # Ward moved from every cleric's grants to a pick (Bless / Bane / Ward /
    # Harm); existing clerics keep Ward.
    '2026-11-29-clerics-keep-ward' => lambda do
      ds = Creatures::Dataset
      names = []
      ds.ids_in_load_order.each do |id|
        rec = ds.get(id) or next
        next unless File.exist?(ds.data_path_for(rec[:source].to_s))
        entry = rec[:classes]['cleric'] or next
        next unless entry[:choices]['spell_choice'].to_s.empty?
        entry[:choices]['spell_choice'] = 'Ward'
        names << [rec[:name], rec[:source]]
      end
      names.map(&:last).uniq.each { |src| ds.persist_source!(src) }
      names.empty? ? 'no clerics to update' : "kept Ward for #{names.map(&:first).join(', ')}"
    end,

    # Vicious Mockery and Biting Words became the Mockery series.
    '2026-11-30-mockery-series' => lambda do
      DataMigrations.rename_known_spells!({ 'vicious_mockery' => 'trivial_mockery', 'biting_words' => 'lesser_mockery' })
    end,

    # Friends, Charm Person and Suggestion became the Charm series.
    '2026-11-30-charm-series' => lambda do
      DataMigrations.rename_known_spells!({ 'friends' => 'trivial_charm', 'charm_person' => 'lesser_charm',
                                            'suggestion' => 'standard_charm' })
    end,

    # Command (was Tier 1) became a Tier 0-5 series.
    '2026-11-30-command-series' => lambda do
      DataMigrations.rename_known_spells!({ 'command' => 'lesser_command' })
    end,

    # Create Illusion became the Illusion series.
    '2026-11-30-illusion-series' => lambda do
      DataMigrations.rename_known_spells!({ 'create_illusionary_sound' => 'faint_illusion',
                                            'create_illusionary_image' => 'lesser_illusion',
                                            'create_minor_illusion' => 'true_illusion',
                                            'minor_figment' => 'greater_illusion' })
    end,

    # Vacuous Vessel folded into Dimensional Space (its Standard bag hides
    # its contents).
    '2026-11-30-vacuous-vessel-into-dimensional-space' => lambda do
      DataMigrations.rename_known_spells!({ 'vacuous_vessel' => 'faint_dimensional_painting' })
    end,

    # Auditory Hallucination became the Phantasm series.
    '2026-11-30-phantasm-series' => lambda do
      DataMigrations.rename_known_spells!({ 'auditory_hallucination' => 'lesser_phantasm' })
    end,

    # Ears of the City became the Hearsay series.
    '2026-11-30-hearsay-series' => lambda do
      DataMigrations.rename_known_spells!({ 'ears_of_the_city' => 'modest_hearsay' })
    end,

    # Darkness (was Tier 2) became a Tier 0-5 series mirroring Light; the old
    # spell is now Greater Darkness.
    '2026-11-30-darkness-series' => lambda do
      DataMigrations.rename_known_spells!({ 'darkness' => 'greater_darkness' })
    end,

    # Disguise Self (Tiers 0-3) became the Disguise series (Tiers 0-5).
    '2026-11-30-disguise-series' => lambda do
      DataMigrations.rename_known_spells!({ 'lesser_disguise_self' => 'faint_disguise',
                                            'disguise_self' => 'lesser_disguise',
                                            'greater_disguise' => 'disguise' })
    end,

    # Shield of Faith was removed; Spiritual Shield replaces it.
    '2026-11-30-shield-of-faith-removed' => lambda do
      DataMigrations.rename_known_spells!({ 'shield_of_faith' => 'lesser_spiritual_shield' })
    end,

    # Mockery's Tier words became Snide / Cutting / Scathing / Withering / Merciless.
    '2026-11-30-mockery-adjectives' => lambda do
      DataMigrations.rename_known_spells!({ 'trivial_mockery' => 'snide_mockery', 'lesser_mockery' => 'cutting_mockery',
                                            'standard_mockery' => 'scathing_mockery', 'improved_mockery' => 'withering_mockery',
                                            'advanced_mockery' => 'merciless_mockery' })
    end,

    # Elemental Dart, Fireball and Sacred Flame became the elemental series
    # (Sacred Flame, Fire, Frost, Acid, Lightning).
    '2026-12-01-elemental-series' => lambda do
      DataMigrations.rename_known_spells!({ 'sacred_flame' => 'sacred_dart', 'cold_dart' => 'frost_dart',
                                            'electricity_dart' => 'shock_dart', 'elemental_dart' => 'fire_dart' })
    end,

    # Sift and Detect Traps became Search; Create Pit and Create Spiked Pit
    # became Pit; Web (was Tier 2) is now Great Web.
    '2026-12-01-search-pit-web' => lambda do
      DataMigrations.rename_known_spells!({ 'sift' => 'hasty_search', 'detect_traps' => 'hasty_search',
                                            'detect_hidden' => 'quick_search', 'pierce_the_veil' => 'careful_search',
                                            'create_pit' => 'pit', 'create_spiked_pit' => 'spiked_pit',
                                            'web' => 'great_web' })
    end
  }.freeze

  SHIELD_RENAMES = {
    'lesser_shield'   => 'trivial_%s_shield',
    'standard_shield' => 'lesser_%s_shield',
    'greater_shield'  => 'standard_%s_shield'
  }.freeze
  SPELL_RENAMES = {
    'spiritual_weapon' => 'lesser_spiritual_weapon',
    'spiritual_hammer' => 'lesser_spiritual_hammer'
  }.freeze
  HAMMER_RENAMES = {
    'lesser_spiritual_hammer' => 'lesser_spiritual_weapon',
    'spiritual_hammer'        => 'lesser_spiritual_weapon'
  }.freeze
  SERIES_RENAMES = {
    'silence'      => 'standard_silence',
    'divine_favor' => 'lesser_divine_favor'
  }.freeze

  module_function

  # Renames old spell keys in every data/ Creature's `choices.spellcasting`.
  # Matches snake_case keys and display names ("Standard Shield") alike.
  # `shields:` also applies the class-dependent SHIELD_RENAMES.
  def rename_known_spells!(renames, shields: false)
    ds = Creatures::Dataset
    changed_sources = []
    names = []
    ds.ids_in_load_order.each do |id|
      rec = ds.get(id) or next
      next unless File.exist?(ds.data_path_for(rec[:source].to_s))
      rec[:classes].each do |class_key, entry|
        picks = entry[:choices]['spellcasting']
        next unless picks.is_a?(Array)
        school = class_key == 'cleric' ? 'spiritual' : 'arcane'
        renamed = picks.map do |p|
          key = p.to_s.strip.downcase.tr(' ', '_')
          if shields && SHIELD_RENAMES[key] then format(SHIELD_RENAMES[key], school)
          elsif renames[key] then renames[key]
          else p
          end
        end
        next if renamed == picks
        entry[:choices]['spellcasting'] = renamed
        changed_sources << rec[:source]
        names << rec[:name]
      end
    end
    changed_sources.uniq.each { |src| ds.persist_source!(src) }
    names.empty? ? 'no characters knew a renamed spell' : "renamed spells for #{names.uniq.join(', ')}"
  end

  def run!(path: DONE_PATH, log: $stdout)
    done = File.exist?(path) ? (JSON.parse(File.read(path)) rescue []) : []
    MIGRATIONS.each do |id, change|
      next if done.include?(id)
      begin
        note = change.call
        log.puts "[data] #{id}: #{note}"
        done << id
      rescue StandardError => e
        log.puts "[data] #{id} failed (will try again next start): #{e.class}: #{e.message}"
      end
    end
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, JSON.pretty_generate(done))
  end
end
