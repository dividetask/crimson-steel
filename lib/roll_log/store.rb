require_relative '../input_cleaning'
require_relative '../data_dir'
require 'json'
require 'fileutils'

module RollLog
  # Append-only log of player Skill Rolls, persisted to data/roll_log.json.
  # Players POST each Roll here from the compact roll stub so the DM sees every
  # roll — and its full history — on the DM Page. Newest entries surface first.
  class Store
    DATA_PATH   = DataDir.path('roll_log.json')
    MAX_ENTRIES = 1000

    attr_reader :data_path

    def self.load(data_path: DATA_PATH)
      raw = File.exist?(data_path) ? (JSON.parse(File.read(data_path)) rescue {}) : {}
      new(raw, data_path: data_path)
    end

    def initialize(raw = {}, data_path: DATA_PATH)
      @data_path = data_path
      @entries   = Array((raw['entries'] rescue nil)).map { |e| normalize(e) }
      @next_id   = Integer((raw['next_id'] rescue nil) || (max_id + 1))
    end

    # Every Roll, newest first. `limit` caps the count returned.
    def recent(limit = nil)
      sorted = @entries.sort_by { |e| -e['id'] }
      limit ? sorted.first(limit) : sorted
    end

    def add(attrs)
      entry = normalize(attrs)
      entry['id'] = @next_id
      @next_id += 1
      @entries << entry
      @entries = @entries.last(MAX_ENTRIES)
      persist!
      entry
    end

    def clear!
      @entries = []
      persist!
    end

    def to_h
      { 'entries' => @entries, 'next_id' => @next_id }
    end

    def persist!
      FileUtils.mkdir_p(File.dirname(@data_path))
      tmp = "#{@data_path}.tmp"
      File.write(tmp, JSON.pretty_generate(to_h))
      File.rename(tmp, @data_path)
    end

    private

    NAME_MAX = 200

    # A Roll can be posted by any device (POST /dm/roll), so every field is
    # brought to its type and the names to one bounded line.
    def normalize(entry)
      e = stringify(entry)
      int = InputCleaning.method(:int)
      cid = e['creature_id']
      {
        'id'                 => (e['id'] ? Integer(e['id']) : nil),
        'creature_id'        => (cid.is_a?(Integer) || (cid.is_a?(String) && cid.match?(/\A[\w:-]{1,40}\z/)) ? cid : nil),
        'creature_name'      => InputCleaning.text(e['creature_name'], max: NAME_MAX),
        'roll_name'          => InputCleaning.text(e['roll_name'], max: NAME_MAX),
        'ranks'              => int.(e['ranks']),
        'tn'                 => int.(e['tn']),
        'base_tn'            => (e['base_tn'].nil? ? nil : int.(e['base_tn'])),
        'bonus_penalty_list' => normalize_bpl(e['bonus_penalty_list']),
        'dice_count'         => int.(e['dice_count']),
        'starting_value'     => int.(e['starting_value']),
        'dice'               => (e['dice'].is_a?(Array) ? e['dice'].first(200) : []).map { |d| d.nil? ? nil : int.(d) },
        'dois'               => int.(e['dois']),
        'critical_count'     => int.(e['critical_count']),
        # Methodical's (feats.yaml); nil is the Default Fumble Threshold.
        'fumble_threshold'   => (e['fumble_threshold'].nil? ? nil : int.(e['fumble_threshold'])),
        'at'                 => int.(e['at']),
        # Rolled for a creature no player plays: kept off the players' tablets.
        'dm_only'            => e['dm_only'] == true,
        # The Scene it was rolled in: a Recent Action from another Scene is not shown.
        'scene_id'           => (e['scene_id'].nil? ? nil : int.(e['scene_id']))
      }
    end

    def stringify(h)
      h.respond_to?(:transform_keys) ? h.transform_keys(&:to_s) : {}
    end

    # The TN Bonus/Penalty list as `[type, amount]` pairs (type String,
    # amount Integer) — the shape DiceResolution.with_ascendancy expects when
    # the Log page rebuilds the TN math. Anything malformed is dropped.
    def normalize_bpl(list)
      (list.is_a?(Array) ? list.first(50) : []).filter_map do |pair|
        type, amount = pair
        next if !pair.is_a?(Array) || type.nil? || amount.nil?
        [InputCleaning.text(type, max: 40), InputCleaning.int(amount)]
      end
    end

    def max_id
      @entries.map { |e| e['id'].to_i }.max || 0
    end
  end

  module_function

  def store
    @store ||= Store.load
  end

  def reset!
    @store = nil
  end
end
