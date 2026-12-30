# The DM's hotspot switch on the Status page (lib/hotspot.rb,
# docs/project/hotspot.md). Starting can take half a minute: the request
# waits for it, and the page it returns to shows the result.

# Counts what reaches the server over the hotspot, for the card.
before { Hotspot.instance.heard(:requests, remote_addr) }

# The checkbox: the choice is remembered, and the server acts on it now and
# every time it starts. `move` asks for the start that first moves the
# computer's own Wi-Fi to a channel it can host on.
# The switch changes the server computer's own Wi-Fi, so it stays on that
# computer: a DM device does not get it.
post '/hotspot/enabled' do
  halt 403 unless dm_host?
  if params[:enabled] == '1'
    Hotspot.instance.enable(move: params[:move] == '1')
  else
    Hotspot.instance.disable
  end
  redirect '/status#hotspot'
end
