require 'fileutils'
require 'time'
require_relative 'device_logs'

# The effects log (docs/project/effect_log.md): every change to a Creature's
# Conditions — damage, healing, Afflictions, Conditions and spell effects,
# Mana, magic toxicity — written to device-logs/<yyyymmdd>-effects.log as it is
# saved, with the request that caused it. For troubleshooting only: nothing
# reads it back.
#
# It compares what Conditions::Store saves with what it saved last, so a change
# is logged whatever code made it. Off unless the server turns it on (app.rb):
# the specs write nothing.
module EffectLog
  COUNTERS = {
    'mana_spent' => 'Mana spent', 'magic_toxicity' => 'Magic toxicity', 'shock' => 'Shock',
    'acid_counter' => 'Pain', 'elemental_wound' => 'Elemental wound', 'mana_max_lost' => 'Mana maximum lost'
  }.freeze

  class << self
    attr_accessor :enabled
    # Creature id → its name; nil when it has none (a deleted Creature).
    attr_accessor :namer
    # → "Social Encounter · Scene 121 · no combat", the game as it stands.
    attr_accessor :context
    attr_writer :dir

    def dir = @dir || DeviceLogs::DIR

    # The request under way on this thread, set by the routes: a String, or a
    # lambda giving one — "POST /api/… (DM tablet)".
    def request=(text)
      Thread.current[:effect_log_request] = text
    end

    # +before+ / +after+: Creature id → its saved Conditions State (string keys).
    def record(before, after, now: Time.now)
      return unless enabled
      lines = (before.keys | after.keys).filter_map do |id|
        changes = changes(before[id] || {}, after[id] || {})
        "  #{name(id)}: #{changes.join('; ')}" unless changes.empty?
      end
      write(lines, now) unless lines.empty?
    rescue StandardError => e
      warn "EffectLog: #{e.class}: #{e.message}"
    end

    # What differs between two saved States, one phrase each.
    def changes(old, new)
      out = []
      %w[minor moderate major].each do |sev|
        out << moved("#{sev.capitalize} damage", old.dig('hp_damage', sev), new.dig('hp_damage', sev))
        attrs = (old.dig('ability_damage', sev) || {}).keys | (new.dig('ability_damage', sev) || {}).keys
        attrs.each do |a|
          out << moved("#{sev.capitalize} #{a.upcase} damage", old.dig('ability_damage', sev, a), new.dig('ability_damage', sev, a))
        end
      end
      out << moved('Temporary HP', old.dig('temporary_hit_points', 'amount'), new.dig('temporary_hit_points', 'amount'))
      COUNTERS.each { |key, label| out << moved(label, old[key], new[key]) }
      names = (old['afflictions'] || {}).keys | (new['afflictions'] || {}).keys
      names.each do |n|
        out << moved("#{n.to_s.tr('_', ' ').capitalize} potency", old.dig('afflictions', n, 'potency'), new.dig('afflictions', n, 'potency'))
      end
      was, now = effect_labels(old), effect_labels(new)
      out.concat((now - was).map { |l| "+ #{l}" }).concat((was - now).map { |l| "− #{l}" })
      out.compact
    end

    private

    def moved(label, from, to)
      from, to = from.to_i, to.to_i
      "#{label} #{from} → #{to}" unless from == to
    end

    # A Condition's or spell effect's name, once however many Mechanics it has;
    # an unnamed Active Effect by what it changes.
    def effect_labels(state)
      plain = Array(state['effects']).map do |e|
        e.dig('metadata', 'effect_name') ||
          "#{e['bonus_type']} #{e['amount']} to #{Array(e['target_key']).join(', ')} (#{e['source_id']})"
      end
      (plain + Array(state['named_effect_mechanics']).map { |m| m['effect_name'] || m['source_id'] }).map(&:to_s).uniq
    end

    def name(id)
      n = (namer&.call(id) rescue nil)
      n.to_s.empty? ? "Creature ##{id}" : "#{n} (##{id})"
    end

    def write(lines, now)
      FileUtils.mkdir_p(dir)
      path = File.join(dir, "#{now.strftime('%Y%m%d')}-effects.log")
      head = File.exist?(path) ? '' : DeviceLogs.header('Kind' => 'effects', 'Started' => now.iso8601,
                                                         'Server commit' => DeviceLogs.server_commit)
      req = Thread.current[:effect_log_request]
      req = (req.call rescue nil) if req.respond_to?(:call)
      where = [req || 'no request', (context&.call rescue nil)].compact.join(' · ')
      File.write(path, "#{head}#{now.strftime('%H:%M:%S')}  #{where}\n#{lines.join("\n")}\n", mode: 'a', encoding: 'UTF-8')
    end
  end
end
