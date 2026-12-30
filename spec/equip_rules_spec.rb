require 'spec_helper'
require_relative '../app'

# Troubleshooting T-07: equip rules.
RSpec.describe EquipRules do
  let(:cat) { Equipment.catalog }
  def st(type, equipped: false) = Equipment::Stack.new(item_type: type, equipped: equipped)
  def block(inv, type) = EquipRules.blockers(inv, st(type), cat)

  it 'keeps a two-handed weapon alone' do
    inv = [st('Battleaxe', equipped: true), st('Club', equipped: true)]
    expect(block(inv, 'Great sword')).to include(unequip: [0, 1], choose: false)
    expect(block([st('Great sword', equipped: true)], 'Club')).to include(unequip: [0], choose: false)
  end

  it 'allows two one-handed weapons and asks which to drop for a third' do
    expect(block([st('Battleaxe', equipped: true)], 'Club')).to be_nil
    inv = [st('Battleaxe', equipped: true), st('Club', equipped: true)]
    expect(block(inv, 'Hand axe')).to include(unequip: [0, 1], choose: true)
  end

  it 'fills each slot once, but carries any number in the bag' do
    expect(block([st('Ring', equipped: true)], 'Ring')).to be_nil
    expect(block([st('Ring', equipped: true), st('Ring', equipped: true)], 'Ring')).to include(unequip: [0, 1], choose: true)
    expect(block([st('Hat', equipped: true)], 'Hat')).to include(unequip: [0], choose: false)
    expect(block([st('Leather armor', equipped: true)], 'Light wooden shield')).to be_nil
    expect(block([st('Light wooden shield', equipped: true)], 'Tower shield')).to include(unequip: [0])
    expect(block([st('Drums', equipped: true)], 'Lute')).to be_nil
  end

  it 'ignores what is not equipped' do
    expect(block([st('Great sword')], 'Club')).to be_nil
  end
end
