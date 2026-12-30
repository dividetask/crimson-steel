require_relative 'common_docs'
require_relative 'design_docs'

# What the Compendium offers a viewer, shared by the web page and the
# app's /api/compendium so the two cannot drift (docs/project/compendium.md).
module Compendium
  STATIC_VIEWS = %w[glossary spells classes].freeze

  # Chapters used to be keyed by a short name before the concept folder
  # became the key. Old links keep working.
  CHAPTER_ALIASES = {
    'dice'   => 'dice_resolution',
    'checks' => 'check_resolution'
  }.freeze

  COMMON_PREFIX = 'common:'.freeze
  COVERAGE_KEY  = 'common'.freeze

  module_function

  # The view to show for a requested key. Anything else — no key, or a
  # DM-only key requested by a player — opens the book at its first entry,
  # chapter 1.
  def resolve(requested, dm)
    key = CHAPTER_ALIASES.fetch(requested.to_s, requested.to_s)
    views(dm).include?(key) ? key : first_view
  end

  def first_view = CommonDocs.chapters.first&.key || 'glossary'

  def views(dm)
    player = STATIC_VIEWS + CommonDocs.chapters.map(&:key)
    return player unless dm

    player + [COVERAGE_KEY] + CommonDocs.concepts.map { |c| "#{COMMON_PREFIX}#{c.key}" } + DesignDocs.keys
  end

  # The nav, as groups of { key, label, href, chapter, dupe }. Numbered
  # entries never interleave with unnumbered ones: the chapters run in
  # order, then the unnumbered entries, then the Glossary — always last
  # and never numbered.
  def nav_groups(dm)
    dupes = CommonDocs.duplicate_chapters
    entry = lambda do |key, label, chapter = nil|
      { key: key, label: label, href: "/compendium?view=#{key}", chapter: chapter,
        dupe: !!(chapter && dupes.include?(chapter)) }
    end

    player_items = CommonDocs.chapters.map { |c| entry.call(c.key, c.chapter_title, c.chapter) } + [
      entry.call('spells',   'Spells'),
      entry.call('classes',  'Classes'),
      entry.call('glossary', 'Glossary')
    ]

    # DM-only. Every concept folder under docs/common/ gets a page whether
    # or not it is finished — a half-written concept shows up as a gap
    # rather than silently not existing. Same ordering and labels as the
    # player list: a concept in the manual is named by its chapter title.
    common_items = dm ? CommonDocs.in_nav_order.map do |c|
      entry.call("#{COMMON_PREFIX}#{c.key}", c.chapter_title, c.chapter)
    end + [entry.call(COVERAGE_KEY, 'Coverage')] : []

    design_items = dm ? DesignDocs.keys.map { |key| entry.call(key, DesignDocs.title_for(key)) } : []

    [
      { title: nil,                   items: player_items },
      { title: 'Common Rules (DM)',   items: common_items },
      { title: 'Website Design (DM)', items: design_items }
    ].reject { |g| g[:items].empty? }
  end
end
