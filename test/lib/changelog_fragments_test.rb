require "test_helper"

class ChangelogFragmentsTest < ActiveSupport::TestCase
  DIRECTORY = Rails.root.join("changelog.d")

  test "every committed fragment reads" do
    fragments.each { |path| assert_kind_of Versioning::Fragment, Versioning::Fragment.read(path.to_s) }
  end

  test "the readme is not a fragment" do
    assert_not DIRECTORY.join("README.md").read.start_with?("---")
    assert_not_includes fragments.map { |path| path.basename.to_s }, "README.md"
  end

  private
    def fragments
      DIRECTORY.glob("**/*.md").reject { |path| path.basename.to_s == "README.md" }
    end
end
