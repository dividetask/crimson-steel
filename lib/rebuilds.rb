require_relative 'data_dir'
require_relative 'creatures'
require 'json'
require 'fileutils'

# Player Characters the DM asked to be rebuilt from scratch
# (docs/project/rebuild_characters.md). Each keeps the record it had when the
# DM asked, so its choices fill in the New Character steps and then the
# levels back up to where it was.
#
# Stored in data/rebuilds.json as
# { "<creature id>" => { "stage" => "create" | "level", "old" => <record> } }.
class Rebuilds
  DATA_PATH = DataDir.path('rebuilds.json').freeze

  class << self
    attr_writer :instance

    def instance = (@instance ||= new)
    def reset! = (@instance = nil)
  end

  def initialize(data_path = DATA_PATH)
    @data_path = data_path
    @mutex = Mutex.new
    @map = File.exist?(@data_path) ? (JSON.parse(File.read(@data_path)) rescue {}) : {}
  end

  # Every one of the ids is rebuilt. One already being rebuilt keeps the
  # record it had when first asked.
  def start!(ids)
    update do
      ids.each do |id|
        rec = Creatures::Dataset.get(id) or next
        old = @map[id.to_s]&.fetch('old', nil) || Creatures::Record.serialize(rec)
        @map[id.to_s] = { 'stage' => 'create', 'old' => old }
      end
    end
  end

  def creating?(id) = stage(id) == 'create'
  def leveling?(id) = stage(id) == 'level'
  def stage(id) = @mutex.synchronize { @map.dig(id.to_s, 'stage') }

  # The record as it was when the DM asked, or nil.
  def old_record(id)
    raw = @mutex.synchronize { @map.dig(id.to_s, 'old') } or return nil
    Creatures::Record.normalize(raw)
  rescue ArgumentError
    nil
  end

  # The level it had: it is owed the levels back.
  def old_level(id)
    return nil unless leveling?(id)
    rec = old_record(id) and Creatures::Accessor.new(rec).total_level
  end

  def created(id) = update { @map[id.to_s]['stage'] = 'level' if @map[id.to_s] }
  def finish(id) = update { @map.delete(id.to_s) }

  private

  def update
    @mutex.synchronize do
      yield
      persist!
    end
  end

  def persist!
    FileUtils.mkdir_p(File.dirname(@data_path))
    tmp = "#{@data_path}.tmp"
    File.write(tmp, JSON.pretty_generate(@map))
    File.rename(tmp, @data_path)
  end
end
