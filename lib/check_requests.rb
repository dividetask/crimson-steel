require 'securerandom'

# Public checks a player asked to roll from their sheet in the app
# (docs/project/android_app.md → Rolling). Each waits for the DM's Approve,
# which may carry a fudge; the phone then rolls it. Test rolls never come
# here. Kept in memory: a restart drops the waiting ones, and the phone asks
# again.
class CheckRequests
  def self.instance = (@instance ||= new)

  def self.instance=(store)
    @instance = store
  end

  def initialize
    @entries = []
    @mutex = Mutex.new
  end

  # +roll+: what the phone will roll (name, dice_count, tn, starting_value).
  def add(creature_id:, creature_name:, roll:)
    entry = { 'id' => SecureRandom.hex(6), 'creature_id' => creature_id.to_s, 'creature_name' => creature_name.to_s,
              'roll' => roll, 'status' => 'waiting', 'fudge' => nil, 'at' => Time.now.to_i }
    @mutex.synchronize do
      # One at a time per Character: a new ask replaces the old.
      @entries.reject! { |e| e['creature_id'] == entry['creature_id'] }
      @entries << entry
    end
    entry.dup
  end

  def find(id) = @mutex.synchronize { @entries.find { |e| e['id'] == id.to_s }&.dup }

  def waiting = @mutex.synchronize { @entries.select { |e| e['status'] == 'waiting' }.map(&:dup) }

  # The DM's Approve, with a fudge and a modifier (an Untyped Bonus or
  # Penalty on this roll alone, folded into its TN). Returns the entry, or
  # nil when it is gone.
  def approve(id, fudge, modifier = 0)
    @mutex.synchronize do
      e = @entries.find { |x| x['id'] == id.to_s && x['status'] == 'waiting' } or return nil
      e['status'] = 'approved'
      e['fudge'] = ActionFlow::FUDGES.include?(fudge.to_s) && fudge.to_s != 'none' ? fudge.to_s : nil
      mod = Integer(modifier.to_s, exception: false).to_i
      e['modifier'] = mod
      unless mod.zero?
        list = Array(e['roll']['bonus_penalty_list']) + [[DiceResolution::UNTYPED, mod]]
        tn = DiceResolution.compute_target_number(list)
        e['roll'] = e['roll'].merge('tn' => tn[:tn], 'starting_value' => tn[:starting_value])
      end
      e.dup
    end
  end

  # Denied, cancelled on the phone, or rolled. +creature_id+ limits it to that Character's own.
  def remove(id, creature_id: nil)
    @mutex.synchronize do
      before = @entries.length
      @entries.reject! { |e| e['id'] == id.to_s && (creature_id.nil? || e['creature_id'] == creature_id.to_s) }
      @entries.length != before
    end
  end

  def clear! = @mutex.synchronize { @entries.clear }
end
