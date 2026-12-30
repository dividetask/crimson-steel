#!/usr/bin/env ruby
# frozen_string_literal: true
#
# split_sheet.rb -- slice one or more sprite/icon sheets into individual PNGs.
#
#   ruby split_sheet.rb *.jpg
#   ruby split_sheet.rb sheets/*.png -o ~/icons --subdirs
#
# Finds the tiles by looking for rows and columns that are pure background,
# so it works on evenly spaced grids and on ragged layouts alike.
# Falls back to a fixed grid with --rows/--cols.
#
# Requires: ImageMagick (convert/identify) on PATH.

require 'optparse'
require 'open3'
require 'fileutils'

opts = {
  outdir:      'tiles',  # one fixed directory for everything
  subdirs:     false,    # ...or a subdirectory per source sheet
  prefix:      nil,      # default: the source filename stem
  fuzz:        15,       # % tolerance when matching the background colour
  bg:          nil,      # background colour; default = top-left pixel
  transparent: true,     # knock the background out to alpha
  trim:        true,     # shrink each crop to its content
  pad:         6,        # px of breathing room kept around each tile
  min_run:     4,        # ignore content runs thinner than this (jpeg speckle)
  min_gap:     4,        # background gap narrower than this doesn't split tiles
  rows:        nil,
  cols:        nil,
  dry_run:     false,
  verbose:     false,
  force:       false
}

OptionParser.new do |o|
  o.banner = "Usage: split_sheet.rb SHEET [SHEET...] [options]"
  o.on('-o', '--out DIR',    'output directory for every sheet (default: tiles)') { |v| opts[:outdir] = v }
  o.on('-s', '--subdirs',    'give each sheet its own subdirectory under --out') { opts[:subdirs] = true }
  o.on('-p', '--prefix STR', 'filename prefix (default: the source filename)')    { |v| opts[:prefix] = v }
  o.on('-f', '--fuzz N',     Integer, 'background match tolerance %, default 15') { |v| opts[:fuzz] = v }
  o.on('-b', '--bg COLOR',   'background colour (default: top-left pixel)')       { |v| opts[:bg] = v }
  o.on('--rows N', Integer,  'force a fixed grid: number of rows')                { |v| opts[:rows] = v }
  o.on('--cols N', Integer,  'force a fixed grid: number of columns')             { |v| opts[:cols] = v }
  o.on('--pad N',  Integer,  'padding kept around each tile, default 6')          { |v| opts[:pad] = v }
  o.on('--min-run N', Integer, 'drop content runs thinner than N px, default 4')  { |v| opts[:min_run] = v }
  o.on('--min-gap N', Integer, 'gaps thinner than N px do not split, default 4')  { |v| opts[:min_gap] = v }
  o.on('--[no-]transparent', 'knock out the background (default: on)')            { |v| opts[:transparent] = v }
  o.on('--[no-]trim',        'trim each tile to its content (default: on)')       { |v| opts[:trim] = v }
  o.on('--force',            'overwrite existing tiles instead of skipping')      { opts[:force] = true }
  o.on('-n', '--dry-run',    'report the tiles found, write nothing')             { opts[:dry_run] = true }
  o.on('-v', '--verbose',    'list every tile written')                           { opts[:verbose] = true }
  o.on('-h', '--help')                                                            { puts o; exit }
end.parse!

IM = system('which magick >/dev/null 2>&1') ? 'magick' : 'convert'
EXTS = %w[.jpg .jpeg .png .gif .bmp .tif .tiff .webp .avif].freeze

# --- work out which files to process ----------------------------------------
# The shell normally expands the glob for us, but expand any that survived
# quoting too. Then drop anything that obviously isn't a sheet, so that a bare
# `split_sheet.rb *` doesn't try to slice the script or an old output folder.

