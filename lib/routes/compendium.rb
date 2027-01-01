require_relative '../compendium'

# The Compendium (docs/project/compendium.md).
#
# Player-facing: the Glossary, the Spell and Class lists, and every chapter
# of the player's manual — a chapter being a concept under docs/common/
# whose design doc carries an @chapter directive (see CommonDocs).
#
# DM-only, on top of that: the full Common Rules page for every concept
# (player prose and implementer rules together, plus config and tests), a
# coverage overview of the whole docs/common/ tree, and the website-design
# pages under docs/website_design/ (DesignDocs).
get '/compendium' do
  load_compendium_view(params[:view])
  if @view == 'spells'
    # The page draws the spell screen; the tablet's tab keeps the rows.
    @spell_groups  = SpellList.groups
    @spell_talents = compendium_spell_talents
  end
  erb :compendium
end

helpers do
  # Sets @view and what that view shows. Shared with /api/compendium, so
  # the tablet shows what the page shows.
  def load_compendium_view(requested)
    @view = Compendium.resolve(requested, dm?)

    case @view
    when 'glossary'
      @glossary_html = GlossaryDocs.render
    when 'spells'
      @spells_list   = SpellList.rows
      @spell_schools = @spells_list.map { |r| r[:school] }.reject(&:empty?).uniq.sort
      @spell_skills  = @spells_list.flat_map { |r| r[:skills] }.uniq.sort
    when 'classes'
      @classes_list = ClassList.rows
    when Compendium::COVERAGE_KEY
      # Same ordering as the nav: chapters first, then everything else.
      @coverage = CommonDocs.in_nav_order
    else
      if @view.start_with?(Compendium::COMMON_PREFIX)
        render_common_concept(@view.delete_prefix(Compendium::COMMON_PREFIX), :dm)
      elsif CommonDocs.find(@view)
        render_common_concept(@view, :player)
      else
        @explainer_html  = DesignDocs.render(@view)
        @explainer_title = DesignDocs.title_for(@view)
      end
    end
  end

  # Every Class's talents that change a spell series, by series, each named
  # with its Class: the page has no Class to pick them by.
  def compendium_spell_talents
    PlayerCreation.spell_talents.each_with_object(Hash.new { |h, k| h[k] = [] }) do |(cls, by), out|
      by.each do |series, list|
        list.each { |t| out[series] << { name: "#{t[:name]} (#{SpellDetail.titleize(cls)})", description: t[:description] } }
      end
    end
  end

  # One concept page, for one audience. The player gets the chapter — the
  # @player passages and the config values players are allowed to see. The
  # DM gets the whole merged document (player passages marked as such), the
  # full config table, and the canonical tests.
  def render_common_concept(key, audience)
    @concept = CommonDocs.find(key)
    return unless @concept

    @audience    = audience
    @doc_html    = CommonDocs.render_design(@concept, audience: audience)
    # Config tables are for the DM: the chapter itself names the values a player needs.
    @config_html = audience == :dm ? CommonDocs.render_config(@concept, audience: audience) : ''
    @tests_html  = audience == :dm ? CommonDocs.render_tests(@concept) : ''
  end
end
