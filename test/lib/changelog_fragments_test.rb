require "test_helper"

class ChangelogFragmentsTest < ActiveSupport::TestCase
  DIRECTORY = Rails.root.join("changelog.d")
  README = DIRECTORY.join("README.md")

  test "every committed fragment reads" do
    fragments.each { |path| assert_kind_of Versioning::Fragment, Versioning::Fragment.read(path.to_s) }
  end

  test "the readme is not a fragment" do
    assert_not README.read.start_with?("---")
  end

  private
    def fragments
      DIRECTORY.glob("**/*.md") - [ README ]
    end
end
