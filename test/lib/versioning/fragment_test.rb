require "test_helper"

class Versioning::FragmentTest < ActiveSupport::TestCase
  setup { @dir = Dir.mktmpdir }
  teardown { FileUtils.remove_entry(@dir) }

  test "reads a minor fragment" do
    fragment = read("---\nlevel: minor\n---\n\n### Added\n- **A** thing\n")

    assert_equal "minor", fragment.level.to_s
    assert_equal({ "Added" => "- **A** thing" }, fragment.sections)
    assert_equal @path, fragment.path
    assert_empty fragment.upgrading_steps
  end

  test "reads the numbered upgrading steps of a major fragment" do
    fragment = read(major("1. First.\n   ```\n   code\n   ```\n2. Second.\n"))

    assert_equal [ "First.\n   ```\n   code\n   ```", "Second." ], fragment.upgrading_steps
  end

  test "refuses an unknown level" do
    assert_invalid "unknown level" do
      read("---\nlevel: huge\n---\n\n### Added\n- x\n")
    end
  end

  test "refuses a missing level" do
    assert_invalid "unknown level" do
      read("---\nother: 1\n---\n\n### Added\n- x\n")
    end
  end

  test "refuses an unknown section" do
    assert_invalid "unknown section Removed" do
      read("---\nlevel: minor\n---\n\n### Removed\n- x\n")
    end
  end

  test "refuses an empty section" do
    assert_invalid "section Added is empty" do
      read("---\nlevel: minor\n---\n\n### Added\n\n### Fixed\n- x\n")
    end
  end

  test "refuses a repeated section" do
    assert_invalid "appears twice" do
      read("---\nlevel: minor\n---\n\n### Added\n- x\n### Added\n- y\n")
    end
  end

  test "refuses a major fragment without upgrading steps" do
    assert_invalid "numbered ### Upgrading steps" do
      read("---\nlevel: major\n---\n\n### Added\n- x\n")
    end
  end

  test "refuses upgrading steps below major" do
    assert_invalid "belongs to a major fragment" do
      read("---\nlevel: minor\n---\n\n### Added\n- x\n### Upgrading\n1. Step.\n")
    end
  end

  test "refuses an upgrading line that is not a numbered step" do
    assert_invalid "not a numbered step" do
      read(major("Do this.\n")).upgrading_steps
    end
  end

  test "refuses a file without front matter" do
    assert_invalid "no front matter" do
      read("### Added\n- x\n")
    end
  end

  test "refuses text before the first heading" do
    assert_invalid "text before the first ### heading" do
      read("---\nlevel: minor\n---\n\nstray\n### Added\n- x\n")
    end
  end

  test "refuses a fragment without a section" do
    assert_invalid "at least one section" do
      read("---\nlevel: minor\n---\n")
    end
  end

  test "refuses front matter that is not a mapping" do
    assert_invalid "not a mapping" do
      read("---\n- a\n---\n\n### Added\n- x\n")
    end
  end

  test "refuses front matter that is not YAML" do
    assert_invalid "" do
      read("---\nlevel: [\n---\n\n### Added\n- x\n")
    end
  end

  private
    def major(steps)
      "---\nlevel: major\n---\n\n### Added\n- x\n### Upgrading\n#{steps}"
    end

    def read(text)
      @path = File.join(@dir, "fragment.md")
      File.write(@path, text)
      Versioning::Fragment.read(@path)
    end

    def assert_invalid(fragment_message)
      error = assert_raises(Versioning::Fragment::Invalid) { yield }

      assert_includes error.message, fragment_message
      assert_includes error.message, File.join(@dir, "fragment.md")
    end
end
