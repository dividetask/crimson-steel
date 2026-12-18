get '/notes' do
  @store      = Chronicle.store
  @timestamp  = @store.timestamp
  @chapters   = @store.list_chapters
  @current_chapter = @store.current_chapter
  @player_creatures = player_creatures

  @selected_chapter =
    if params[:chapter].to_s == 'all'
      nil
    elsif params.key?(:chapter)
      n = parse_chapter(params[:chapter])
      @chapters.any? { |c| c[:number] == n } ? n : nil
    else
      @current_chapter
    end

  # Keep Characters of Interest in sync with the npc roster: every `npc`
  # Creature gets a (DM-only, inactive) Creature Reference if it lacks one, so
  # it is visible and toggleable here. Promotion creates an active one instead.
  @store.ensure_creature_references(Creatures.list(group: 'npc').map { |id, _| id })

  @entries = @store.list_entries.sort_by { |e| [e['chapter'] || 0, e['notes_position'] || 9999] }
  erb :notes
end

# Session Summary (docs/project/session_summary.md).
helpers do
  # What a Session Summary can file: the DM's own Notes, and Scenes.
  def session_summary_entry?(entry)
    entry['entry_type'] == 'scene' || (entry['entry_type'] == 'note' && entry['owner_id'].nil?)
  end

  # The Sessions to tag a card with. Compared by identity, so an example Entry
  # (the Status page's) that shares an ID with a real one gets no tag.
  def entry_sessions(entry)
    return [] unless chronicle_store.get_entry(entry['id']).equal?(entry)

    chronicle_store.sessions_for_entry(entry['id'])
  end

  # A textarea posts CRLF line ends; a text that differs only in those is
  # left as it is stored.
  def same_text?(a, b)
    a.to_s.gsub("\r\n", "\n") == b.to_s.gsub("\r\n", "\n")
  end
end

get '/notes/session-summary' do
  @today   = Date.today
  entries  = Chronicle.store.list_entries(active_only: true).select { |e| session_summary_entry?(e) }
                      .sort_by { |e| [e['chapter'] || 0, e['notes_position'] || 9999] }
  @notes   = entries.select { |e| e['entry_type'] == 'note' }
  @scenes  = entries.select { |e| e['entry_type'] == 'scene' }
  erb :session_summary
end

post '/chronicle/session-summary' do
  picked = params[:date].to_s == 'other' ? params[:other_date] : params[:date]
  date   = (Date.iso8601(picked.to_s) rescue nil) or halt 400, 'Pick a session date.'

  updates  = {}
  selected = []
  rows = params[:entries].is_a?(Hash) ? params[:entries] : {}
  rows.each do |id, row|
    entry = chronicle_store.get_entry(id.to_i)
    next unless entry && row.is_a?(Hash) && session_summary_entry?(entry)

    change = { 'shared' => parse_bool(row['shared']) }
    %w[public_description dm_description].each do |f|
      change[f] = row[f].to_s if row.key?(f) && !same_text?(row[f], entry[f])
    end
    updates[entry['id']] = change
    selected << entry['id'] if parse_bool(row['selected'])
  end

  chronicle_store.record_session(
    date: date, entry_ids: selected, entry_updates: updates,
    summary_public: params[:summary_public], summary_dm: params[:summary_dm]
  )
  redirect '/notes'
end
