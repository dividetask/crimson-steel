require 'yaml'

# Spell Icon Map — Spell name -> icon file under public/spell_images/, read
# from docs/common/abilities/spell_icons.yaml.
module SpellIcons
  PATH = File.expand_path('../docs/common/abilities/spell_icons.yaml', __dir__)
  WEB_DIR = '/spell_images'.freeze

  module_function

  def map
    @map ||= load
  end

  def load(path = PATH)
    data = File.exist?(path) ? (YAML.safe_load_file(path) || {}) : {}
    (data['icons'] || {}).each_with_object({}) { |(k, v), h| h[k.to_s] = v.to_s }
  end

  # The Variant's own name wins over its catalog Spell name.
  def web_path(name, spell = nil)
    file = map[name.to_s] || (spell && map[spell.to_s])
    file && "#{WEB_DIR}/#{file}"
  end

  def reset!
    @map = nil
  end
end
