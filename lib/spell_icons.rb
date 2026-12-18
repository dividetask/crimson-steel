require 'yaml'

# Spell Icon Map — Spell or Ability name -> icon file under
# public/spell_images/, read from docs/common/abilities/spell_icons.yaml.
module SpellIcons
  PATH = File.expand_path('../docs/common/abilities/spell_icons.yaml', __dir__)
  WEB_DIR = '/spell_images'.freeze
  FILE_DIR = File.expand_path('../public/spell_images', __dir__)

  module_function

  def map
    @map ||= load
  end

  def load(path = PATH)
    data = File.exist?(path) ? (YAML.safe_load_file(path) || {}) : {}
    (data['icons'] || {}).each_with_object({}) { |(k, v), h| h[k.to_s] = v.to_s }
  end

  # The Variant's own name wins over its catalog Spell name. A file not made
  # yet is no icon, so a new image shows up without a restart.
  def web_path(name, spell = nil)
    file = [name, spell].compact.map { |n| map[n.to_s] }.find { |f| f && File.exist?(File.join(FILE_DIR, f)) }
    file && "#{WEB_DIR}/#{file}"
  end

  def reset!
    @map = nil
  end
end
