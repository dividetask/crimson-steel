require 'spec_helper'
require 'tmpdir'
require 'effect_log'

# docs/project/effect_log.md
RSpec.describe EffectLog do
  let(:tmp) { Dir.mktmpdir('effects') }
  let(:store) { Conditions::Store.new({}, data_path: File.join(tmp, 'conditions.json')) }
  def log = (Dir[File.join(tmp, 'logs', '*-effects.log')].map { |f| File.read(f, encoding: 'UTF-8') }.join)

  before do
    EffectLog.dir = File.join(tmp, 'logs')
    EffectLog.namer = ->(id) { id.to_s == '7' ? 'Thora' : nil }
    EffectLog.context = -> { 'social · scene 121 · no combat' }
    EffectLog.request = 'POST /api/turn/requests (tablet of #7)'
    EffectLog.enabled = true
  end

  after do
    EffectLog.enabled = false
    EffectLog.dir = EffectLog.namer = EffectLog.context = EffectLog.request = nil
    FileUtils.remove_entry(tmp)
  end

  it 'writes what changed on whom, with the request and the game as it stood' do
    inst = store.instance_for(7)
    inst.apply_hit_point_damage(minor: 3)
    inst.inflict_affliction('bleeding', inflicter_tier: 1, delta: 2)
    inst.apply_named_effect('prone', source_id: 'test')
    store.persist!
    expect(log).to include('Kind', 'effects', 'POST /api/turn/requests (tablet of #7) · social · scene 121 · no combat')
    expect(log).to include('Thora (#7): Minor damage 0 → 3', 'Bleeding potency 0 → 2', '+ prone')
  end

  it 'writes nothing when a save changed nothing' do
    store.persist!
    expect(log).to eq('')
  end

  it 'logs a deleted creature\'s Conditions going, and a turn taken back' do
    store.instance_for(9).apply_hit_point_damage(major: 2)
    was = store.snapshot
    store.persist!
    store.forget!(9)
    expect(log).to include('Creature #9: Major damage 0 → 2', 'Creature #9: Major damage 2 → 0')
    store.restore!(was)
    expect(log.scan('Major damage 0 → 2').size).to eq(2)
  end

  it 'is off unless the server turns it on' do
    EffectLog.enabled = false
    store.instance_for(7).apply_hit_point_damage(minor: 1)
    store.persist!
    expect(log).to eq('')
  end
end
