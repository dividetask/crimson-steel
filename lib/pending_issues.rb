require 'yaml'
require 'fileutils'
require_relative 'data_dir'

# The Pending Issues tab (docs/project/pending_issues.md): issues waiting for a
# test that needs particular data. Each is a folder under pending_issues/ with
# an issue.yml and a data/ folder; loading an issue replaces data/ with that
# folder, after backing the current data/ up so it can be restored.
module PendingIssues
  ROOT        = File.expand_path('../pending_issues', __dir__)
  BACKUP_ROOT = File.expand_path('../data_backups', __dir__)
  # This machine's own state, not campaign data: never replaced or restored.
  KEEP = %w[devices.json hotspot.json hotspot_state.json].freeze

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

  def load!(issue, data_root: DataDir.root, backup_root: BACKUP_ROOT)
    raise ArgumentError, "#{issue.id} has no data folder" unless issue.data?
    backup!(data_root: data_root, backup_root: backup_root, label: issue.id)
    replace!(from: issue.data_dir, data_root: data_root)
    reload!
  end

  # Newest first.
  def backups(backup_root: BACKUP_ROOT) = Dir.glob(File.join(backup_root, '*')).select { |d| File.directory?(d) }.sort.reverse

  # Puts back the newest backup and removes it, so a second Restore goes one
  # load further back.
  def restore!(data_root: DataDir.root, backup_root: BACKUP_ROOT)
    newest = backups(backup_root: backup_root).first or return nil
    replace!(from: newest, data_root: data_root)
    FileUtils.rm_rf(newest)
    reload!
    File.basename(newest)
  end

  def backup!(data_root:, backup_root:, label:)
    dest = File.join(backup_root, "#{Time.now.strftime('%Y%m%d-%H%M%S')}-#{label}")
    FileUtils.mkdir_p(dest)
    entries(data_root).each { |e| FileUtils.cp_r(File.join(data_root, e), dest) }
    dest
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
    TurnUndo.reset!
    clear_group_checks! if defined?(GROUP_CHECKS)
    # The save point's own Roll Log is history: nothing from before it is the Recent Action.
    ActionFlows.instance.clear_table!
  end
end
