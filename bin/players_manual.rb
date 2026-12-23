# Builds the Player's Manual page from the "Compendium Rewrite" doc, with
# every {{…}} filled in from the live rule data (CommonDocs.substitute).
#
#   LANG=C.UTF-8 ruby -Eutf-8 bin/players_manual.rb <pages dir> <out.html>
#
# <pages dir> holds the doc's pages in order (view_a.xml, view_b.xml, …), as
# the Claude Docs "view" read returns them.
require 'cgi'
require 'rexml/document'
require_relative '../app'

class PlayersManual
  # The concept whose files a chapter's {{…}} are looked up in.
  CONCEPTS = %w[magical_tier dice_resolution check_resolution creatures creatures creatures
                proficiencies feats equipment encounter conditions abilities timekeeping abilities].freeze
  NAMES = { 'str' => 'Strength', 'dex' => 'Dexterity', 'con' => 'Constitution',
            'int' => 'Intelligence', 'wis' => 'Wisdom', 'cha' => 'Charisma' }.freeze
  SKILL_SETS = 'craft|game|lore|perform|profession'.freeze
  VARIABLE   = /\b(?:#{NAMES.keys.join('|')}|level|tier|bonus_skills)\b/

  attr_reader :missing

  def initialize(pages)
    @blocks  = merge(pages.map { |p| REXML::Document.new(File.read(p, encoding: 'UTF-8'), respect_whitespace: :all).root })
    @missing = []
    @chapter = 0
    @heads   = []
  end

  # A page can stop inside a block that the next one continues: join them by id.
  def merge(roots)
    first, *rest = roots
    rest.each { |root| join(first, root) }
    first.elements.to_a
  end

  def join(into, from)
    from.elements.to_a.each do |el|
      next if el.name == 'gap'
      same = into.elements.to_a.find { |x| x.attributes['id'] && short(x) == short(el) }
      same && !%w[paragraph text].include?(el.name) ? join(same, el) : (into.add(el) unless same)
    end
    into.elements.to_a('gap').each(&:remove)
  end

  def short(el)
    el.attributes['id'].to_s[/\.\d+\z/]
  end

  def body
    start = @blocks.index { |b| b.attributes['heading'] == '2' && plain(b).start_with?('Chapter 1:') }
    @blocks = @blocks.drop(start)
    @blocks.each { |b| collect(b) }
    @chapter = 0
    html = @blocks.map { |b| block(b) }.join("\n")
    "#{html}\n</section>"
  end

  def collect(el)
    level = el.attributes['heading'].to_i
    return if level.zero?
    @chapter += 1 if level == 2
    text = plain(el)
    @heads << { level: level, chapter: @chapter, text: text.sub(/\AChapter \d+: /, ''), id: level == 2 ? "chapter-#{@chapter}" : slug(text) }
  end

  def slug(text)
    base = "ch#{@chapter}-#{text.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-|-\z/, '')}"
    @heads.any? { |h| h[:id] == base } ? "#{base}-#{@heads.size}" : base
  end

  def toc
    @heads.select { |h| h[:level] == 2 }.map do |c|
      subs = @heads.select { |h| h[:level] == 3 && h[:chapter] == c[:chapter] }
      links = subs.map { |h| %(<li><a href="##{h[:id]}">#{esc(h[:text])}</a></li>) }.join
      %(<details id="toc-#{c[:chapter]}"><summary><a href="##{c[:id]}">#{c[:chapter]}. #{esc(c[:text])}</a></summary><ul>#{links}</ul></details>)
    end.join("\n")
  end

  # ---- blocks ----------------------------------------------------------

  def block(el)
    case el.name
    when 'paragraph' then paragraph(el)
    when 'list'
      tag = el.attributes['kind'] == 'ordered' ? 'ol' : 'ul'
      items = el.elements.to_a('listItem').map { |i| "<li>#{i.elements.to_a.map { |x| x.name == 'paragraph' ? inline(x) : block(x) }.join}</li>" }
      "<#{tag}>#{items.join}</#{tag}>"
    when 'table' then table(el)
    else ''
    end
  end

  def paragraph(el)
    return heading(el) if el.attributes['heading']
    text = plain(el).strip
    return '' if text.empty?
    if text.match?(/\A\{\{(?:table|chart):[^}]+\}\}\z/)
      return data_table(text)
    end
    example = text.start_with?('Example.')
    "<p#{' class="example"' if example}>#{inline(el)}</p>"
  end

  def heading(el)
    level = el.attributes['heading'].to_i
    @chapter += 1 if level == 2
    @seen = (@seen || -1) + 1
    head = @heads[@seen]
    return "<h#{level} id=\"#{head[:id]}\">#{esc(head[:text])}</h#{level}>" unless level == 2
    "#{"</section>\n" if @chapter > 1}<section><header id=\"#{head[:id]}\"><p>Chapter #{@chapter}</p><h2>#{esc(head[:text])}</h2></header>"
  end

  def table(el)
    rows = el.elements.to_a('row').map do |row|
      row.elements.to_a('cell').map do |cell|
        tag = cell.attributes['header'] == 'true' ? 'th' : 'td'
        "<#{tag}>#{cell.elements.to_a('paragraph').map { |p| inline(p) }.join('<br>')}</#{tag}>"
      end.join
    end
    scroll("<table><thead><tr>#{rows.first}</tr></thead><tbody>#{rows.drop(1).map { |r| "<tr>#{r}</tr>" }.join}</tbody></table>")
  end

  def data_table(directive)
    html = fill(directive)
    return '<p class="gap">[No data for this table yet.]</p>' if html.include?('doc-missing-key')
    html = html.gsub(/>([^<]+)</) { ">#{esc(readable(CGI.unescapeHTML(Regexp.last_match(1))))}<" }
    # A feat no skill offers yet is not in this version of the manual.
    html = html.gsub(/<tr>(?:(?!<\/tr>).)*<td[^>]*>unassigned<\/td>.*?<\/tr>/m, '')
    # A chart can be several tables, each under a heading of its own.
    html.gsub(/<table\b.*?<\/table>/m) { |t| scroll(t.gsub(/<table[^>]*>/, '<table>')) }
        .gsub(/<h\d[^>]*>(.*?)<\/h\d>/m) { "<h5>#{Regexp.last_match(1)}</h5>" }
  end

  def scroll(table)
    wide = table[/<tr.*?<\/tr>/m].to_s.scan(/<th/).size > 5
    %(<div class="scroll#{' wide' if wide}">#{table}</div>)
  end

  # ---- text ------------------------------------------------------------

  def runs(el)
    out = []
    walk = lambda do |node, marks|
      node.children.each do |c|
        if c.is_a?(REXML::Text)
          out << [c.value, marks] if marks.first == :text
        elsif c.is_a?(REXML::Element)
          case c.name
          when 'text'  then walk.call(c, [:text] + marks)
          when 'break' then out << ["\n", marks]
          else walk.call(c, marks + [c.name])
          end
        end
      end
    end
    walk.call(el, [])
    out
  end

  def plain(el)
    runs(el).map(&:first).join
  end

  def inline(el)
    chars = runs(el).flat_map { |s, marks| s.chars.map { |c| [c, marks - [:text]] } }
    text  = chars.map(&:first).join
    at    = 0
    out   = +''
    text.scan(/\{\{[^}\n]+\}\}/) do
      m = Regexp.last_match
      out << marked(chars[at...m.begin(0)])
      out << wrap(value(m[0]), chars[m.begin(0)][1])
      at = m.end(0)
    end
    linked(out << marked(chars[at..]))
  end

  def marked(chars)
    chars.chunk_while { |a, b| a[1].uniq.sort == b[1].uniq.sort }
         .map { |part| wrap(esc(part.map(&:first).join).gsub("\n", '<br>'), part.first[1]) }.join
  end

  def wrap(html, marks)
    html = "<i>#{html}</i>" if marks.include?('italic')
    html = "<b>#{html}</b>" if marks.include?('bold')
    html = "<dfn>#{html}</dfn>" if marks.include?('textColor')
    html
  end

  def linked(html)
    html = html.gsub(/Chapter (\d+)/) { %(<a href="#chapter-#{Regexp.last_match(1)}">Chapter #{Regexp.last_match(1)}</a>) }
    html.gsub(/\((<dfn>)?([A-Z][A-Za-z ]+?)(<\/dfn>)?\)/) do |whole|
      name = Regexp.last_match(2)
      head = @heads.find { |h| h[:chapter] == @chapter && h[:text] == name }
      head ? %((<a href="##{head[:id]}">#{name}</a>)) : whole
    end
  end

  def value(directive)
    html = fill(directive)
    html.include?('doc-missing-key') ? html : esc(readable(CGI.unescapeHTML(html)))
  end

  def fill(directive)
    concept = CommonDocs.concepts.find { |c| c.key == CONCEPTS[@chapter - 1] }
    @values ||= {}
    html = CommonDocs.substitute(directive, @values[concept.key] ||= CommonDocs.substitution_values(concept), concept: concept)
    @missing << "Chapter #{@chapter}: #{directive}" if html.include?('doc-missing-key')
    html
  end

  # The rule data's own spelling, as a reader would write it.
  def readable(text)
    text = text.delete('`').gsub(/\A(-?\d+)\.0\z/, '')
    return formula(text) if text.match?(VARIABLE) && text.match?(/\A[\w\s*\/+().-]+\z/) && text.match?(%r{[*/+-]|\A\w+\z})
    text.gsub(/\battribute: (\w{3})\b/) { NAMES[Regexp.last_match(1)] || Regexp.last_match(1) }
        .gsub(/\b(#{SKILL_SETS})_([a-z]\w*)/) { "#{Regexp.last_match(1)} (#{Regexp.last_match(2).tr('_', ' ')})" }
        .gsub(/\b(#{SKILL_SETS})_(?!\w)/, '\1 (any)')
        .gsub(/\b[a-z]+(?:_[a-z]+)+\b/) { |w| w.tr('_', ' ') }
        .gsub(/(?<![\w-])-(?=\d)/, '−')
  end

  def formula(text)
    text = text.gsub(/\bfloor\(([^()]*)\)/, '\1').gsub('*', '×').gsub('/', '÷').gsub(/(?<=\s)-(?=\s)/, '−')
    text.gsub(/\b[a-z_]+\b/) { |w| NAMES[w] || w.tr('_', ' ') }
  end

  def esc(text)
    CGI.escapeHTML(text)
  end
end

if $PROGRAM_NAME == __FILE__
  dir, out = ARGV
  manual = PlayersManual.new(Dir[File.join(dir, 'view_*.xml')].sort)
  body   = manual.body
  page   = File.read(File.join(__dir__, 'players_manual.html'), encoding: 'UTF-8')
  File.write(out, page.sub('<!-- contents -->') { manual.toc }.sub('<!-- body -->') { body })
  puts "#{out}: #{File.size(out)} bytes, #{manual.missing.size} missing"
  puts manual.missing
end
