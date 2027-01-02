require 'yaml'
require 'fileutils'
require_relative 'data_dir'

# The Pending Issues tab (docs/project/pending_issues.md): issues waiting for a
# test that needs particular data. Each is a folder under pending_issues/ with
# an issue.yml and a data/ folder; loading an issue replaces data/ with that
# folder. The live campaign is backed up once, before the first load, and
# Restore puts it back however many set-ups were loaded since.
module PendingIssues
  ROOT        = File.expand_path('../pending_issues', __dir__)
  BACKUP_ROOT = File.expand_path('../data_backups', __dir__)
  # This machine's own state, not campaign data: never replaced or restored.
  KEEP = %w[devices.json hotspot.json hotspot_state.json].freeze
  # The live campaign's data/, kept under BACKUP_ROOT while a set-up is loaded.
  LIVE = 'live'.freeze
  # In it: which set-up is loaded, and since when. A dot file, so `entries`
  # never copies it into data/.
  LOADED = '.loaded'.freeze
  # A backup of the version that made one per load: <date>-<time>-<issue id>.
  EARLIER = /\A\d{8}-\d{6}-.+\z/

  class EarlierBackups < StandardError; end

  Issue = Struct.new(:id, :title, :session, :test, :reference, :dir, keyword_init: true) do
    def data_dir = File.join(dir, 'data')
    def data? = File.directory?(data_dir)
  end

  module_function

  def all(root: ROOT)
    Dir.glob(File.join(root, '*', 'issue.yml')).sort.map do |path|
      dir = File.dirname(path)
      yml = (YAML.safe_load_file(path) rescue nil) || {}
      Issue.new(id: File.basename(dir), title: yml['title'] || File.basename(dir),
                session: yml['session'], test: yml['test'], reference: yml['reference'], dir: dir)
    end
  end

  def find(id, root: ROOT) = all(root: root).find { |i| i.id == id }

  # The set-up loaded now, as { id:, at: }, or nil while data/ is the live
  # campaign.
  def loaded(backup_root: BACKUP_ROOT)
    dir = File.join(backup_root, LIVE)
    return nil unless File.directory?(dir)
    yml = (YAML.safe_load_file(File.join(dir, LOADED)) rescue nil) || {}
    { id: yml['issue'].to_s, at: yml['at'].to_s }
  end

  def load!(issue, data_root: DataDir.root, backup_root: BACKUP_ROOT)
    raise ArgumentError, "#{issue.id} has no data folder" unless issue.data?
    # With earlier backups left, data/ may be the live campaign or a set-up:
    # backing it up as the live campaign could be wrong.
    raise EarlierBackups, 'earlier backups remain' if earlier_backups(backup_root: backup_root).any?
    # With a set-up loaded, data/ holds test data: only the live campaign is kept.
    backup_live!(data_root: data_root, backup_root: backup_root) unless loaded(backup_root: backup_root)
    replace!(from: issue.data_dir, data_root: data_root)
    File.write(File.join(backup_root, LIVE, LOADED),
               YAML.dump('issue' => issue.id, 'at' => Time.now.strftime('%Y-%m-%d %H:%M')))
    reload!
  end

  # Puts the live campaign back and removes its backup. Returns what was
  # loaded, or nil when nothing was.
  def restore!(data_root: DataDir.root, backup_root: BACKUP_ROOT)
    was = loaded(backup_root: backup_root) or return nil
    live = File.join(backup_root, LIVE)
    replace!(from: live, data_root: data_root)
    FileUtils.rm_rf(live)
    reload!
    was
  end

  # Copied under another name first: a copy cut short is never taken for the
  # live campaign. Never over a backup that is there.
  def backup_live!(data_root:, backup_root:)
    dest = File.join(backup_root, LIVE)
    raise ArgumentError, 'the live campaign is backed up already' if File.exist?(dest)
    part = "#{dest}.partial"
    FileUtils.rm_rf(part)
    FileUtils.mkdir_p(part)
    entries(data_root).each { |e| FileUtils.cp_r(File.join(data_root, e), part) }
    File.rename(part, dest)
    dest
  end

  # Backups of the version that made one per load, oldest first. The oldest
  # holds data/ as it was before the first of those loads; which of them the
  # DM wants back is the DM's call, so none is restored or removed unasked.
  def earlier_backups(backup_root: BACKUP_ROOT)
    Dir.glob(File.join(backup_root, '*')).select { |d| File.directory?(d) && File.basename(d).match?(EARLIER) }
       .map { |d| File.basename(d) }.sort
  end

  def restore_earlier!(name, data_root: DataDir.root, backup_root: BACKUP_ROOT)
    dir = earlier_dir(name, backup_root) or return nil
    replace!(from: dir, data_root: data_root)
    FileUtils.rm_rf(dir)
    reload!
    name
  end

  def delete_earlier!(name, backup_root: BACKUP_ROOT)
    dir = earlier_dir(name, backup_root) or return nil
    FileUtils.rm_rf(dir)
    name
  end

  # Only a folder the list shows: never a path out of BACKUP_ROOT, never LIVE.
  def earlier_dir(name, backup_root)
    earlier_backups(backup_root: backup_root).include?(name.to_s) ? File.join(backup_root, name.to_s) : nil
  end

  def replace!(from:, data_root:)
    FileUtils.mkdir_p(data_root)
    entries(data_root).each { |e| FileUtils.rm_rf(File.join(data_root, e)) }
    entries(from).each { |e| FileUtils.cp_r(File.join(from, e), data_root) }
  end

  def entries(dir)
    return [] unless File.directory?(dir)
    Dir.children(dir).reject { |e| e.start_with?('.') || KEEP.include?(e) }
  end

  # Every store that holds data/ in memory reads it again on next use; flows
  # and requests in progress name Creatures that may no longer exist.
  def reload!
    Encounter.reset!
    Chronicle.store = nil
    Conditions.reset!
    Creatures.reset!
    Atlas.state = nil
    Equipment.reset!
    RollLog.reset!
    SceneRound.reset!
    DiceColors.reset!
    LevelTargets.reset!
    ActionFlows.instance = nil
    CheckRequests.instance = nil
    PlayerRequests.instance = nil
    TurnSaveFeed.instance = nil
    clear_group_checks! if defined?(GROUP_CHECKS)
    # The save point's own Roll Log is history: nothing from before it is the Recent Action.
    ActionFlows.instance.clear_table!
  end
end
