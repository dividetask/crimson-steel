module Encounter
  # What a weapon has to have drawn before it attacks
  # (encounter_design.md → Draw).
  module Draw
    module_function

    # nil for a weapon that draws nothing (melee, natural), else
    # { key:, label:, thrown: }. Ammunition is shared by every weapon that
    # takes it (an Arrow suits any bow); a thrown weapon is its own piece.
    def piece(ranged:, natural:, tags:, ammo_type:, item_type:, display_name:)
      return nil unless ranged && !natural
      if Array(tags).map(&:to_s).include?('thrown')
        { key: "thrown:#{item_type}", label: display_name.to_s, thrown: true }
      else
        ammo = ammo_type.to_s.empty? ? 'Ammunition' : ammo_type.to_s
        { key: "ammo:#{ammo}", label: ammo, thrown: false }
      end
    end

    # A piece's name from its key alone, for a piece whose weapon is gone.
    def label_of(key)
      key.to_s.split(':', 2).last.to_s
    end
  end
end
