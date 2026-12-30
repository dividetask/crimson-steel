require 'date'

module Chronicle
  # A play Session: the real-world date it was played, the Entries filed under
  # it, and its Session Summary note. docs/common/chronicle/chronicle_design.md
  # → Session.
  module Session
    SUMMARY_TITLE = 'Session Summary'.freeze

    module_function

    def normalize(raw)
      h = Entry.stringify_keys(raw)
      {
        'id'               => Integer(h.fetch('id')),
        'date'             => parse_date(h.fetch('date')).iso8601,
        'entry_ids'        => Array(h['entry_ids']).map { |i| Integer(i) }.uniq,
        'summary_entry_id' => h['summary_entry_id'] && Integer(h['summary_entry_id'])
      }
    end

    def parse_date(value)
      value.is_a?(Date) ? value : Date.iso8601(value.to_s)
    end

    # "Friday November 3rd" — the year is left out on purpose.
    def readable_date(value)
      d = parse_date(value)
      "#{d.strftime('%A %B')} #{d.day}#{ordinal_suffix(d.day)}"
    end

    def summary_title(value)
      "#{SUMMARY_TITLE} #{readable_date(value)}"
    end

    def ordinal_suffix(day)
      return 'th' if (11..13).cover?(day % 100)

      { 1 => 'st', 2 => 'nd', 3 => 'rd' }.fetch(day % 10, 'th')
    end
  end
end
