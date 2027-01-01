require_relative 'data_dir'
require 'json'
require 'fileutils'

# One-time changes to the campaign data in data/ (which is not in the
# repository, so it cannot be edited by a commit). Each runs once, when the
# server starts, and is recorded in data/migrations.json so it never runs
# again. Each is careful: it only adds what is missing.
module DataMigrations
  DONE_PATH = DataDir.path('migrations.json').freeze

  MIGRATIONS = {
    # Lira Duskmoor gets a Scroll of Fireball to test the new spell.
    '2026-11-19-lira-scroll-of-fireball' => lambda do
      lira = Creatures.player_controlled.find { |c| c[:name].to_s.start_with?('Lira') }
      next 'no Lira in this campaign; nothing to do' unless lira
      owner = "character:#{lira[:id]}"
      inv = Equipment.instance.get_inventory(owner)
      next "#{lira[:name]} already has a Scroll of Fire" if inv.any? { |s| ['Scroll of Fire', 'Scroll of Fireball'].include?(s.item_type.to_s) }
      Equipment.instance.add_item(owner, { 'item' => 'Scroll of Fire', 'tier' => 3, 'quantity' => 1 })
      "gave #{lira[:name]} a Scroll of Fireball"
    end,
    # Goblins C–F (Tiers 0–3, creatures 2901–2904) join the Goblin Fight, so
    # there is more to target. Replaces an earlier version that used ids
    # 2006–2009, which campaigns had already given to their own spawns: what
    # it added for a creature that does not exist is taken away again.
    '2026-12-08-goblins-c-f' => lambda do
      Creatures::Dataset.all # a dataset that does not load: try again next start
      enc = Encounter.state
      atlas = Atlas.state
      gone = %w[2006 2007 2008 2009].reject { |id| Creatures.lookup(id) }
      enc.combatants.select { |c| gone.include?(c[:creature_id].to_s) }.each { |c| enc.remove_combatant(c[:id]) }
      atlas.list_tokens.select { |t| gone.include?(t[:creature_id].to_s) }.each { |t| atlas.remove_token(t[:id]) }
      goblins = %w[2901 2902 2903 2904].select { |id| Creatures.lookup(id) }
      next 'no Goblins C–F in this campaign; nothing to do' if goblins.empty?
      joined = goblins.reject { |id| enc.includes_creature?(id) }
      joined.each { |id| enc.add_combatant(id) }
      kin = atlas.list_tokens.find { |t| %w[2004 2005].include?(t[:creature_id].to_s) }
      map = kin ? kin[:map_id] : atlas.active_map_id
      placed = 0
      if map
        tokens = atlas.list_tokens(map_id: map)
        taken = tokens.map { |t| [t[:x].to_i, t[:y].to_i] }
        free = (1..4).flat_map { |y| (1..9).map { |x| [x, y] } } - taken
        goblins.each do |id|
          next if tokens.any? { |t| t[:creature_id].to_s == id }
          break if free.empty?
          x, y = free.shift
          atlas.place_token(map_id: map, creature_id: id, x: x.to_f, y: y.to_f)
          placed += 1
        end
      end
      cleared = gone.empty? ? '' : " (cleared what was left of creatures #{gone.join(', ')})"
      "#{joined.size} goblins joined the encounter, #{placed} placed on the map#{cleared}"
    end,
    # Vessa Thornbridge, the example Sorcerer, casts with Evocation and had no
    # ranks in it: it takes the place of her Arcana (author, 2026-12-08). A
    # campaign still reading her from docs/ has the swap already.
    '2026-12-08-vessa-evocation' => lambda do
      rec = Creatures::Dataset.all.values.find { |r| r[:name] == 'Vessa Thornbridge' }
      skills = rec && rec.dig(:classes, 'sorcerer', :skills)
      next 'no Vessa Thornbridge the Sorcerer in this campaign; nothing to do' unless skills
      next 'Vessa Thornbridge already trains Evocation' if skills.include?('evocation')
      next 'Vessa Thornbridge has no Arcana to give up; left as she is' unless skills.include?('arcana')
      skills[skills.index('arcana')] = 'evocation'
      Creatures::Dataset.persist_source!(rec[:source])
      'Vessa Thornbridge trains Evocation in place of Arcana'
    end,
    # Deleted Creatures used to leave their Conditions and map tokens behind,
    # and the next spawn took over their id and with it the damage (a Scene's
    # fox wearing the tiger's wounds). Clears what deleted Creatures left.
    '2026-12-19-forget-deleted-creatures' => lambda do
      Creatures::Dataset.all # a dataset that does not load: try again next start
      exists = ->(id) { id.to_s.match?(/\A\d+\z/) && Creatures::Dataset.get(Integer(id)) }
      gone = Conditions.store.creature_ids.reject { |id| exists.call(id) }
      gone.each { |id| Conditions.store.forget!(id) }
      tokens = Atlas.state.list_tokens.reject { |t| t[:creature_id].nil? || exists.call(t[:creature_id]) }
      tokens.each { |t| Atlas.state.remove_token(t[:id]) }
      "cleared the Conditions of #{gone.size} and #{tokens.size} map tokens of deleted creatures"
    end
  }.freeze

  module_function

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
