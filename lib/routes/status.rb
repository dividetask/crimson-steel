STATUS_VIEWS = %w[status dice check conditions creatures timekeeping chronicle encounter equipment].freeze

get '/status' do
  # A player: who they are, their device id, and the Android app.
  unless dm_view?
    cid = assigned_character_id
    @player_character = cid && (Creatures.get(cid) rescue nil)
    @device_short = assignment_short_id(current_device_id)
    @app_release = AppRelease.latest
    return erb :status_player
  end
  @view = STATUS_VIEWS.include?(params[:view]) ? params[:view] : 'status'
  @check = Status::SampleCheck.check
  @rolls = Status::SampleRolls.rolls

  if @view == 'status'
    # The default landing pane hosts the live Device — Character
    # Assignment tool. Unlike the inspection sub-views (which run on
    # Status sample data), it reads the real DeviceRegistry and the
    # live player Characters that can be assigned to a device.
    @devices    = DeviceRegistry.instance.list
    @characters = Creatures.player_controlled
    @hotspot    = Hotspot.instance.status if dm_host?
  elsif @view == 'conditions'
    @catalog = Conditions::Catalog.load
    @creatures = Status::SampleConditions.creatures
    @save_examples = Status::SampleConditions.save_resolution_examples(@catalog)
  elsif @view == 'check'
    @catalog = Conditions::Catalog.load
    # Check Resolution sub-view shows just the multi-source demo (the
    # save with both a Reroll source and a Blessing Nudge source).
    # The other Conditions-tied saves live under the Conditions
    # sub-view.
    @save_examples = Status::SampleConditions.save_resolution_examples(@catalog)
                                              .select { |s| s[:stub_id] == 'save-bleed-t2-blessing' }
  elsif @view == 'creatures'
    @creature_demos = Status::SampleCreatures.demos
  elsif @view == 'encounter'
    @encounter_scenarios = Status::SampleEncounter.scenarios
  elsif @view == 'equipment'
    @store_demo = Status::SampleEquipment.store
  elsif @view == 'timekeeping'
    @timekeeping_examples = Status::SampleTimekeeping.timekeeping_examples
  elsif @view == 'chronicle'
    @chronicle_examples = Status::SampleChronicle.chronicle_examples.map do |ex|
      ex.merge(entry: Chronicle::Entry.normalize(ex[:entry]))
    end
  end

  @tests_html  = TestDocs.render_for(@view)
  @tests_title = TestDocs.title_for(@view)

  erb :status
end

helpers do
  # Every known device for the upload form's "From" list, this one first:
  # [[device_id, label, file-name part]]. The phone's browser has its own id,
  # separate from the app's, so the sender can pick the app's device instead.
  def screenshot_upload_devices
    names = Creatures.player_controlled.to_h { |c| [c[:id].to_i, c[:name]] }
    DeviceRegistry.instance.list
                  .sort_by { |d| d['device_id'] == current_device_id ? 0 : 1 }
                  .map do |d|
      name = names[d['character_id'].to_i] if d['character_id']
      who = d['dm'] == true ? 'DM' : (name || 'unassigned')
      model = DeviceLogs.model_from_ua(d['user_agent'])
      label = [who, model, assignment_short_id(d['device_id'])].compact.join(' · ')
      label += ' (this device)' if d['device_id'] == current_device_id
      [d['device_id'], label, DeviceLogs.device_label(d, character_name: name)]
    end
  end
end

# Screenshots sent by hand from the Status page, saved in device-logs/
# (docs/project/device_logs.md).
post '/status/screenshots' do
  files = Array(params[:images]).select { |f| f.is_a?(Hash) && f[:tempfile] }
  images = files.map { |f| f[:tempfile].rewind; f[:tempfile].read }
  from = screenshot_upload_devices.find { |id, _, _| id == params[:device_id] } ||
         screenshot_upload_devices.first
  error = if images.empty? then 'Pick at least one image.'
          elsif images.any? { |b| DeviceLogs.image_ext(b).nil? } then 'Only PNG, JPEG, GIF or WebP images.'
          elsif images.any? { |b| b.bytesize > DeviceLogs::MAX_PNG_BYTES } then 'An image is over 12 MB.'
          end
  if error || from.nil?
    session[:screenshot_upload] = { 'error' => error || 'Unknown device.' }
  else
    info = {
      'Kind' => 'uploaded screenshots',
      'Received' => Time.now.strftime('%Y-%m-%d %H:%M:%S %z'),
      'From device' => from[1].sub(' (this device)', ''),
      'From device id' => from[0],
      'Sent by device' => current_device_id,
      'IP' => request.ip,
      'User agent' => request.user_agent.to_s,
      'Server commit' => DeviceLogs.server_commit,
      'Original names' => files.map { |f| f[:filename].to_s }.join(', '),
      'Note' => params[:note].to_s.strip.gsub(/\s+/, ' ')[0, 500]
    }
    saved = DeviceLogs.save_uploads!(device: from[2], info: info, images: images)
    session[:screenshot_upload] = { 'saved' => saved.drop(1) }
  end
  redirect '/status#screenshots'
end
