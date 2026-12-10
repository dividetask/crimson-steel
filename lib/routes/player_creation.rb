require 'json'
require_relative '../player_creation'

# The app's New Character flow (docs/project/player_creation.md). Only a
# device the DM marked "New character" on the Status page may use it.
helpers do
  def creation_device!
    api_error(409, 'not creating') unless DeviceRegistry.instance.new_character?(current_device_id)
  end

  def creation_choices
    body = (JSON.parse(request.body.read) rescue nil)
    api_error(400, 'invalid payload') unless body.is_a?(Hash) && body['choices'].is_a?(Hash)
    body['choices']
  end
end

get '/api/creation' do
  creation_device!
  api_json(PlayerCreation.catalog)
end

# The choices so far: what each step still lacks, and once race and class
# are chosen, the sheet they make.
post '/api/creation/preview' do
  @reads_only = true
  creation_device!
  choices = creation_choices
  acc = PlayerCreation.draft(choices)
  api_json(ok: true, errors: PlayerCreation.errors(choices), sheet: acc && api_sheet(acc),
           feat_slots: PlayerCreation.feat_slots(choices))
end

post '/api/creation' do
  creation_device!
  begin
    id = PlayerCreation.create!(creation_choices, current_device_id)
  rescue ArgumentError => e
    api_error(422, e.message)
  end
  api_json(ok: true, id: id)
end
