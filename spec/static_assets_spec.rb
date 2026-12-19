require 'spec_helper'
require 'rack/mock'
require 'rack/test'
require 'tmpdir'
require 'zlib'
require 'stringio'
require 'static_assets'

# docs/project/server_performance.md → Static files.
RSpec.describe StaticAssets do
  let(:root) { Dir.mktmpdir('static-assets') }

  def write(rel, content)
    path = File.join(root, rel)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
    path
  end

  before do
    # Look at the disk on every call instead of at most once a second.
    stub_const('StaticAssets::CHECK_INTERVAL', 0)
    write('app.js', "import './js/ui/a.js';\n")
    write('style.css', "body { color: red; }\n")
    write('js/ui/a.js', "export const a = 1;\n")
    write('images/terrain/grass.png', 'GRASS')
    write('images/icons/orc token.png', 'ORC')
    write('uploads/map.png', 'MAP')
    StaticAssets.root = root
  end

  after do
    StaticAssets.root = StaticAssets::ROOT
    FileUtils.remove_entry(root) if File.exist?(root)
  end

  def version_of(url)
    url[%r{\A/assets/([0-9a-z]+)/}, 1]
  end

  describe '.url' do
    it 'prefixes a public path with /assets/<version>' do
      expect(StaticAssets.url('/style.css')).to match(%r{\A/assets/[0-9a-z]+/style\.css\z})
    end

    it 'gives every script, stylesheet and map texture the same (bundle) version' do
      versions = %w[/app.js /style.css /js/ui/a.js /images/terrain/grass.png].map do |p|
        version_of(StaticAssets.url(p))
      end
      expect(versions.uniq).to eq([StaticAssets.bundle_version])
      expect(StaticAssets.bundle_root).to eq("/assets/#{StaticAssets.bundle_version}")
    end

    it 'changes the bundle version when any bundle file changes' do
      before = StaticAssets.bundle_version
      write('js/ui/a.js', "export const a = 2;\n")
      expect(StaticAssets.bundle_version).not_to eq(before)
      expect(version_of(StaticAssets.url('/app.js'))).to eq(StaticAssets.bundle_version)
    end

    it 'changes the bundle version when a bundle file is added' do
      before = StaticAssets.bundle_version
      write('js/ui/b.js', "export const b = 1;\n")
      expect(StaticAssets.bundle_version).not_to eq(before)
    end

    it 'keeps the bundle version when a file is rewritten with the same content' do
      before = StaticAssets.bundle_version
      path = write('js/ui/a.js', "export const a = 1;\n")
      File.utime(Time.now + 5, Time.now + 5, path)
      expect(StaticAssets.bundle_version).to eq(before)
    end

    it 'versions any other file on its own, from its modification time and size' do
      upload = StaticAssets.url('/uploads/map.png')
      expect(version_of(upload)).not_to eq(StaticAssets.bundle_version)

      path = write('uploads/map.png', 'A BIGGER MAP')
      File.utime(Time.now + 5, Time.now + 5, path)
      expect(StaticAssets.url('/uploads/map.png')).not_to eq(upload)
      # ...without disturbing the bundle.
      expect(version_of(StaticAssets.url('/app.js'))).to eq(StaticAssets.bundle_version)
    end

    it 'keeps the path exactly as written (spaces, percent-escapes)' do
      expect(StaticAssets.url('/images/icons/orc token.png'))
        .to match(%r{\A/assets/[0-9a-z]+/images/icons/orc token\.png\z})
      expect(StaticAssets.url('/images/icons/orc%20token.png'))
        .to match(%r{\A/assets/[0-9a-z]+/images/icons/orc%20token\.png\z})
    end

    it 'returns anything that is not an existing public file untouched' do
      [nil, '', 'https://example.com/x.png', '//example.com/x.png', 'data:image/png;base64,AA==',
       'relative.png', '/missing.png', '/style.css?v=1', '/uploads', '/../secret.txt',
       '/assets/abc/style.css'].each do |value|
        expect(StaticAssets.url(value)).to equal(value)
      end
    end

    it 'keeps one bundle version for a page that pinned it, whatever changes meanwhile' do
      pinned = StaticAssets.bundle
      write('js/ui/a.js', "export const a = 3;\n")

      expect(StaticAssets.bundle_version).not_to eq(pinned[:version])
      expect(version_of(StaticAssets.url('/app.js', pinned))).to eq(pinned[:version])
      expect(StaticAssets.bundle_root(pinned)).to eq("/assets/#{pinned[:version]}")
    end

    it 'does not version a file outside the public folder' do
      File.write(File.join(File.dirname(root), 'static-assets-outside.txt'), 'x')
      expect(StaticAssets.url('/../static-assets-outside.txt')).to eq('/../static-assets-outside.txt')
    ensure
      FileUtils.rm_f(File.join(File.dirname(root), 'static-assets-outside.txt'))
    end
  end

  describe StaticAssets::Server do
    let(:fallthrough) { ->(_env) { [200, { 'content-type' => 'text/plain' }, ['from the app']] } }
    let(:server)      { StaticAssets::Server.new(fallthrough) }

    def request(path, method: 'GET', **env)
      Rack::MockRequest.new(server).request(method, path, env)
    end

    it 'serves a current versioned URL with a far-future, immutable cache lifetime' do
      res = request(StaticAssets.url('/js/ui/a.js'))
      expect(res.status).to eq(200)
      expect(res.body).to eq("export const a = 1;\n")
      expect(res['cache-control']).to eq('public, max-age=31536000, immutable')
      expect(res['content-type']).to eq('text/javascript;charset=utf-8')
      expect(res['x-content-type-options']).to eq('nosniff')
    end

    it 'serves non-bundle files (uploads, icons) the same way' do
      res = request(StaticAssets.url('/uploads/map.png'))
      expect(res.status).to eq(200)
      expect(res.body).to eq('MAP')
      expect(res['content-type']).to eq('image/png')
      expect(res['cache-control']).to include('immutable')
    end

    it 'serves a file whose name needs escaping' do
      res = request(StaticAssets.url('/images/icons/orc token.png').gsub(' ', '%20'))
      expect(res.status).to eq(200)
      expect(res.body).to eq('ORC')
      expect(res['cache-control']).to include('immutable')
    end

    it 'answers a conditional request with 304' do
      url = StaticAssets.url('/style.css')
      stamp = request(url)['last-modified']
      res = request(url, 'HTTP_IF_MODIFIED_SINCE' => stamp)
      expect(res.status).to eq(304)
      expect(res['cache-control']).to include('immutable')
    end

    it 'passes a range that cannot be met on as 416, not to be kept' do
      res = request(StaticAssets.url('/style.css'), 'HTTP_RANGE' => 'bytes=9999-')
      expect(res.status).to eq(416)
      expect(res['cache-control']).to eq('no-cache')
    end

    it 'answers a range with 206' do
      res = request(StaticAssets.url('/style.css'), 'HTTP_RANGE' => 'bytes=0-3')
      expect(res.status).to eq(206)
      expect(res.body).to eq('body')
    end

    it 'answers HEAD without a body' do
      res = request(StaticAssets.url('/style.css'), method: 'HEAD')
      expect(res.status).to eq(200)
      expect(res.body).to eq('')
    end

    it 'tells the session middleware not to attach a session cookie' do
      options = {}
      request(StaticAssets.url('/style.css'), 'rack.session.options' => options)
      expect(options[:skip]).to be(true)
    end

    # A browser must never keep a file under a version it does not belong to.
    it 'serves an out-of-date version without the long cache lifetime' do
      res = request('/assets/0ld/style.css')
      expect(res.status).to eq(200)
      expect(res.body).to eq("body { color: red; }\n")
      expect(res['cache-control']).to eq('no-cache')
    end

    it 'does not long-cache a bundle file edited after the page was rendered' do
      old_url = StaticAssets.url('/js/ui/a.js')
      path = write('js/ui/a.js', "export const a = 'edited';\n")
      File.utime(Time.now + 5, Time.now + 5, path)

      res = request(old_url)
      expect(res.body).to eq("export const a = 'edited';\n")
      expect(res['cache-control']).to eq('no-cache')
      expect(request(StaticAssets.url('/js/ui/a.js'))['cache-control']).to include('immutable')
    end

    it 'does not long-cache an upload replaced after the page was rendered' do
      old_url = StaticAssets.url('/uploads/map.png')
      path = write('uploads/map.png', 'REPLACED MAP')
      File.utime(Time.now + 5, Time.now + 5, path)

      expect(request(old_url)['cache-control']).to eq('no-cache')
      expect(request(StaticAssets.url('/uploads/map.png'))['cache-control']).to include('immutable')
    end

    it 'answers 404 for a versioned URL with no file behind it' do
      res = request("#{StaticAssets.bundle_root}/js/missing.js")
      expect(res.status).to eq(404)
      expect(res['cache-control']).to eq('no-cache')
    end

    it 'never serves a file outside the public folder' do
      outside = File.join(File.dirname(root), 'static-assets-outside.txt')
      File.write(outside, 'SECRET')
      ["#{StaticAssets.bundle_root}/../static-assets-outside.txt",
       "#{StaticAssets.bundle_root}/js/../../static-assets-outside.txt",
       "#{StaticAssets.bundle_root}/%2e%2e/static-assets-outside.txt"].each do |path|
        res = request(path)
        expect(res.body).not_to include('SECRET')
        expect(res.status).to eq(404)
      end
    ensure
      FileUtils.rm_f(outside)
    end

    it 'leaves every other request to the app' do
      expect(request('/style.css').body).to eq('from the app')
      expect(request('/assets').body).to eq('from the app')
      expect(request('/assets/abc').body).to eq('from the app')
      expect(request(StaticAssets.url('/style.css'), method: 'POST').body).to eq('from the app')
    end
  end
