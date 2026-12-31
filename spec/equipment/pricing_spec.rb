require 'equipment'

RSpec.describe Equipment::Pricing do
  let(:catalog) { Equipment::Catalog.load }

  def price(catalog, **fields)
    described_class.unit_price(Equipment::Stack.normalize(fields), catalog)
  end

  it 'prices a Tier 0 Weapon as its Base Price' do
    expect(price(catalog, item_type: 'Long sword', tier: 0)).to eq(35)
  end

  it 'adds the Default Tier Surcharge for a Tier 1 Weapon' do
    expect(price(catalog, item_type: 'Long sword', tier: 1)).to eq(285)
  end

  it 'stacks Property cost into Unit Price' do
    p = price(catalog, item_type: 'Long sword', tier: 1,
                       properties: [{ name: 'Elemental', subtype: 'Fire', cost: 500 }])
    expect(p).to eq(785)
  end

  it 'lets a Per-Item Tier Surcharge override the Default' do
    data = catalog.data.dup
    data['Weapons'] = data['Weapons'].merge(
      'Long sword' => data['Weapons']['Long sword'].merge('tier_surcharge' => { 1 => 100 })
    )
    custom = Equipment::Catalog.new(data)
    expect(price(custom, item_type: 'Long sword', tier: 1)).to eq(135)
  end

  it 'prices Guidance Items from Tier + Bonus Surcharge, ignoring Base Price' do
    expect(price(catalog, item_type: 'Belt of Strength', tier: 1, guidance_bonus: 2)).to eq(1250)
  end

  it 'prices a Tier 0 Guidance Item at the Bonus Surcharge alone' do
    expect(price(catalog, item_type: 'Belt of Strength', tier: 0, guidance_bonus: 2)).to eq(1000)
  end

  it 'divides Ammunition magical cost by the Magical Ammunition Divisor' do
    p = price(catalog, item_type: 'Arrow', tier: 1,
                       properties: [{ name: 'Elemental', subtype: 'Fire', cost: 500 }])
    expect(p).to be_within(1e-9).of(7.75)
  end

  it 'divides non-ammo Consumable magical cost by the Consumable Surcharge Divisor and doubles for Innately Usable' do
    # Alchemist's fire is innately_usable. Tier 1: (25 + 250/10) * 2 = 100.
    expect(price(catalog, item_type: "Alchemist's fire", tier: 1)).to eq(100)
    # Tier 0: 25 * 2 = 50.
    expect(price(catalog, item_type: "Alchemist's fire", tier: 0)).to eq(50)
  end

  it 'prices Currency at value_in_gold' do
    expect(price(catalog, item_type: 'Gold', quantity: 1)).to eq(1.0)
    expect(price(catalog, item_type: 'Silver', quantity: 1)).to eq(0.1)
    expect(price(catalog, item_type: 'Copper', quantity: 1)).to eq(0.01)
  end

  it "prices a Gem at the Stack's own value_in_gold" do
    expect(price(catalog, item_type: 'Gem', value_in_gold: 250, tier: 0)).to eq(250)
  end

  # equipment_tests.md → Item Forms price by their Spell's Tier.
  describe 'a Wand' do
    let(:catalog) { Equipment.catalog }

    def wand(tier, charges, **more) = price(catalog, item_type: 'Wand of Benign Transposition', tier: tier, max_charges: charges, **more)

    it 'is priced by its Tier and the charges it can hold' do
      expect((1..10).map { |n| wand(1, n) }).to eq([250, 750, 1250, 1500, 1875, 2375, 3000, 3750, 4625, 5625])
      expect((0..5).map { |t| wand(t, 3) }).to eq([625, 1250, 5000, 20_000, 80_000, 400_000])
      expect([1, 2, 3, 5, 8, 10].map { |n| wand(0, n) }).to eq([125, 375, 625, 940, 1875, 2815])
      expect(wand(5, 10)).to eq(1_800_000)
    end

    it 'costs the standard price with no charges recorded, and the same empty' do
      expect(wand(1, nil)).to eq(1250)
      expect(wand(1, 3, stored_mana: 0)).to eq(1250)
    end

    it 'leaves the plain Wand at its Base Price' do
      expect(price(catalog, item_type: 'Wand', tier: 0)).to eq(25)
    end
  end
end
