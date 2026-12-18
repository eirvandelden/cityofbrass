require "date"

# Plans and publishes a new version of the app on every merge to main.
module Versioning; end

require_relative "versioning/shell"
require_relative "versioning/level"
require_relative "versioning/version"
require_relative "versioning/fragment"
require_relative "versioning/bump"
require_relative "versioning/repository"
