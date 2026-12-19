require 'spec_helper'
require 'tmpdir'
require 'view_reloader'

# docs/project/server_performance.md → Templates.
RSpec.describe ViewReloader do
  let(:dir) { Dir.mktmpdir('view-reloader') }

  def write(name, content)
    path = File.join(dir, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
    path
  end

  before do
    ViewReloader.reset!
    write('layout.erb', '<html><%= yield %></html>')
    write('page.erb', '<p>page</p>')
  end

  after do
    ViewReloader.reset!
    FileUtils.remove_entry(dir) if File.exist?(dir)
  end

  context 'looking at the directory on every call' do
    before { stub_const('ViewReloader::CHECK_INTERVAL', 0) }

    it 'reports no change on the first look or while nothing changes' do
      expect(ViewReloader.changed?(dir)).to be(false)
      expect(ViewReloader.changed?(dir)).to be(false)
    end

    # Twice: a request rendering during the edit may have compiled the old
    # file into the fresh cache.
    it 'reports an edited template on the next two looks, then no more' do
      ViewReloader.changed?(dir)
      path = write('page.erb', '<p>edited page</p>')
      File.utime(Time.now + 5, Time.now + 5, path)
      expect(ViewReloader.changed?(dir)).to be(true)
      expect(ViewReloader.changed?(dir)).to be(true)
      expect(ViewReloader.changed?(dir)).to be(false)
    end

    it 'reports an added template, including one in a subfolder' do
      ViewReloader.changed?(dir)
      write('_partial.erb', '<b>new</b>')
      expect(ViewReloader.changed?(dir)).to be(true)
      write('nested/_deep.erb', '<i>deep</i>')
      expect(ViewReloader.changed?(dir)).to be(true)
    end

    it 'reports a removed template' do
      ViewReloader.changed?(dir)
      File.delete(File.join(dir, 'page.erb'))
      expect(ViewReloader.changed?(dir)).to be(true)
    end
  end

  it 'looks at the directory at most once per interval' do
    ViewReloader.changed?(dir)
    write('_partial.erb', '<b>new</b>')
    expect(ViewReloader.changed?(dir)).to be(false)

    stub_const('ViewReloader::CHECK_INTERVAL', 0)
    expect(ViewReloader.changed?(dir)).to be(true)
  end
end

RSpec.describe 'Template reloading in the app' do
  require_relative '../app'

  it 'keeps compiled templates until a view file changes' do
    Sinatra::Application.reload_templates # the first look only takes a snapshot
    expect(Sinatra::Application.reload_templates).to be(false)
  end
end
