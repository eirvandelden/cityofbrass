require "test_helper"

class Versioning::BumpTest < ActiveSupport::TestCase
  DATE = Date.new(2026, 2, 3)

  setup { @dir = Dir.mktmpdir }
  teardown { FileUtils.remove_entry(@dir) }

  test "plan bumps by the highest level" do
    major = fragment("major", "b", upgrading: "1. Do.\n")
    bump = plan("1.4.2", fragment("minor", "a"), major, fragment("patch", "c"))

    assert_equal "2.0.0", bump.version.to_s
  end

  test "notes order Added Changed Fixed" do
    fixed = fragment("minor", "a", sections: "### Fixed\n- **F** fix\n")
    added = fragment("minor", "b", sections: "### Added\n- **A** add\n### Changed\n- **C** change\n")

    assert_equal <<~NOTES, plan("1.0.0", fixed, added).notes
      ## 1.1.0 - 2026-02-03

      ### Added
      - **A** add

      ### Changed
      - **C** change

      ### Fixed
      - **F** fix
    NOTES
  end

  test "notes number the upgrading steps across fragments" do
    first = fragment("major", "a", upgrading: "1. One.\n")
    second = fragment("major", "b", upgrading: "1. Two.\n")

    assert_includes plan("1.0.0", first, second).notes, "### Upgrading\n1. One.\n2. Two.\n"
  end

  test "no fragment plans a patch with only the heading" do
    bump = plan("1.7.1")

    assert_equal "1.7.2", bump.version.to_s
    assert_equal "## 1.7.2 - 2026-02-03\n", bump.notes
    assert_empty bump.consumed
  end

  test "consumed lists the fragment paths" do
    one = fragment("minor", "a")

    assert_equal [ one.path ], plan("1.0.0", one).consumed
  end

  test "stamp_version rewrites the VERSION literal to the planned version" do
    stamped = plan("1.0.0", fragment("minor", "a")).stamp_version(%(module CityOfBrass\n  VERSION = "1.0.0"\nend\n))

    assert_includes stamped, %(VERSION = "1.1.0")
  end

  test "stamp_changelog inserts before the newest entry" do
    stamped = plan("1.0.0",
fragment("minor", "a")).stamp_changelog("# Changelog\n\nnote\n\n## 1.0.0 - 2026-01-01\n\nold\n")

    assert_equal 1, stamped.scan(/^## 1\.1\.0 /).size
    assert_operator stamped.index("## 1.1.0"), :<, stamped.index("## 1.0.0")
    assert_includes stamped, "note\n\n## 1.1.0"
  end

  test "stamp_changelog refuses a heading that exists" do
    bump = plan("1.0.0")

    assert_raises(ArgumentError) { bump.stamp_changelog("# Changelog\n\n## 1.0.1 - 2026-02-03\n") }
  end

  test "stamp_changelog refuses a changelog without a version heading" do
    assert_raises(ArgumentError) { plan("1.0.0").stamp_changelog("# Changelog\n") }
  end

  private
    def plan(latest, *fragments)
      Versioning::Bump.plan(latest: Versioning::Version.parse(latest), fragments: fragments, date: DATE)
    end

    def fragment(level, name, sections: "### Added\n- **#{name}** text\n", upgrading: nil)
      sections += "### Upgrading\n#{upgrading}" if upgrading
      path = File.join(@dir, "#{name}.md")
      File.write(path, "---\nlevel: #{level}\n---\n\n#{sections}")
      Versioning::Fragment.read(path)
    end
end
