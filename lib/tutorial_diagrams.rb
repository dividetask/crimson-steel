require 'digest'
require 'common_docs'

# The diagrams on the New Character tutorial's pages
# (docs/project/player_creation.md → The tutorial → Pictures), drawn as SVG
# from the rule values so they cannot fall behind them. The app draws them with
# AndroidSVG: shapes and text with plain attributes only (no CSS, no filters,
# no dominant-baseline).
module TutorialDiagrams
  module_function

  WIDTH = 760
  TEXT = '#E5E7EB'.freeze
  DIM = '#9CA3AF'.freeze
  GOLD = '#D4A84A'.freeze
  SURFACE = '#22252B'.freeze
  EDGE = '#2E323A'.freeze
  GREEN = '#22C55E'.freeze
  RED = '#EF4444'.freeze
  BLUE = '#3B82F6'.freeze
  GREY = '#6B7280'.freeze
  # Tier Colors (docs/common/ui/ui_conventions.md), as the app draws them.
  TIERS = %w[#EF5350 #FF9800 #FFEB3B #66BB6A #42A5F5 #AB47BC].freeze

  NAMES = %w[tier toxicity dice prowess pool initiative guidance].freeze

  # { src:, w:, h: } for the app, or nil for a name that is not a diagram. The
  # path carries the picture's digest: the tablets keep a picture by its path.
  def figure(name)
    svg = render(name) or return nil
    { src: "/api/tutorial/diagram/#{name}-#{Digest::SHA1.hexdigest(svg)[0, 8]}.svg", w: WIDTH, h: svg[/viewBox="0 0 \d+ (\d+)"/, 1].to_i }
  end

  def render(name)
    NAMES.include?(name.to_s) ? send(name.to_s) : nil
  end

  def values
    concept = CommonDocs.find('creatures')
    CommonDocs.substitution_values(concept)
  end

  def value(path)
    v = CommonDocs.lookup(path, values, CommonDocs.find('creatures'))
    v.equal?(CommonDocs::MISSING) ? nil : v
  end

  # ---- Drawing --------------------------------------------------------------

  def svg(height, body)
    %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{WIDTH} #{height}" width="#{WIDTH}" height="#{height}">) +
      %(<rect x="0" y="0" width="#{WIDTH}" height="#{height}" rx="12" fill="#{SURFACE}" stroke="#{EDGE}" stroke-width="2"/>) +
      body.join + '</svg>'
  end

  def text(x, y, string, size: 18, fill: TEXT, anchor: 'middle', bold: false)
    escaped = string.to_s.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
    %(<text x="#{x}" y="#{y}" font-family="sans-serif" font-size="#{size}" fill="#{fill}" text-anchor="#{anchor}"#{' font-weight="bold"' if bold}>#{escaped}</text>)
  end

  def rect(x, y, w, h, fill, rx: 8, stroke: nil, opacity: nil)
    %(<rect x="#{x}" y="#{y}" width="#{w}" height="#{h}" rx="#{rx}" fill="#{fill}"#{%( stroke="#{stroke}" stroke-width="3") if stroke}#{%( fill-opacity="#{opacity}") if opacity}/>)
  end

  def line(x1, y1, x2, y2, stroke = DIM, width: 2)
    %(<line x1="#{x1}" y1="#{y1}" x2="#{x2}" y2="#{y2}" stroke="#{stroke}" stroke-width="#{width}"/>)
  end

  # A die, with what it shows.
  def die(x, y, size, number, fill, ink: '#111827', ring: nil)
    rect(x, y, size, size, fill, rx: (size * 0.18).round, stroke: ring) +
      text(x + size / 2, y + (size * 0.68).round, number, size: (size * 0.5).round, fill: ink, bold: true)
  end

  # A bracket under x1..x2 with a label below it.
  def bracket(x1, x2, y, label, fill = DIM)
    line(x1, y, x2, y, fill) + line(x1, y - 8, x1, y, fill) + line(x2, y - 8, x2, y, fill) +
      text((x1 + x2) / 2, y + 24, label, size: 17, fill: fill)
  end

  # ---- The diagrams ---------------------------------------------------------

  def tier
    levels = Array(value('creatures_advancement.yaml > Tier Breakpoints > player_character'))
    step = (WIDTH - 40) / TIERS.size
    body = TIERS.each_with_index.flat_map do |color, t|
      cx = 20 + step * t + step / 2
      who = if t.zero? then 'Most people'
            elsif levels[t].to_i <= 1 then 'You, at level 1'
            else "Level #{levels[t]}"
            end
      [%(<circle cx="#{cx}" cy="70" r="#{26 + t * 3}" fill="#{color}" fill-opacity="0.22"/>),
       %(<circle cx="#{cx}" cy="70" r="20" fill="#{color}"/>),
       text(cx, 77, t, size: 20, fill: '#111827', bold: true),
       text(cx, 138, "Tier #{t}", size: 18, fill: color, bold: true),
       text(cx, 162, who, size: 15, fill: DIM)]
    end
    svg(184, body)
  end

  def toxicity
    death = values['Death Multiplier'].to_i
    days = value('Natural Recovery > Magic Toxicity Per Recovery Tick Divisor')
    left = 40
    full = WIDTH - 80
    limit = left + full / death
    body = [
      rect(left, 56, limit - left, 34, GREEN, rx: 0), rect(limit, 56, left + full - limit, 34, RED, rx: 0),
      text((left + limit) / 2, 79, 'Safe', size: 18, fill: '#052E16', bold: true),
      text((limit + left + full) / 2, 79, 'Healing harms', size: 18, fill: '#450A0A', bold: true),
      line(limit, 44, limit, 102, TEXT, width: 3), text(limit, 34, 'Your limit', size: 17, fill: TEXT, bold: true),
      line(left + full, 44, left + full, 102, TEXT, width: 3), text(left + full, 34, 'Death', size: 17, fill: RED, bold: true, anchor: 'end'),
      text(left, 34, '0', size: 17, fill: DIM, anchor: 'start'),
      line(left + 14, 132, left + full, 132, GOLD),
      %(<polygon points="#{left},132 #{left + 16},124 #{left + 16},140" fill="#{GOLD}"/>),
      text(left + full / 2, 160, "Fades in about #{days} days", size: 17, fill: GOLD)
    ]
    svg(178, body)
  end

  SAMPLE_ROLL = [10, 9, 8, 8, 6, 4, 3, 1].freeze

  def dice
    v = values
    tn = v['Base Target Number'].to_i
    ace = v['Die Size'].to_i
    worth = lambda do |n|
      if n == ace then v['Critical Modifier'].to_i
      elsif n == 1 then v['Failure Modifier'].to_i
      else n >= tn ? 1 : 0
      end
    end
    size = 62
    gap = 16
    left = 40
    body = [text(left, 36, "Target number #{tn}", size: 18, fill: GOLD, anchor: 'start', bold: true)]
    SAMPLE_ROLL.each_with_index do |n, i|
      x = left + i * (size + gap)
      w = worth.(n)
      color = n == ace ? BLUE : (n == 1 ? RED : (w.positive? ? GREEN : GREY))
      label = w.zero? ? '0' : format('%+d', w).sub('-', '−')
      tag = n == ace ? 'ace' : (n == 1 ? 'flop' : nil)
      body << die(x, 52, size, n, color) << text(x + size / 2, 140, label, size: 20, fill: color, bold: true)
      body << text(x + size / 2, 162, tag, size: 15, fill: DIM) if tag
    end
    net = SAMPLE_ROLL.sum { |n| worth.(n) }
    x = left + SAMPLE_ROLL.size * (size + gap) + 6
    body << text(x, 92, "= #{net}", size: 30, fill: TEXT, anchor: 'start', bold: true) << text(x, 116, 'net', size: 15, fill: DIM, anchor: 'start')
    svg(180, body)
  end

  def prowess
    v = values
    range = v['Dice Count Range'].to_i
    min = v['Minimum Dice Count'].to_i
    return nil unless range.positive?
    count = range * 2 + 1
    cell = (WIDTH - 150) / count
    left = 130
    body = [text(20, 46, 'Prowess', size: 16, fill: DIM, anchor: 'start'), text(20, 92, 'Bonus', size: 16, fill: DIM, anchor: 'start'),
            text(20, 136, 'Dice', size: 16, fill: DIM, anchor: 'start')]
    count.times do |p|
      bonus = p / range
      x = left + p * cell
      body << rect(x + 3, 22, cell - 6, 130, bonus.odd? ? EDGE : '#1A1D22', rx: 6)
      body << text(x + cell / 2, 46, p, size: 18, fill: TEXT, bold: true)
      body << text(x + cell / 2, 92, "+#{bonus}", size: 18, fill: bonus.positive? ? GOLD : DIM, bold: true)
      body << text(x + cell / 2, 136, min + p - bonus * range, size: 20, fill: GREEN, bold: true)
    end
    svg(172, body)
  end

  def pool
    move = values['Move Cost'].to_i
    attack = 5
    kept = 3
    size = 40
    gap = 10
    left = 40
    groups = [[attack, RED, "Attack: #{attack} dice"], [move, GOLD, "Move: #{move} dice"], [kept, GREEN, "Kept to defend: #{kept}"]]
    x = left
    body = [text(left, 36, "A combat pool of #{attack + move + kept} dice, one turn", size: 18, fill: TEXT, anchor: 'start', bold: true)]
    groups.each do |n, color, label|
      start = x
      n.times do
        body << rect(x, 54, size, size, color, rx: 7)
        x += size + gap
      end
      body << bracket(start, x - gap, 112, label, color)
      x += 22
    end
    svg(156, body)
  end

  def initiative
    yours = [9, 7, 6, 4, 2]
    theirs = [9, 5, 5, 3]
    size = 50
    gap = 14
    left = 150
    decided = yours.zip(theirs).index { |a, b| a != b } || 0
    body = [text(30, 70, 'You', size: 18, fill: TEXT, anchor: 'start', bold: true), text(30, 140, 'Orc', size: 18, fill: TEXT, anchor: 'start', bold: true)]
    [[yours, 38], [theirs, 108]].each do |row, y|
      row.each_with_index do |n, i|
        dim = i > decided
        body << die(left + i * (size + gap), y, size, n, dim ? GREY : '#F3F4F6', ring: (GOLD if i == decided))
      end
    end
    x = left + decided * (size + gap) + size / 2
    body << text(x, 26, "#{yours[decided]} beats #{theirs[decided]}", size: 16, fill: GOLD, bold: true)
    body << text(left + yours.size * (size + gap) + 20, 104, 'You act first', size: 22, fill: GREEN, anchor: 'start', bold: true)
    svg(178, body)
  end

  def guidance
    unit = 46
    base = 150
    bars = [['+1 sword', 1, GREY], ['a +2 spell on it', 2, GOLD]]
    body = bars.each_with_index.flat_map do |(label, n, color), i|
      x = 60 + i * 190
      [rect(x, base - n * unit, 110, n * unit, color, rx: 6), text(x + 55, base - n * unit - 10, "+#{n}", size: 20, fill: color, bold: true),
       text(x + 55, base + 24, label, size: 16, fill: DIM)]
    end
    body << line(40, base, 420, base, DIM)
    body << text(470, 92, 'Counts as +2', size: 26, fill: GREEN, anchor: 'start', bold: true)
    body << text(470, 122, 'not +3: only the largest', size: 17, fill: DIM, anchor: 'start')
    body << text(470, 144, 'guidance bonus counts', size: 17, fill: DIM, anchor: 'start')
    svg(192, body)
  end
end
