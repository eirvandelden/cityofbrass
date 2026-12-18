require "test_helper"

class Versioning::VersionTest < ActiveSupport::TestCase
  test "parse reads X.Y.Z" do
    assert_equal "12.3.4", Versioning::Version.parse("12.3.4").to_s
  end

  test "refuses a v prefix" do
    assert_raises(ArgumentError) { Versioning::Version.parse("v1.7.1") }
  end

  test "refuses text that is not a version" do
    assert_raises(ArgumentError) { Versioning::Version.parse("1.7") }
  end

  test "bump raises each level" do
    version = Versioning::Version.parse("1.2.3")

    assert_equal "2.0.0", version.bump(Versioning::Level.parse("major")).to_s
    assert_equal "1.3.0", version.bump(Versioning::Level.parse("minor")).to_s
    assert_equal "1.2.4", version.bump(Versioning::Level.parse("patch")).to_s
  end

  test "in_source reads the VERSION literal" do
    source = %(module CityOfBrass\n  VERSION = "3.1.4"\nend\n)

    assert_equal "3.1.4", Versioning::Version.in_source(source).to_s
  end

  test "in_source refuses source without a plain version" do
    assert_raises(ArgumentError) { Versioning::Version.in_source("module CityOfBrass; end") }
  end

  test "stamp rewrites the VERSION literal" do
    source = %(module CityOfBrass\n  VERSION = "1.7.1"\nend\n)

    assert_equal %(module CityOfBrass\n  VERSION = "2.0.0"\nend\n), Versioning::Version.parse("2.0.0").stamp(source)
  end

  test "compares versions" do
    assert_operator Versioning::Version.parse("1.10.0"), :>, Versioning::Version.parse("1.9.9")
    assert_equal Versioning::Version.parse("1.0.0"), Versioning::Version.parse("1.0.0")
  end
end
