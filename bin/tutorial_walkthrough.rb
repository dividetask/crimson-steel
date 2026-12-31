#!/usr/bin/env ruby
# What the New Character tutorial shows a character, page by page, as Markdown
# (docs/project/player_creation.md → The tutorial): the text of every page on
# its Class's path, its own Items, and each picture named where it stands,
# with the note of one still to make.
#
#   bundle exec ruby bin/tutorial_walkthrough.rb Cottonballs
#   bundle exec ruby bin/tutorial_walkthrough.rb --class cleric
#
# It reads a copy of data/, so the campaign is never touched.
require 'tmpdir'
require 'fileutils'

root = File.expand_path('..', __dir__)
copy = Dir.mktmpdir('tutorial-walkthrough')
FileUtils.cp_r(File.join(root, 'data', '.'), copy)
ENV['RACK_ENV'] ||= 'test'
ENV['CRIMSON_DATA_DIR'] = copy
$stdout = $stderr.tap { $real_out = $stdout }
require File.join(root, 'app')
$stdout = $real_out

if ARGV[0] == '--class'
  puts CreationTutorial.walkthrough(ARGV[1].to_s.downcase)
else
  acc = Creatures::Dataset.all.values.map { |c| Creatures::Accessor.new(c) }.find { |a| a.name.to_s.casecmp?(ARGV[0].to_s) } or
    abort "No character named #{ARGV[0].inspect}."
  key = Array(acc.leveling_classes).first.to_a.first.to_s
  # A rebuild opens on the Class an Archetype belongs to (PlayerCreation.rebuild_prefill).
  cls = (Creatures::Advancement.classes[key] || {})['parent_class'] || key
  icon = ->(stack) { ItemIcons.map[stack.name_override.to_s] || ItemIcons.map[stack.item_type.to_s] }
  puts "# #{acc.name}: #{cls.capitalize}\n\n"
  puts CreationTutorial.walkthrough(cls, gear: CreationTutorial.gear(CreatureSheet.inventory(acc), icon: icon))
end
