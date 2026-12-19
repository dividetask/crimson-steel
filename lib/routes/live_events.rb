# Live updates (docs/project/live_updates.md): the Android app and the DM's
# Encounter page hold one Server-Sent Events connection each and fetch only
# when told something changed (lib/change_feed.rb).

# The web app changes the game only through POSTs: each one that succeeds
# is a change every listener should know about. A POST that only reads
# (it sets @reads_only) is not.
after do
  ChangeFeed.instance.bump! if request.post? && response.status < 400 && !@reads_only
end

# The effects log names the request behind each change (lib/effect_log.rb).
# Worked out only when a change is written.
before do
  EffectLog.request = lambda do
    who = dm_host? ? 'DM page' : (dm_device? ? 'DM tablet' : "tablet of ##{assigned_character_id || '?'}")
    "#{request.request_method} #{request.path_info} (#{who})"
  end
end

helpers do
  # +gap+: the least time between two notices on this stream.
  def event_stream(gap: 0)
    content_type 'text/event-stream'
    headers 'Cache-Control' => 'no-cache', 'X-Accel-Buffering' => 'no'
    # Tests ask for a short-lived stream.
    max = params[:max].to_s.match?(/\A\d+(\.\d+)?\z/) ? [params[:max].to_f, ChangeFeed::MAX_SECONDS].min : ChangeFeed::MAX_SECONDS
    connection = env['puma.socket']
    stream do |out|
      ChangeFeed.send_at_once(connection)
      ChangeFeed.instance.stream(out, max: max, gap: gap)
    end
  end
end

# The Android app: any device (one waiting to be assigned a Character too,
# so it hears the moment the DM assigns it).
get '/api/events' do
  event_stream(gap: ChangeFeed::APP_NOTICE_GAP)
end

# The DM's Encounter page.
get '/encounter/events' do
  halt 403 unless dm?
  event_stream
end

# The DM's notice in the top bar, re-fetched when something changes.
get '/dm/notices' do
  halt 403 unless dm?
  erb :_dm_notices, layout: false
end
