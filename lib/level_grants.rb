require_relative 'data_dir'
require 'json'
require 'fileutils'

# Levels the DM has granted a Player Character that its player has yet to take
# (docs/project/level_up.md).
#
# Stored in data/level_grants.json as { "<creature id>" => count }.
class LevelGrants
  DATA_PATH = DataDir.path('level_grants.json').freeze

  class << self
    attr_writer :instance

    def instance = (@instance ||= new)
    def reset! = (@instance = nil)
  end

  def initialize(data_path = DATA_PATH)
    @data_path = data_path
    @mutex = Mutex.new
    @taking = Mutex.new
    @map = File.exist?(@data_path) ? (JSON.parse(File.read(@data_path)) rescue {}) : {}
  end

  def available(creature_id) = @mutex.synchronize { @map[creature_id.to_s].to_i }

  # Grant levels, or take granted ones back with a negative amount. Returns
  # what is left to take, never below zero.
  def grant(creature_id, amount = 1)
    @mutex.synchronize do
      key  = creature_id.to_s
      left = [@map[key].to_i + amount.to_i, 0].max
      return left if left == @map[key].to_i

      left.zero? ? @map.delete(key) : @map[key] = left
      persist!
      left
    end
  end

  # A level was taken: it uses up a granted one, when there is one.
  def spend(creature_id) = grant(creature_id, -1)

  # One level at a time. Whether a level waits is checked, the level taken and
  # the granted one used up with no other request in between, so a request
  # that arrives twice cannot take two levels on one grant.
  def taking(&block) = @taking.synchronize(&block)

  private

  def persist!
    FileUtils.mkdir_p(File.dirname(@data_path))
    tmp = "#{@data_path}.tmp"
    File.write(tmp, JSON.pretty_generate(@map))
    File.rename(tmp, @data_path)
  end
end
