require "test_helper"
require "open3"

class ChangelogFragmentsTest < ActiveSupport::TestCase
  DIRECTORY = Rails.root.join("changelog.d")
  README = DIRECTORY.join("README.md")

  test "every committed fragment reads" do
    fragments.each do |path|
      assert_kind_of Versioning::Fragment, Versioning::Fragment.read(Rails.root.join(path).to_s)
    end
  end

  test "the readme is not a fragment" do
    assert_not README.read.start_with?("---")
  end

  private
    # The same set Versioning::Repository reads: every tracked .md under changelog.d, dotfiles included.
    def fragments
      listed, status = Open3.capture2("git", "ls-files", "changelog.d", chdir: Rails.root.to_s)

      assert_predicate status, :success?

      listed.lines.map(&:chomp).select { |path| path.end_with?(".md") } - [ "changelog.d/README.md" ]
    end
end