args = ARGV.flat_map { |a| a =~ /[*?\[]/ ? Dir.glob(a).sort : [a] }
abort "error: no input images given (try --help)\nExample ruby split_sheet.rb --min-gap 10 -o icons images.jpg" if args.empty?

sheets = args.reject do |f|
  if File.directory?(f)        then warn "skip #{f}: directory"            ; true
  elsif !File.file?(f)         then warn "skip #{f}: not found"            ; true
  elsif !EXTS.include?(File.extname(f).downcase)
                               then warn "skip #{f}: not an image"         ; true
  else false
  end
end
abort "error: nothing to do" if sheets.empty?

def capture(*cmd)
  out, err, st = Open3.capture3(*cmd)
  raise "#{cmd.first}: #{err.lines.first&.strip}" unless st.success?
  out
end

def runs(occ, min_run, min_gap)
  bands, start = [], nil
  occ.each_with_index do |v, i|
    if v && start.nil? then start = i
    elsif !v && start then bands << [start, i - 1]; start = nil
    end
  end
  bands << [start, occ.size - 1] if start
  merged = []
  bands.each do |b|
    if merged.any? && b[0] - merged[-1][1] - 1 < min_gap then merged[-1][1] = b[1]
    else merged << b
    end
  end
  merged.reject { |a, b| b - a + 1 < min_run }
end

# Locate the tiles in one sheet. Returns [w, h, bg, boxes].
def analyse(src, opts)
  w, h = capture('identify', '-format', '%w %h', "#{src}[0]").split.map(&:to_i)
  bg   = opts[:bg] || capture(IM, "#{src}[0]", '-format', '%[pixel:p{0,0}]', 'info:').strip

  if opts[:rows] && opts[:cols]
    ch, cw = h.to_f / opts[:rows], w.to_f / opts[:cols]
    boxes = opts[:rows].times.flat_map do |r|
      opts[:cols].times.map { |c| [r + 1, c + 1, (c * cw).round, (r * ch).round, cw.round, ch.round] }
    end
    return [w, h, bg, boxes]
  end

  # Content mask: everything that isn't background becomes non-zero.
  # Downscaled if the sheet is big; the factor is multiplied back out below.
  scale = w > 1600 ? (1600.0 / w) : 1.0
  args  = [IM, "#{src}[0]", '-fuzz', "#{opts[:fuzz]}%", '-fill', 'black', '-opaque', bg,
           '-fill', 'white', '+opaque', 'black', '-colorspace', 'gray']
  args += ['-resize', "#{(scale * 100).round(4)}%"] if scale < 1.0
  pgm = capture(*args, 'pgm:-')

  # minimal P5 parser: magic, width, height, maxval, then raw bytes
  fields, idx = [], 0
  until fields.size == 4
    idx += 1 while pgm[idx] =~ /\s/
    if pgm[idx] == '#'
      idx += 1 until pgm[idx] == "\n"
      next
    end
    start = idx
    idx += 1 until pgm[idx] =~ /\s/
    fields << pgm[start...idx]
  end
  mw, mh = fields[1].to_i, fields[2].to_i
  pix = pgm.byteslice(idx + 1, mw * mh).unpack('C*')
  sx, sy = w.to_f / mw, h.to_f / mh
  min_run = (opts[:min_run] * scale).ceil
  min_gap = (opts[:min_gap] * scale).ceil

  row_occ = (0...mh).map { |y| (0...mw).any? { |x| pix[y * mw + x] > 32 } }
  boxes = []
  runs(row_occ, min_run, min_gap).each_with_index do |(y0, y1), r|
    col_occ = (0...mw).map { |x| (y0..y1).any? { |y| pix[y * mw + x] > 32 } }
    runs(col_occ, min_run, min_gap).each_with_index do |(x0, x1), c|
      boxes << [r + 1, c + 1, (x0 * sx).floor, (y0 * sy).floor,
                ((x1 - x0 + 1) * sx).ceil, ((y1 - y0 + 1) * sy).ceil]
    end
  end
  [w, h, bg, boxes]
end

# --- process each sheet ------------------------------------------------------

total, failed, skipped = 0, [], 0
multi = sheets.size > 1

sheets.each do |src|
  stem = File.basename(src, File.extname(src))
  begin
    w, h, bg, boxes = analyse(src, opts)
    raise 'found no tiles -- try --fuzz, --bg, or --rows/--cols' if boxes.empty?

    rows = boxes.map(&:first).uniq.size
    puts "#{src}  #{w}x#{h}  bg #{bg}  ->  #{boxes.size} tiles in #{rows} rows"

    if opts[:dry_run]
      boxes.each { |r, c, x, y, bw, bh| puts format('    r%d c%d  %dx%d+%d+%d', r, c, bw, bh, x, y) }
      total += boxes.size
      next
    end

    # Everything lands in one fixed directory unless --subdirs is asked for.
    # Names are prefixed with the source stem so sheets can't collide there.
    dest = opts[:subdirs] ? File.join(opts[:outdir], stem) : opts[:outdir]
    FileUtils.mkdir_p(dest)
    base  = opts[:prefix] || (opts[:subdirs] ? 'tile' : stem)
    pad   = opts[:pad]
    width = boxes.size.to_s.length

    boxes.each_with_index do |(r, c, x, y, bw, bh), i|
      name = format('%s_%0*d_r%dc%d.png', base, width, i + 1, r, c)
      path = File.join(dest, name)
      if File.exist?(path) && !opts[:force]
        skipped += 1
        next
      end

      cx = [x - pad, 0].max
      cy = [y - pad, 0].max
      cw = [bw + pad * 2, w - cx].min
      ch = [bh + pad * 2, h - cy].min

      cmd = [IM, "#{src}[0]", '-crop', "#{cw}x#{ch}+#{cx}+#{cy}", '+repage']
      # Flood from the corners, so white inside the art (a sun's core, a flame) stays opaque.
      if opts[:transparent]
        cmd += ['-alpha', 'set', '-fuzz', "#{opts[:fuzz]}%", '-fill', 'none']
        [[0, 0], [cw - 1, 0], [0, ch - 1], [cw - 1, ch - 1]].each { |px, py| cmd += ['-draw', "color #{px},#{py} floodfill"] }
      end
      if opts[:trim]
        cmd += ['-background', 'none', '-trim', '+repage']
        cmd += ['-bordercolor', 'none', '-border', "#{pad}x#{pad}"] if pad > 0
      end
      capture(*cmd, '-define', 'png:color-type=6', path)
      puts "    #{name}" if opts[:verbose]
      total += 1
    end
  rescue StandardError => e
    warn "error: #{src}: #{e.message}"
    failed << src
  end
end

# --- summary -----------------------------------------------------------------

verb = opts[:dry_run] ? 'found' : 'wrote'
where = opts[:dry_run] ? '' : " in #{opts[:outdir]}/"
summary = "#{verb} #{total} tiles#{where} from #{sheets.size - failed.size} sheet(s)"
summary += ", skipped #{skipped} existing (--force to overwrite)" if skipped.positive?
summary += ", #{failed.size} failed" if failed.any?
puts(multi || failed.any? ? summary : summary) if multi || opts[:verbose] || failed.any? || skipped.positive?
exit(failed.any? ? 1 : 0)
