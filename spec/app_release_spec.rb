require 'spec_helper'
require 'rack/test'
require 'json'
require 'tmpdir'
require 'fileutils'
require 'zlib'
require_relative '../app'

# Settings → App updates (lib/app_release.rb, docs/project/app_updates.md).
# The APKs here are made by the spec: a branch's own android/versions/ is
# never merged (CLAUDE.md), so a fresh branch has none.
RSpec.describe 'App updates from the server', type: :request do
  include Rack::Test::Methods
  def app = Sinatra::Application

  let(:root) { Dir.mktmpdir('app-release') }
  let(:versions) { File.join(root, 'android', 'versions') }

  before do
    header 'Host', '192.168.1.10:4567'
    FileUtils.mkdir_p(versions)
    stub_const('AppRelease::DIR', versions)
  end

  after { FileUtils.remove_entry(root) }

  # A zip holding only AndroidManifest.xml, whose text carries the version
  # name the way a built APK's does (UTF-16 or UTF-8).
  def write_apk(file, build, encoding: 'UTF-16LE')
    name = 'AndroidManifest.xml'
    body = "\x03\x00\x08\x00".b + build.encode(encoding).b
    crc = Zlib.crc32(body)
    size = body.bytesize
    local = ["PK\x03\x04".b, 20, 0, 0, 0, 0, crc, size, size, name.bytesize, 0].pack('a4vvvvvVVVvv') + name + body
    central = ["PK\x01\x02".b, 20, 20, 0, 0, 0, 0, crc, size, size, name.bytesize, 0, 0, 0, 0, 0, 0]
              .pack('a4vvvvvvVVVvvvvvVV') + name
    eocd = ["PK\x05\x06".b, 0, 0, 1, 1, central.bytesize, local.bytesize, 0].pack('a4vvvvVVv')
    path = File.join(versions, file)
    File.binwrite(path, local + central + eocd)
    path
  end

  # Commits a file the way the build automation does.
  def commit_build(path, message)
    git = "git -C #{root} -c user.name=build -c user.email=build@example.invalid"
    system("git -C #{root} init -q") unless File.directory?(File.join(root, '.git'))
    system("#{git} add #{path} && #{git} commit -q -m '#{message}'") or raise 'git commit failed'
  end

  it 'parses versions the way the app names them' do
    expect(AppRelease.parse('v0.036 a (cb86)')).to eq([0, 36])
    expect(AppRelease.parse('v0.100.apk')).to eq([0, 100])
  end

  it 'warns at startup while the app code is newer than the newest APK' do
    allow(AppRelease).to receive(:latest).and_return(version: 'v0.036', path: '/x', size: 1)
    allow(AppRelease).to receive(:checkout_version).and_return('v0.037 b')
    expect(AppRelease.pending_warning).to include('v0.037 b', 'newest APK here is v0.036', 'git pull')
    allow(AppRelease).to receive(:checkout_version).and_return('v0.036 c')
    expect(AppRelease.pending_warning).to be_nil
  end

  it 'warns at startup while the checkout has no APK at all' do
    allow(AppRelease).to receive(:checkout_version).and_return('v0.001 a')
    expect(AppRelease.pending_warning).to include('v0.001 a', 'newest APK here is none')
  end

  it 'tells the app which commit the newest APK was built from, in /api/hello too' do
    commit_build(write_apk('v0.001.apk', 'v0.001 a (1111)'), 'Build v0.001.apk (from 1111aaa)')
    commit_build(write_apk('v0.002.apk', 'v0.002 a (abc1)'), 'Build v0.002.apk (from abc1234)')
    get '/api/app/latest', {}, 'REMOTE_ADDR' => '192.168.1.50'
    j = JSON.parse(last_response.body)
    expect(j).to include('version' => 'v0.002', 'commit' => 'abc1234', 'build' => 'v0.002 a (abc1)')
    get '/api/hello', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(JSON.parse(last_response.body)['app']).to eq('version' => 'v0.002', 'commit' => 'abc1234', 'build' => 'v0.002 a (abc1)')
  end

  it 'names no commit for an APK the build automation did not commit' do
    write_apk('v0.002.apk', 'v0.002 a (abc1)')
    get '/api/app/latest', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(JSON.parse(last_response.body)).to include('version' => 'v0.002', 'commit' => nil)
  end

  it 'tells the app the version name the newest APK calls itself, read from the APK' do
    write_apk('v0.002.apk', 'v0.002 b (abc1)', encoding: 'UTF-8')
    get '/api/app/latest', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(JSON.parse(last_response.body)['build']).to eq('v0.002 b (abc1)')
    # A build of another branch under another file name keeps its own name.
    expect(AppRelease.build_name(write_apk('v0.001.apk', 'v0.294 a (f948)'))).to eq('v0.294 a (f948)')
    expect(AppRelease.build_name(File.expand_path('../Gemfile', __dir__))).to be_nil
  end

  it 'reads the version the checkout builds as' do
    expect(AppRelease.checkout_version).to match(/\Av\d+\.\d+ [a-z]+\z/)
  end

  it 'offers the newest APK in android/versions to any device' do
    write_apk('v0.009.apk', 'v0.009 a (9999)')
    newest = write_apk('v0.010.apk', 'v0.010 a (1010)')
    File.write(File.join(versions, 'latest.apk'), 'not a numbered build')
    get '/api/app/latest', {}, 'REMOTE_ADDR' => '192.168.1.50'
    j = JSON.parse(last_response.body)
    expect(j['version']).to eq('v0.010')
    get j['url'], {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(last_response.status).to eq(200)
    expect(last_response.content_type).to include('application/vnd.android.package-archive')
    expect(last_response.body.bytesize).to eq(j['size'])
    expect(last_response.body.b).to eq(File.binread(newest))
  end

  it 'offers nothing while the checkout has no APK' do
    FileUtils.remove_entry(versions)
    get '/api/app/latest', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(JSON.parse(last_response.body)).to include('ok' => true, 'version' => nil, 'url' => nil)
    get '/api/app/apk', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(last_response.status).to eq(404)
    get '/api/hello', {}, 'REMOTE_ADDR' => '192.168.1.50'
    expect(JSON.parse(last_response.body)['app']).to be_nil
  end
end
