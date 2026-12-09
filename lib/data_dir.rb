require_relative 'data_dir'
# Where the campaign's data files live: data/ at the repo root, or
# CRIMSON_DATA_DIR. The specs point it at an empty temp dir, so they run on the
# docs/ *.example files alone and never read or write the real campaign.
module DataDir
  def self.root = ENV.fetch('CRIMSON_DATA_DIR', File.expand_path('../data', __dir__))

  def self.path(*parts) = File.join(root, *parts)
end
