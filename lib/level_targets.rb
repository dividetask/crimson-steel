require_relative 'data_dir'
require 'json'
require 'fileutils'

# The level the DM sets for the party and for each Player Character on the
# Status page (docs/project/level_up.md). A Character below its level owes
# the difference, and its player must level up.
#
# Stored in data/level_targets.json as
# { "party" => 5 | nil, "players" => { "<creature id>" => 7 } }.
class LevelTargets
  DATA_PATH = DataDir.path('level_targets.json').freeze
  def self.max = Creatures::Config.maximum_level

  class << self
    attr_writer :instance

    def instance = (@instance ||= new)
    def reset! = (@instance = nil)
  end

  def initialize(data_path = DATA_PATH)
    @data_path = data_path
    @mutex = Mutex.new
    @taking = Mutex.new
    data = File.exist?(@data_path) ? (JSON.parse(File.read(@data_path)) rescue {}) : {}
    @party = level(data['party'])
    @players = (data['players'].is_a?(Hash) ? data['players'] : {}).transform_values { |v| level(v) }.compact
  end

  def party = @mutex.synchronize { @party }
  def player(creature_id) = @mutex.synchronize { @players[creature_id.to_s] }

  # The player's own level wins over the party's; nil when neither is set.
  def target(creature_id) = @mutex.synchronize { @players[creature_id.to_s] || @party }

  # nil clears it.
  def set_party(value) = update { @party = level(value) }

  def set_player(creature_id, value)
    update do
      v = level(value)
      v ? @players[creature_id.to_s] = v : @players.delete(creature_id.to_s)
    end
  end

  # Levels the Creature is below its target, or below `floor` (the level a
  # rebuilt character had). Never negative: a level is not taken back.
  def owed(accessor, floor: nil)
    return 0 unless Array(accessor.tags).map(&:to_s).include?('player_character')
    t = [target(accessor.id), floor].compact.max or return 0
    [t - accessor.total_level, 0].max
  end

  # Levels are taken with no other request in between, so a request that
  # arrives twice cannot take them twice.
  def taking(&block) = @taking.synchronize(&block)

  private

  def level(value)
    n = Integer(value.to_s, exception: false)
    n if n && n.between?(1, LevelTargets.max)
  end

  def update
    @mutex.synchronize do
      yield
      persist!
    end
  end

  def persist!
    FileUtils.mkdir_p(File.dirname(@data_path))
    tmp = "#{@data_path}.tmp"
    File.write(tmp, JSON.pretty_generate('party' => @party, 'players' => @players))
    File.rename(tmp, @data_path)
  end
end
