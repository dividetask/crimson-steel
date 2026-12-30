require 'spec_helper'
require 'rack/test'
require_relative '../../app'

# The Compendium's Spells view: the tablet's spell screen
# (docs/project/compendium.md → The Spells view).
RSpec.describe 'Compendium Spells view' do
  include Rack::Test::Methods
  def app = Sinatra::Application

  def visit(path)
    header 'Host', 'localhost'
    get path, {}, 'REMOTE_ADDR' => '127.0.0.1'
    last_response
  end

  describe SpellList do
    def spans(loose, sizes, cols = 6) = SpellList.box_spans(loose, sizes, cols)

    it 'makes a box as wide as its groups, never under two cells' do
      expect(spans(0, [1, 4]).map { |s| s[:span] }).to eq([2, 4])
    end

    it 'stretches the last box of a row to fill it' do
      expect(spans(0, [3, 2]).map { |s| s[:span] }).to eq([3, 3])
    end

    it 'wraps a box that does not fit when two or more cells are left' do
      expect(spans(0, [3, 4])).to eq([{ span: 3, wrap: false }, { span: 3, wrap: true, start: 3 }])
    end

    it 'starts a new row when one cell is left' do
      expect(spans(0, [5, 3]).map { |s| s[:span] }).to eq([6, 6])
    end

    it 'orders Schools A–Z and their groups with no Subschool first' do
      groups = [{ label: 'B', school: 'Augury', subschool: 'Telepathy' }, { label: 'A', school: 'Augury', subschool: nil },
                { label: 'C', school: 'Arcana', subschool: nil }]
      expect(SpellList.by_school(groups).map { |s, subs| [s, subs.map(&:first)] })
        .to eq([['Arcana', [nil]], ['Augury', [nil, 'Telepathy']]])
    end
  end

  it 'draws every catalog spell as a group, with its versions below' do
    body = visit('/compendium?view=spells').body
    names = Abilities.list(type: 'spell').map { |s| s['name'] }
    tiles = body[/<div class="sp-groups-box">.*?<template data-panel/m].scan(/data-group="([^"]+)"/).flatten
    expect(tiles.map { |t| CGI.unescapeHTML(t) }).to match_array(names)
    expect(body).to include('data-panel="Heal"', 'Heal Petty Wounds', 'data-popup="Augury/Telepathy"')
  end

  it 'names the talents that change a series with their Class' do
    expect(visit('/compendium?view=spells').body).to include('Mage Hand Legerdemain (Arcane Trickster)')
  end

  it "shows a version's details in the group pop-up and opens no spell popup" do
    body = visit('/compendium?view=spells').body
    expect(body).to include('Tier ')
    expect(body).not_to include('cs-spell-link')
  end

  it 'keeps the rows for the tablet' do
    page = JSON.parse(visit('/api/compendium?view=spells').body)['page']
    expect(page['spells']).not_to be_empty
  end
end
