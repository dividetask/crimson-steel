require 'spec_helper'
require 'rack/test'
require 'cgi'
require_relative '../../app'

# The app's Compendium tab (docs/project/compendium.md → The tablet's
# Compendium tab) says exactly what the web page says: same views, same
# access rule, same words.
RSpec.describe 'Compendium API', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  def as_dm     = allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(true)
  def as_player = allow_any_instance_of(Sinatra::Application).to receive(:dm_host?).and_return(false)

  def fetch(path)
    header 'Host', 'localhost'
    get path, {}, 'REMOTE_ADDR' => '127.0.0.1'
    last_response
  end

  def api(path) = JSON.parse(fetch(path).body)

  def web_words(view)
    html = fetch("/compendium?view=#{CGI.escape(view)}").body[%r{<section class="compendium-content">(.*)</section>\s*</div>}m, 1]
    html = html.gsub(%r{<div class="mermaid">(.*?)</div>}m) { CGI.escapeHTML(Regexp.last_match(1)) }
    CGI.unescapeHTML(html.gsub(/<[^>]+>/, ' ').gsub('&middot;', '·').gsub('&rarr;', '→')).split
  end

  def block_words(x)
    case x
    when Array then x.flat_map { |e| block_words(e) }
    when Hash
      return x['x'].split if x.key?('x')
      return x['text'].split if x['t'] == 'code'
      x.reject { |k, _| %w[t style lang level head].include?(k) }.values.flat_map { |v| block_words(v) }
    else []
    end
  end

  it 'gives every text view the same words as the web page, for the DM' do
    as_dm
    (Compendium.views(true) - %w[spells classes]).each do |view|
      page = api("/api/compendium?view=#{CGI.escape(view)}")['page']
      expect(page['kind']).to eq('doc')
      expect(block_words(page['blocks'])).to eq(web_words(view)), "view #{view}"
    end
  end

  it 'gives a player the player views only, and chapter 1 for a DM-only key' do
    as_player
    j = api('/api/compendium?view=common:dice_resolution')
    expect(j['view']).to eq(CommonDocs.chapters.first.key)
    expect(j['dm']).to be(false)
    expect(j['nav'].map { |g| g['title'] }).to eq([nil])
    expect(j['nav'].first['items'].last['key']).to eq('glossary')
    words = block_words(api('/api/compendium?view=dice_resolution')['page']['blocks'])
    # The page's player view is the DM's View As Player.
    as_dm
    allow_any_instance_of(Sinatra::Application).to receive(:dm_view?).and_return(false)
    expect(words).to eq(web_words('dice_resolution'))
  end

  it 'gives the DM the same nav groups as the page' do
    as_dm
    titles = api('/api/compendium')['nav'].map { |g| g['title'] }
    expect(titles).to eq([nil, 'Common Rules (DM)', 'Website Design (DM)'])
  end

  it 'sends Mermaid diagrams as their text' do
    as_player
    blocks = api('/api/compendium?view=dice_resolution')['page']['blocks']
    code = []
    walk = ->(x) { x.is_a?(Array) ? x.each(&walk) : (x.is_a?(Hash) && (x['t'] == 'code' ? code << x : x.each_value(&walk))) }
    walk.call(blocks)
    expect(code.map { |c| c['lang'] }).to include('mermaid')
    expect(code.find { |c| c['lang'] == 'mermaid' }['text']).to start_with('flowchart')
  end

  it 'lists the spells, schools and skills the Spell page filters by' do
    page = api('/api/compendium?view=spells')['page']
    expect(page['spells'].map { |s| s['name'] }).to eq(SpellList.rows.map { |r| r[:name] })
    expect(page['schools'].first.keys).to eq(%w[key label])
    expect(page['tiers']).to eq((0..5).to_a)
  end

  it "answers a spell's, a school's and a class's popup" do
    name = SpellList.rows.first[:name]
    expect(api("/api/compendium/spell?name=#{CGI.escape(name)}")['spell']['name']).to eq(name)
    expect(api('/api/compendium/spell?name=Nope')['spell']).to be_nil
    expect(api('/api/compendium/school?name=resonance')['title']).to eq('Resonance School')
    wizard = api('/api/compendium/class?name=wizard')['class']
    expect(wizard['table_rows'].first.first).to eq('1st')
    expect(wizard['table_rows'].map(&:size).uniq).to eq([wizard['table_head'].first.sum { |h| h['span'] || 1 }])
    expect(api('/api/compendium/class?name=nope')['class']).to be_nil
  end
end

RSpec.describe GlossaryDocs do
  it 'keeps a * inside a code span as code, not emphasis' do
    expect(described_class.render_inline('`a * b` and *c*')).to eq('<code>a * b</code> and <em>c</em>')
  end
end
