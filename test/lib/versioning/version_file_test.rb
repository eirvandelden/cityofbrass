require "test_helper"

class Versioning::VersionFileTest < ActiveSupport::TestCase
  test "the version file holds a plain version" do
    source = Rails.root.join(Versioning::Repository::VERSION_PATH).read

    assert_kind_of Versioning::Version, Versioning::Version.in_source(source)
  end
end
