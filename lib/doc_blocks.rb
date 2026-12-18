require 'kramdown'
require 'cgi'
require 'digest'

# The Compendium page's HTML, as blocks the Android app draws natively
# (docs/project/compendium.md → The tablet's Compendium tab).
#
# The input is the very HTML the website shows, so the tablet cannot say
# anything the page does not. Kramdown's HTML parser turns it into a tree;
# this walks the tree into a small JSON vocabulary:
#
#   { t: 'h', level:, s: spans }            heading
#   { t: 'p', s: spans, style: class? }     paragraph (class kept: lead, doc-gap…)
#   { t: 'ul' | 'ol', items: [[block]] }    list; each item is a list of blocks
#   { t: 'table', rows: [{ head:, cells: [spans] }], style: class? }
#   { t: 'code', text:, lang: }             preformatted; Mermaid diagrams are lang 'mermaid'
#   { t: 'dl', items: [{ term: spans, def: spans }] }
#   { t: 'box', style: class, blocks: }     a classed <div> (doc-player, doc-tests…)
#   { t: 'quote', blocks: }  { t: 'hr' }
#
# A span is { x: text } plus b (bold), i (italic), c (code), h (href) and
# k (a class such as doc-missing-key) when they apply.
module DocBlocks
  module_function

  CACHE = {}
  CACHE_LOCK = Mutex.new
  CACHE_MAX = 200

  # Parsing a long page (the Glossary) takes most of a second, so the blocks
  # of a page are kept for as long as its HTML stays the same.
  def from_html(html)
    return [] if html.nil? || html.strip.empty?
    key = Digest::SHA1.hexdigest(html)
    hit = CACHE_LOCK.synchronize { CACHE[key] }
    return hit if hit
    out = blocks(Kramdown::Document.new(protect_mermaid(html), input: 'html').root.children)
    CACHE_LOCK.synchronize do
      CACHE.clear if CACHE.size >= CACHE_MAX
      CACHE[key] = out
    end
  end

  # The HTML parser would read a diagram's arrows as markup: turn each
  # Mermaid div back into an escaped code block first.
  def protect_mermaid(html)
    html.gsub(%r{<div class="mermaid">(.*?)</div>}m) do
      %(<pre><code class="language-mermaid">#{CGI.escapeHTML(Regexp.last_match(1))}</code></pre>)
    end
  end

  def blocks(elements)
    out = []
    inline = []
    flush = lambda do
      spans = merge(inline)
      out << { t: 'p', s: spans } unless spans.all? { |s| s[:x].strip.empty? }
      inline = []
    end
    elements.each do |e|
      b = block(e)
      if b == :inline
        inline.concat(spans(e))
      else
        flush.call
        (b.is_a?(Array) ? b : [b]).each { |x| out << x if x }
      end
    end
    flush.call
    out
  end

  BLOCK_TAGS = %w[div section article header footer aside main nav pre table ul ol dl blockquote hr
                  p h1 h2 h3 h4 h5 h6 details summary figure].freeze

  def block(e)
    case e.type
    when :blank, :xml_comment then nil
    when :header then { t: 'h', level: e.options[:level], s: spans_of(e) }
    when :p then para(e)
    when :ul, :ol then list(e)
    when :codeblock then code(e.value.to_s, e.attr['class'])
    when :table then table(e)
    when :dl then dl(e)
    when :blockquote then { t: 'quote', blocks: blocks(e.children) }
    when :hr then { t: 'hr' }
    when :html_element then html_block(e)
    else :inline
    end
  end

  def html_block(e)
    tag = e.value.to_s
    return :inline unless BLOCK_TAGS.include?(tag)

    case tag
    when 'div', 'details', 'figure'
      cls = e.attr['class'].to_s
      inner = blocks(e.children)
      cls.empty? ? inner : { t: 'box', style: cls, blocks: inner }
    when 'section', 'article', 'header', 'footer', 'aside', 'main', 'nav' then blocks(e.children)
    when 'pre' then code(text_of(e), e.children.first&.attr&.fetch('class', nil))
    when 'table' then table(e)
    when 'ul', 'ol' then list(e, tag)
    when 'dl' then dl(e)
    when 'blockquote' then { t: 'quote', blocks: blocks(e.children) }
    when 'hr' then { t: 'hr' }
    when 'p', 'summary' then para(e)
    else { t: 'h', level: tag[1].to_i, s: spans_of(e) }
    end
  end

  def para(e)
    s = spans_of(e)
    return nil if s.all? { |x| x[:x].strip.empty? }
    b = { t: 'p', s: s }
    b[:style] = e.attr['class'] if e.attr['class']
    b
  end

  def code(text, cls)
    lang = cls.to_s[/language-(\S+)/, 1]
    b = { t: 'code', text: text.sub(/\n\z/, '') }
    b[:lang] = lang if lang
    b
  end

  def list(e, tag = e.type.to_s)
    items = e.children.select { |c| c.type == :li || (c.type == :html_element && c.value == 'li') }
    { t: tag, items: items.map { |li| blocks(li.children) } }
  end

  def table(e)
    rows = []
    walk = lambda do |el, head|
      el.children.each do |c|
        name = c.type == :html_element ? c.value.to_s : c.type.to_s
        case name
        when 'thead' then walk.call(c, true)
        when 'tbody', 'tfoot' then walk.call(c, false)
        when 'tr'
          cells = c.children.select { |x| %w[td th].include?(x.type == :html_element ? x.value.to_s : x.type.to_s) }
          rows << { head: head, cells: cells.map { |td| spans_of(td) } }
        end
      end
    end
    walk.call(e, false)
    b = { t: 'table', rows: rows }
    b[:style] = e.attr['class'] if e.attr['class']
    b
  end

  def dl(e)
    items = []
    e.children.each do |c|
      name = c.type == :html_element ? c.value.to_s : c.type.to_s
      if name == 'dt'
        items << { term: spans_of(c), def: [] }
      elsif name == 'dd' && items.any?
        items.last[:def] = spans_of(c)
      end
    end
    { t: 'dl', items: items }
  end

  # ---- inline ----------------------------------------------------------

  def spans_of(e) = merge(e.children.flat_map { |c| spans(c) })

  def spans(e, style = {})
    kids = ->(extra) { e.children.flat_map { |c| spans(c, style.merge(extra)) } }
    case e.type
    when :text, :raw then [style.merge(x: e.value.to_s.gsub(/\s+/, ' '))]
    when :codespan then [style.merge(x: e.value.to_s, c: true)]
    when :strong then kids.call(b: true)
    when :em then kids.call(i: true)
    when :a then kids.call(h: e.attr['href'].to_s)
    when :br then [style.merge(x: "\n")]
    when :smart_quote then [style.merge(x: SMART_QUOTES.fetch(e.value, '"'))]
    when :typographic_sym then [style.merge(x: TYPOGRAPHIC.fetch(e.value, ''))]
    when :entity then [style.merge(x: e.value.char.to_s)]
    when :img then [style.merge(x: e.attr['alt'].to_s)]
    when :html_element then html_spans(e, style, kids)
    when :p, :li, :blank then e.children.flat_map { |c| spans(c, style) }
    else e.children.flat_map { |c| spans(c, style) }
    end
  end

  def html_spans(e, style, kids)
    case e.value.to_s
    when 'strong', 'b' then kids.call(b: true)
    when 'em', 'i' then kids.call(i: true)
    when 'code' then kids.call(c: true)
    when 'a' then kids.call(h: e.attr['href'].to_s)
    when 'br' then [style.merge(x: "\n")]
    # A nested config value in a table cell keeps its YAML lines.
    when 'pre' then [style.merge(x: "\n#{text_of(e).strip}\n", c: true)]
    when 'span' then e.attr['class'] ? kids.call(k: e.attr['class']) : kids.call({})
    else kids.call({})
    end
  end

  # Neighbouring spans with the same style become one; leading and
  # trailing blanks go.
  def merge(spans)
    out = []
    spans.each do |s|
      next if s[:x].empty?
      if out.any? && out.last.reject { |k, _| k == :x } == s.reject { |k, _| k == :x }
        out.last[:x] += s[:x]
      else
        out << s.dup
      end
    end
    out.first[:x] = out.first[:x].lstrip if out.any?
    out.last[:x] = out.last[:x].rstrip if out.any?
    out.reject { |s| s[:x].empty? }
  end

  def text_of(e)
    return e.value.to_s if %i[text codeblock codespan raw].include?(e.type)
    return e.value.char.to_s if e.type == :entity
    e.children.map { |c| text_of(c) }.join
  end

  SMART_QUOTES = { lsquo: "‘", rsquo: "’", ldquo: "“", rdquo: "”" }.freeze
  TYPOGRAPHIC = { hellip: "…", mdash: "—", ndash: "–", laquo: "«", raquo: "»",
                  laquo_space: "« ", raquo_space: " »" }.freeze
end
