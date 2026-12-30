# The level-up specs were written when only the Barbarian had to take an
# Archetype (Archetype Required Count 3) and Bards and Clerics had none. This
# keeps those rules for them, so they go on testing what they were written
# for; spec/archetype_spec.rb tests the rules as they are now.
module ArchetypesBefore
  NEW_PARENTS = %w[bard cleric].freeze

  def keep_archetypes_as_before
    allow(Creatures::LevelUp).to receive(:archetypes).and_wrap_original do |orig, rec, key|
      next nil if NEW_PARENTS.include?(key.to_s)
      choice = orig.call(rec, key)
      choice && choice.merge(required: choice[:keys].length >= 3)
    end
  end
end
