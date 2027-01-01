# Which build this checkout is: config/release_channel holds `production` on
# the PRODUCTION branch and `development` on the others
# (docs/project/pending_issues.md). A missing or unreadable file counts as
# production, so development tools never show by accident.
module ReleaseChannel
  PATH = File.expand_path('../config/release_channel', __dir__)

  module_function

  def name
    File.read(PATH).strip.downcase
  rescue SystemCallError
    'production'
  end

  def development? = name == 'development'
end
