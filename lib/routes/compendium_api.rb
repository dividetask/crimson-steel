# The Compendium for the Android app (docs/project/compendium.md → The
# tablet's Compendium tab). Same views, same access rule and the same
# source files as /compendium: the text views are the page's own HTML
# turned into blocks (lib/doc_blocks.rb); the Spell and Class lists are
# the rows the page draws.

# ?view=<key> as on the page. Answers the nav too, so one request draws the tab.
get '/api/compendium' do
  load_compendium_view(params[:view])
  page =
    case @view
    when 'spells'
      titl = ->(k) { SpellList.titleize(k) }
      { kind: 'spells', title: 'Spells', lead: SpellList::LEAD,
        spells: @spells_list.map { |r| r.merge(school_label: titl.call(r[:school])) },
        schools: @spell_schools.map { |k| { key: k, label: titl.call(k) } },
        skills: @spell_skills.map { |k| { key: k, label: titl.call(k) } },
        tiers: Creatures::Config.tiers.to_a }
    when 'classes'
      { kind: 'classes', title: 'Classes', lead: ClassList::LEAD, classes: @classes_list }
    else
      { kind: 'doc', blocks: DocBlocks.from_html(erb(:_compendium_doc, layout: false)) }
    end
  api_json(ok: true, view: @view, dm: dm?, nav: Compendium.nav_groups(dm?), page: page)
end

# A Spell's popup: ?name= a Spell list row's name.
get '/api/compendium/spell' do
  info  = CreatureSheet.spell_info(params[:name].to_s)
  spell = info && (Abilities.lookup(info[:base], axis_index: info[:axis]) rescue nil)
  api_json(ok: true, name: params[:name].to_s, spell: spell && SpellDetail.view(spell))
end

# A School's popup: ?name= the School key.
get '/api/compendium/school' do
  key = params[:name].to_s
  api_json(ok: true, title: "#{SpellList.titleize(key)} School", description: SpellList.school_description(key))
end

# A Class's popup: ?name= the Class key (an archetype's too). The table is
# sent as the page prints it, numbers already formatted.
get '/api/compendium/class' do
  d = ClassList.detail(params[:name])
  api_json(ok: true, class: nil) unless d

  tiers = d[:spell_tiers]
  head =
    if tiers
      [[{ text: 'Level', rows: 2 }, { text: 'Mana', rows: 2 }, { text: 'Aligned', rows: 2 },
        { text: 'Unaligned', rows: 2 }, { text: 'Opposed', rows: 2 },
        { text: 'Spells Known', span: tiers.length }, { text: 'Special', rows: 2 }],
       tiers.map { |t| { text: "Tier #{t}" } }]
    else
      [(%w[Level Mana Aligned Unaligned Opposed] + (d[:spell_points] ? ['Spell Points'] : []) + ['Special'])
        .map { |t| { text: t } }]
    end
  rows = d[:progression].map do |r|
    [ClassList.ordinal(r[:level]), r[:mana].to_s, ClassList.signed(r[:aligned]),
     ClassList.signed(r[:unaligned]), ClassList.signed(r[:opposed])] +
      (tiers ? Array(r[:spells_by_tier]).map { |n| n.nil? ? '—' : n.to_i.to_s } : []) +
      (d[:spell_points] ? [r[:spell_points].to_s] : []) +
      [r[:special].empty? ? '—' : r[:special].join(', ')]
  end
  api_json(ok: true, class: {
    key: d[:key], name: d[:name], parent_class: d[:parent_class],
    armor: d[:armor], weapons: d[:weapons], saving_throws: d[:saving_throws],
    skills_line: d[:skills_line], aligned_skills: d[:aligned_skills], all_skills: d[:all_skills],
    table_head: head, table_rows: rows,
    tier_note: Array(d[:tier_advancement]).map { |t| "Tier #{t[:tier]} at level #{t[:level]}" }.join(' · '),
    features: d[:features].map { |g| { level: g[:level], abilities: g[:abilities].map { |a| a.slice(:name, :description) } } },
    archetypes: Array(d[:archetypes]), archetypes_lead: ClassList.archetypes_lead(d[:name])
  })
end
