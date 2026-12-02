# The DM's hotspot switch on the Status page (lib/hotspot.rb,
# docs/project/hotspot.md). Starting can take half a minute: the request
# waits for it, and the page it returns to shows the result.
post '/hotspot/start' do
  halt 403 unless dm_host?
  Hotspot.instance.start(move: params[:move] == '1')
  redirect '/status#hotspot'
end

post '/hotspot/stop' do
  halt 403 unless dm_host?
  Hotspot.instance.stop
  redirect '/status#hotspot'
end
