require 'bundler/setup'
require 'sinatra'

set :port, (ENV['CRIMSON_PORT'] || 4567).to_i
set :bind, '0.0.0.0'
# Enough web-server threads for a full table: each phone and the DM's page
# holds one live-updates connection (lib/change_feed.rb).
# On Ctrl-C, Puma waits for open requests to finish — and a live-updates
# connection stays open for minutes. Give them a second, then stop anyway.
# ChangeFeed::THREADS; once Puma is up, Ctrl-C first closes those connections.
puma_events = begin
  require 'puma/events'
  Puma::Events.new.tap { |ev| ev.after_booted { ChangeFeed.close_on_signals! } }
rescue LoadError, NoMethodError
  nil
end
set :server_settings, { Threads: "0:32", force_shutdown_after: 1 }.merge(puma_events ? { events: puma_events } : {})
set :views, File.join(__dir__, 'views')
set :public_folder, File.join(__dir__, 'public')
set :static_cache_control, [:no_cache]
set :erb, escape_html: false
enable :sessions

$LOAD_PATH.unshift(File.join(__dir__, 'lib'))

require 'abilities'
require 'conditions'
require 'dice_resolution'
require 'timekeeping'
require 'chronicle'
require 'creatures'
require 'creatures/advancement'
require 'proficiencies'
require 'encounter'
require 'atlas'
require 'equipment'
# Nullify Magic makes the magic items of the creatures inside it mundane.
Equipment.magic_suppressed = lambda do |owner|
  owner.start_with?('creature:') && Encounter::MagicSuppression.nullified?(owner.delete_prefix('creature:'))
end
Equipment.owner_tier = lambda do |owner|
  owner.start_with?('creature:') ? Creatures.lookup(owner.delete_prefix('creature:'))&.tier : nil
end
require 'item_icons'
require 'spell_icons'
require 'uploads'
require 'rack/deflater'
require 'static_assets'
require 'view_reloader'
require 'api_queue'

# docs/project/server_performance.md
# Compiled templates are kept until a file under views/ changes.
set :reload_templates, proc { ViewReloader.changed?(views) }

# gzip the website's pages for a browser on another device. The server's own
# (loopback) browser has no network to save, and what the app's own requests
# fetch (its /api answers, the files it downloads) stays as it was.
use Rack::Deflater,
    include: %w[text/html text/css text/javascript application/javascript
                application/json image/svg+xml],
    if: lambda { |env, status, _headers, _body|
      status == 200 && !LOOPBACK_ADDRS.include?(env['REMOTE_ADDR']) &&
        !env['PATH_INFO'].to_s.start_with?('/api/') &&
        env['HTTP_USER_AGENT'].to_s.include?('Mozilla') # every browser, not the app
    }

# Versioned URLs a browser may keep for good (`asset_path` in the views).
use StaticAssets::Server

# The phones' reads are answered in turn, so a change that wakes them all
# leaves the DM's page room.
use ApiQueue

require_relative 'lib/dice_resolution/config_js_generator'
require_relative 'lib/combat_maneuvers'
# Regenerate the JS config from the YAML so the browser modules always
# reflect the current dice_resolution_config.yaml.
DiceResolution::ConfigJsGenerator.generate

# Status page sample data — one module per sub-view so each page's
# dummy data stays scoped to that page.
require_relative 'lib/status/sample_rolls'
require_relative 'lib/status/sample_check'
require_relative 'lib/status/sample_conditions'
require_relative 'lib/status/sample_creatures'
require_relative 'lib/status/sample_timekeeping'
require_relative 'lib/status/sample_chronicle'
require_relative 'lib/status/sample_encounter'
require_relative 'lib/status/sample_equipment'

require_relative 'lib/creature_sheet'
require_relative 'lib/sheet_layout'
require_relative 'lib/sheet_cards'
require_relative 'lib/wands'
require_relative 'lib/item_mechanics'
require_relative 'lib/sheet_math'
require_relative 'lib/roll_log'
require_relative 'lib/scene_round'
require_relative 'lib/spell_list'
require_relative 'lib/spell_detail'
require_relative 'lib/class_list'
require_relative 'lib/live_roster'
require_relative 'lib/test_docs'
require_relative 'lib/glossary_docs'
require_relative 'lib/doc_markdown'
require_relative 'lib/config_tables'
require_relative 'lib/common_docs'
require_relative 'lib/design_docs'
require_relative 'lib/doc_blocks'
require_relative 'lib/compendium'
require_relative 'lib/device_registry'
require_relative 'lib/input_cleaning'
require_relative 'lib/helpers'
require_relative 'lib/lan_discovery'
require_relative 'lib/hotspot'
require_relative 'lib/player_requests'
require_relative 'lib/check_requests'
require_relative 'lib/action_flow'
require_relative 'lib/server_builder'
require_relative 'lib/dice_colors'
require_relative 'lib/level_targets'
require_relative 'lib/rebuilds'
require_relative 'lib/spot_checks'
require_relative 'lib/level_up_wizard'
require_relative 'lib/level_up_series'
require_relative 'lib/feat_wizard'
require_relative 'lib/change_feed'
require_relative 'lib/action_sounds'
require_relative 'lib/data_migrations'
require_relative 'lib/app_release'
require_relative 'lib/device_logs'
require_relative 'lib/test_dice'
require_relative 'lib/effect_log'
require_relative 'lib/release_channel'
require_relative 'lib/pending_issues'

%w[input_cleaning home character_sheets character_creation store notes compendium status devices chronicle encounter encounter_looting encounter_afflictions encounter_turn_saves encounter_area_saves encounter_reactions encounter_special encounter_attack_ui encounter_damage_reactions scenes dm_tablet dm_adjust encounter_cast_ui encounter_cast_resolution inventory atlas sheet_modals dm monster_creation api downtime_api group_checks compendium_api player_creation check_requests action_flows server_flows maneuvers live_events hotspot pending_issues].each do |name|
  require_relative "lib/routes/#{name}"
end
require_relative 'lib/routes/test_dice' if TestDice.enabled?

# LAN discovery for the Android app: answer its UDP probe so it can find this
# server without typing an IP address (lib/lan_discovery.rb). Only when this
# file is run as the server (`ruby app.rb`), never under rspec / rack-test.
if Sinatra::Application.run?
  # One-time changes to the campaign data in data/ (lib/data_migrations.rb).
  DataMigrations.run!
  # From here on, what changes on a creature is logged (lib/effect_log.rb).
  EffectLog.namer = ->(id) { (Creatures.get(id) || {})[:name] }
  EffectLog.context = lambda do
    es = Encounter.state
    [es.phase.to_s, ("scene #{es.current_scene_id}" if es.current_scene_id),
     (es.combat_active? ? es.round_label : 'no combat')].compact.join(' · ')
  end
  EffectLog.enabled = true
  # Still waiting for the build automation's APK? Say so in the console.
  (w = AppRelease.pending_warning) && warn("\n#{w}\n\n")
  # A test server must not answer the real tablets' discovery probes or run the hotspot.
  unless TestDice.enabled?
    LanDiscovery.start(http_port: settings.port, name: -> { Chronicle.store.campaign_name },
                       on_probe: ->(ip) { Hotspot.instance.heard(:searches, ip) })
    # Starts the hotspot when the DM has it enabled, and keeps it up (lib/hotspot.rb).
    Hotspot.keeper!
  end
end
