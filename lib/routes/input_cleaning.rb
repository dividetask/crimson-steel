# Every request from a player's device is cleaned before a route reads it
# (docs/project/input_cleaning.md). The DM's own requests are left as typed:
# notes and descriptions carry line breaks and markup.

# The phones' debug logs and screenshots are megabytes of lines and pictures;
# DeviceLogs cleans what it writes.
RAW_BODY_PATHS = %w[/api/logs /api/screenshots].freeze

before do
  next if dm?
  cleaned = InputCleaning.deep(params.to_h)
  params.replace(cleaned) if cleaned != params.to_h
  next unless request.post? && !RAW_BODY_PATHS.include?(request.path_info)

  if request.content_length.to_i > InputCleaning::BODY_MAX
    halt 413, { 'Content-Type' => 'application/json' }, { ok: false, error: 'request too large' }.to_json
  end
  request.body.rewind if request.body.respond_to?(:rewind)
  raw = request.body.read(InputCleaning::BODY_MAX + 1).to_s
  if raw.bytesize > InputCleaning::BODY_MAX
    halt 413, { 'Content-Type' => 'application/json' }, { ok: false, error: 'request too large' }.to_json
  end
  body = raw
  unless raw.strip.empty?
    parsed = (JSON.parse(raw) rescue :not_json)
    if parsed.is_a?(Hash)
      body = JSON.generate(InputCleaning.deep(parsed))
    elsif parsed != :not_json
      # Every route reads an object; a list or a bare value is nobody's request.
      halt 400, { 'Content-Type' => 'application/json' }, { ok: false, error: 'invalid payload' }.to_json
    end
  end
  request.env['rack.input'] = StringIO.new(body)
  request.env['CONTENT_LENGTH'] = body.bytesize.to_s
end
