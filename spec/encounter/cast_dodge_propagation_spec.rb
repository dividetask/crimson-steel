require 'spec_helper'
require_relative '../../app'

# encounter_design.md → Defensive Actions: a Dodge's Competency does not cross
# to the attacker; a Block's does. Spell attacks follow the same rule.
RSpec.describe 'Spell-attack defenses', type: :request do
  let(:helpers) { Sinatra::Application.new! }

  def no_cross(key)
    opts = helpers.send(:cast_defense_branch, key, key.capitalize, { dice_cap: 4, competency_modifier: ['Competency', 2] },
                        speed: 0, save: false, pool: 10)
    opts.reject { |o| o[:kind] == 'info' }.map { |o| o[:patch][:set_no_propagate] }.uniq
  end

  it "keeps a Dodge's Competency off the caster" do
    expect(no_cross('dodge')).to eq([[{ id: 'target', types: %w[Competency Prowess Training Focus] }]])
  end

  it "lets a Block's Competency cross to the caster" do
    expect(no_cross('block')).to eq([[{ id: 'target', types: [] }]])
  end
end
