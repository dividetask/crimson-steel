require_relative '../data_dir'
require 'yaml'
require 'fileutils'
require_relative 'record'

module Creatures
  # Loads + indexes every `creatures_data_*.{yaml,json}` file. For each
  # logical data file the loader prefers a writable copy under `data/`
  # over the read-only `docs/common/creatures/` example (mirroring the
  # Equipment / Encounter / Chronicle overlay pattern). Each file's
  # `characters` list is validated and normalized through
  # Creatures::Record; the merged set is keyed by integer id.
  #
  # Mutations (Spawn Creature From Template, Delete Creature) are written
  # straight back to `data/<source-file>` so spawned Creatures survive a
  # restart instead of living only in memory.
  module Dataset
    EXAMPLE_DIR  = File.expand_path('../../docs/common/creatures', __dir__)
    DEFAULT_DATA_DIR = DataDir.root
    PATTERN      = 'creatures_data_*.{yaml,yml,json}'.freeze

    module_function

    # The writable overlay directory. Overridable (e.g. tests point it at
    # a tmpdir) so persistence never touches the live `data/` dir.
    def data_dir
      @data_dir ||= DEFAULT_DATA_DIR
    end

    def data_dir=(dir)
      @data_dir = dir
    end

    # Returns the loaded dataset hash: { id (Integer) => record }.
    def all
      load! unless defined?(@records) && @records
      @records
    end

    def get(id)
      all[Integer(id)]
    end

    def ids_in_load_order
      load! unless defined?(@order) && @order
      @order
    end

    # A record's `:source` is the writable overlay basename (no
    # `.example`), e.g. `creatures_data_enemies.yaml`. The example file
    # `creatures_data_enemies.example.yaml` maps onto that same key, so a
    # `data/` copy transparently overrides the shipped example.
    def overlay_name(basename)
      basename.sub(/\.example(\.[^.]+)\z/, '\1')
    end

    # The logical source basenames (overlay form). Union of the data dir
    # (already overlay-named) and the example dir (mapped to overlay form).
    def source_files
      names = {}
      Dir.glob(File.join(data_dir, PATTERN)).each { |p| names[File.basename(p)] = true }
      Dir.glob(File.join(EXAMPLE_DIR, PATTERN)).each { |p| names[overlay_name(File.basename(p))] = true }
      names.keys.sort
    end

    # The path a given source is loaded from: the `data/` overlay when
    # present, otherwise the read-only `.example` file in the docs dir.
    def load_path_for(basename)
      overlay = File.join(data_dir, basename)
      return overlay if File.exist?(overlay)
      ext = File.extname(basename)
      example = File.join(EXAMPLE_DIR, "#{File.basename(basename, ext)}.example#{ext}")
      File.exist?(example) ? example : File.join(EXAMPLE_DIR, basename)
    end

    # The path mutations are written to — always the `data/` overlay.
    def data_path_for(basename)
      File.join(data_dir, basename)
    end

    # An id in both a `data/` file and a shipped example: the campaign's own
    # record wins (a Creature spawned there before the example gained that
    # id), with a warning. Two `data/` files sharing an id is an error.
    # Nothing is kept from a load that fails, so a half-read dataset can
    # never be shown or written back.
    def load!
      @records = nil
      @last_id = nil
      @order   = nil
      found = []
      source_files.each do |basename|
        path = load_path_for(basename)
        next unless File.exist?(path)
        own = path.start_with?(File.join(data_dir, ''))
        data = YAML.safe_load_file(path) || {}
        (data['characters'] || []).each do |raw|
          rec = Creatures::Record.normalize(raw, source: basename)
          rec[:source] = basename
          found << [rec, own]
        end
      end
      kept = {}
      found.each do |rec, own|
        prev = kept[rec[:id]]
        if prev.nil? || (own && !prev[1])
          warn "[creatures] id #{rec[:id]}: #{rec[:source]} replaces the example's #{prev[0][:name]}" if prev
          kept[rec[:id]] = [rec, own]
        elsif !own
          warn "[creatures] id #{rec[:id]}: the example's #{rec[:name]} is skipped; #{prev[0][:source]} has that id"
        else
          raise ArgumentError, "Creature id #{rec[:id]} appears in multiple " \
                               "creatures_data_* files (second sighting in #{rec[:source]})"
        end
      end
      order = found.filter_map { |rec, _| rec[:id] if kept[rec[:id]][0].equal?(rec) }
      @records = kept.transform_values(&:first)
      @order = order
      seed_campaign!
      self
    end

    # Once a campaign has a creature file of its own in `data/`, every shipped
    # example still in use is copied there too, so the campaign stops reading
    # `docs/`: a later change to an example never reaches it.
    def seed_campaign!
      return if Dir.glob(File.join(data_dir, PATTERN)).empty?
      missing = @records.values.map { |r| r[:source] }.uniq.compact
                        .reject { |b| File.exist?(data_path_for(b)) }
      missing.each { |b| write_source(b) }
    end

    def reset!
      @records = nil
      @last_id = nil
      @order = nil
      @data_dir = nil
    end

    ID_LOCK = Mutex.new

    # Used by Spawn Creature From Template. Allocates a fresh id one past
    # the current maximum across the dataset. An id is handed out once, so
    # two devices creating at the same moment cannot be given the same one.
    def next_id
      ID_LOCK.synchronize do
        load! unless defined?(@records) && @records
        @last_id = [@records.keys.max || 0, @last_id.to_i].max + 1
      end
    end

    # Insert a record and persist its source file. A record's `:source`
    # routes it to a `data/<source-file>`; records with no source (should
    # not happen for spawns, which inherit the template's source) fall
    # back to a default enemies overlay.
    def insert!(record)
      load! unless defined?(@records) && @records
      raise ArgumentError, "Creature id #{record[:id]} already exists" \
        if @records.key?(record[:id])
      record[:source] ||= 'creatures_data_enemies.yaml'
      @records[record[:id]] = record
      @order << record[:id]
      persist_source!(record[:source])
      record
    end

    # Rename a record and persist its source file.
    def rename!(id, name)
      rec = get(id) or return false
      rec[:name] = name.to_s
      persist_source!(rec[:source]) if rec[:source]
      true
    end

    def delete!(id)
      i = Integer(id)
      load! unless defined?(@records) && @records
      rec = @records[i]
      return false unless rec
      @records.delete(i)
      @order.delete(i)
      # The top id is free again for the next spawn (delete_forgets_spec).
      ID_LOCK.synchronize { @last_id = nil if @last_id == i }
      persist_source!(rec[:source]) if rec[:source]
      true
    end

    # Write every in-memory record whose `:source` is `basename` back to
    # that file's `data/` overlay, atomically. Records keep their load
    # order within the file.
    def persist_source!(basename)
      return if basename.nil?
      write_source(basename)
      seed_campaign!
    end

    def write_source(basename)
      characters = @order
                   .map { |id| @records[id] }
                   .select { |r| r && r[:source] == basename }
                   .map { |r| Creatures::Record.serialize(r) }
      out  = { 'characters' => characters }
      path = data_path_for(basename)
      FileUtils.mkdir_p(File.dirname(path))
      tmp = "#{path}.tmp"
      File.write(tmp, YAML.dump(out))
      File.rename(tmp, path)
    end
  end
end