end

RSpec.describe 'Static asset caching in the app', type: :request do
  require_relative '../app'
  include Rack::Test::Methods
  def app = Sinatra::Application

  # Methods, not constants: a constant here is every spec file's (dm_device_spec has an APP).
  def dm_tablet     = 'spec-dm-tablet'
  def lan           = '192.168.1.20'
  def browser_agent = 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/131.0 Safari/537.36'
  def app_agent     = 'Dalvik/2.1.0 (Linux; U; Android 14; Pixel 8 Build/UQ1A)'

  before { DeviceRegistry.instance.assign_dm(dm_tablet) }
  after  { DeviceRegistry.instance.remove(dm_tablet) }

  def visit(path, env = {})
    header 'Host', 'localhost'
    get path, {}, { 'REMOTE_ADDR' => '127.0.0.1' }.merge(env)
    last_response
  end

  def tablet(env = {})
    { 'REMOTE_ADDR' => lan, 'HTTP_USER_AGENT' => browser_agent,
      'HTTP_COOKIE' => "#{DeviceRegistry::COOKIE}=#{dm_tablet}" }.merge(env)
  end

  def gunzip(body)
    Zlib::GzipReader.new(StringIO.new(body)).read
  end

  it 'links the stylesheet and the page scripts through versioned URLs' do
    body = visit('/compendium?view=classes').body
    root = Regexp.escape(StaticAssets.bundle_root)
    expect(body).to match(/<html data-asset-root="#{root}">/)
    expect(body).to match(%r{<link rel="stylesheet" href="#{root}/style\.css">})
    expect(body).to match(%r{<script type="module" src="#{root}/app\.js">})
    expect(body).to match(%r{<script type="module" src="#{root}/js/ui/dmNotices\.js">})
  end

  it 'links no script or stylesheet by its plain path on any menu page' do
    %w[/character-sheets /character-creation /store /notes /compendium /status /dm /encounter /monster-creation].each do |page|
      body = visit(page).body
      plain = body.scan(/<(?:script|link)[^>]*(?:src|href)="(\/[^"]+)"/).flatten.reject { |u| u.start_with?('/assets/') }
      expect(plain).to eq([]), "#{page}: #{plain.inspect}"
    end
  end

  it 'serves a versioned URL to be kept for good, without cookies' do
    res = visit(StaticAssets.url('/app.js'))
    expect(res.status).to eq(200)
    expect(res.headers['cache-control']).to eq('public, max-age=31536000, immutable')
    expect(res.headers['set-cookie']).to be_nil
    expect(res.body.b).to eq(File.binread(File.join(StaticAssets.root, 'app.js')))
  end

  it 'resolves the module graph under the same versioned prefix' do
    res = visit("#{StaticAssets.bundle_root}/js/ui/atlasMap.js")
    expect(res.status).to eq(200)
    expect(res.headers['cache-control']).to include('immutable')
  end

  it 'still serves plain static paths, checked every time' do
    res = visit('/style.css')
    expect(res.status).to eq(200)
    expect(res.headers['cache-control']).to eq('no-cache')
  end

  it 'gzips pages for a DM device on the LAN' do
    plain = visit('/compendium').body
    res = visit('/compendium', tablet('HTTP_ACCEPT_ENCODING' => 'gzip'))
    expect(res.headers['content-encoding']).to eq('gzip')
    expect(res.body.bytesize).to be < plain.bytesize / 2
    expect(gunzip(res.body)).to include('<html data-asset-root=')
  end

  it 'gzips scripts for a browser on the LAN' do
    res = visit(StaticAssets.url('/app.js'), 'REMOTE_ADDR' => lan, 'HTTP_USER_AGENT' => browser_agent,
                                              'HTTP_ACCEPT_ENCODING' => 'gzip')
    expect(res.headers['content-encoding']).to eq('gzip')
    expect(res.headers['cache-control']).to include('immutable')
    expect(gunzip(res.body).b).to eq(File.binread(File.join(StaticAssets.root, 'app.js')))
  end

  it 'does not gzip on the server itself, or when the browser does not ask' do
    expect(visit('/compendium', 'HTTP_ACCEPT_ENCODING' => 'gzip').headers['content-encoding']).to be_nil
    expect(visit('/compendium', tablet).headers['content-encoding']).to be_nil
  end

  # The Android app's answers are left as they were.
  it 'does not gzip the /api answers' do
    res = visit('/api/hello', tablet('HTTP_ACCEPT_ENCODING' => 'gzip'))
    expect(res.status).to eq(200)
    expect(res.headers['content-encoding']).to be_nil
    expect(JSON.parse(res.body)).to include('ok' => true)
  end

  it 'does not gzip the files the app downloads' do
    res = visit('/item_images/ritual_book.svg', 'REMOTE_ADDR' => lan, 'HTTP_USER_AGENT' => app_agent,
                                                'HTTP_ACCEPT_ENCODING' => 'gzip')
    expect(res.status).to eq(200)
    expect(res.headers['content-encoding']).to be_nil
    expect(res.body.b).to eq(File.binread(File.join(StaticAssets.root, 'item_images/ritual_book.svg')))
  end

  it 'gives the app the stored image paths, and the website the versioned ones' do
    token = { id: 1, creature_id: '1', x: 0, y: 0, size: 1, label: 'T', image: '/style.css' }
    views = %i[dm player].to_h do |viewer|
      [viewer, app.new!.instance_eval { atlas_image_url(token[:image], viewer) }]
    end
    expect(views[:player]).to eq('/style.css')
    expect(views[:dm]).to eq(StaticAssets.url('/style.css'))
  end
end
