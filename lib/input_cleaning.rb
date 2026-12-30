require 'json'

# What a player's device sends, made safe to store and show
# (docs/project/input_cleaning.md).
module InputCleaning
  TEXT_MAX  = 2000
  LIST_MAX  = 2000
  DEPTH_MAX = 12
  BODY_MAX  = 1_048_576
  # Tabs and line breaks as well: no field a player fills in has more than one line.
  UNSAFE = /[[:cntrl:]<>]+/

  module_function

  # One line of text: valid UTF-8, no control characters, no angle brackets
  # (so it can never open a tag where a page prints it), a bounded length.
  def text(value, max: TEXT_MAX)
    value.to_s.dup.force_encoding(Encoding::UTF_8).scrub('').gsub(UNSAFE, ' ').strip[0, max]
  end

  # A parsed JSON value or a params tree, every string in it cleaned. Numbers,
  # booleans and nil pass; anything nested too deep is dropped.
  def deep(value, depth = 0)
    return nil if depth > DEPTH_MAX
    case value
    when String then text(value)
    when Hash   then value.first(LIST_MAX).to_h { |k, v| [k.is_a?(String) ? text(k, max: 200) : k, deep(v, depth + 1)] }
    when Array  then value.first(LIST_MAX).map { |v| deep(v, depth + 1) }
    else value
    end
  end

  # A whole number from whatever JSON gave: a list, an object or a boolean
  # where a number belongs counts as +default+ instead of failing the request.
  def int(value, default = 0)
    case value
    when Integer then value
    when Float   then value.finite? ? value.to_i : default
    when String  then value.to_i
    else default
    end
  end
end
