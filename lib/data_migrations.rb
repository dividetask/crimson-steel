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
      next "#{lira[:name]} already has a Scroll of Fire" if inv.any? { |s| ['Scroll of Fire', 'Scroll of Fireball'].include?(s.item_type.to_s) }
      Equipment.instance.add_item(owner, { 'item' => 'Scroll of Fire', 'tier' => 3, 'quantity' => 1 })
      "gave #{lira[:name]} a Scroll of Fireball"
    end,
    # Goblins C–F (Tiers 0–3) join the Goblin Fight, so there is more to target.
    '2026-12-08-four-more-goblins' => lambda do
      goblins = { '2006' => [3, 1], '2007' => [4, 1], '2008' => [3, 2], '2009' => [4, 2] }
      goblins.select! { |id, _| Creatures.lookup(id) rescue nil }
      next 'no Goblins C–F in this campaign; nothing to do' if goblins.empty?
      enc = Encounter.state
      joined = goblins.keys.reject { |id| enc.includes_creature?(id) }
      joined.each { |id| enc.add_combatant(id) }
      atlas = Atlas.state
      kin = atlas.list_tokens.find { |t| %w[2004 2005].include?(t[:creature_id].to_s) }
      map = kin ? kin[:map_id] : atlas.active_map_id
      placed = 0
      if map
        on_map = atlas.list_tokens(map_id: map).map { |t| t[:creature_id].to_s }
        goblins.each do |id, (x, y)|
          next if on_map.include?(id)
          atlas.place_token(map_id: map, creature_id: id, x: x.to_f, y: y.to_f)
          placed += 1
        end
      end
      "#{joined.size} goblins joined the encounter, #{placed} placed on the map"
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
