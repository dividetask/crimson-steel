# Asking a wizard's questions one at a time (LevelUpWizard, FeatWizard): the
# answers given so far are taken in order, and the first question left without
# one stops the walk. The including class holds `@given` (answers still to
# take) and `@taken` (those that stood), and runs its steps inside
# `catch(:stop)`.
module WizardAsking
  # Between the values of a "many" answer. No option value holds it.
  SEPARATOR = ';'.freeze
  NAME_LENGTH = 40 # of a name, as typed

  private

  # The answers a step takes are dropped together when the rules refuse it.
  def step
    @mark = @taken.length
    yield
  end

  def refuse(reason)
    return unless reason

    @taken = @taken.first(@mark)
    throw :stop, { error: reason }
  end

  # `extra` rides along on the question (what the app draws beside it).
  def one(title, options, **extra)
    ask(title, 'one', 1, options, **extra) { |answer| options.find { |o| o[:value] == answer } }
  end

  def many(title, count, options, **extra)
    ask(title, 'many', count, options, **extra) do |answer|
      values = answer.split(SEPARATOR)
      picked = values.map { |v| options.find { |o| o[:value] == v } }
      picked if values.length == count && values.uniq.length == count && !picked.include?(nil)
    end
  end

  # A Set Skill's instance, in key form (perform_ + dance).
  def text(title)
    ask(title, 'text', 1, []) do |answer|
      slug = answer.downcase.strip.gsub(/[^a-z0-9]+/, '_').gsub(/\A_+|_+\z/, '')
      slug unless slug.empty? || answer.length > NAME_LENGTH
    end
  end

  # The stage the questions that follow belong to, for the app's title ("Choose Class").
  def stage(name)
    @stage = name
  end

  def ask(title, kind, count, options, **extra)
    question = { title: title, kind: kind, count: count, options: options, stage: @stage, **extra }.compact
    throw :stop, { question: question } if @given.empty?

    answer = @given.shift
    result = yield(answer)
    if result.nil?
      wanted = { 'one' => 'Choose one of these.', 'many' => "Choose #{count}.", 'text' => 'Give it a name.',
                 'buy' => 'Choose from these, each once.', 'attributes' => "Choose #{count}.",
                 'deity' => "Choose a deity and #{count} of its domains." }
      throw :stop, { question: question, error: wanted[kind] }
    end
    @taken << answer
    result
  end

  # A name as typed, trimmed.
  def words(title)
    ask(title, 'text', 1, []) do |answer|
      typed = answer.strip.gsub(/\s+/, ' ')
      typed unless typed.empty? || typed.length > NAME_LENGTH
    end
  end
end
