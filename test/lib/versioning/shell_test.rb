require "test_helper"

class Versioning::ShellTest < ActiveSupport::TestCase
  test "call returns the output" do
    assert_equal "hello\n", Versioning::Shell.new.call(%w[ echo hello ])
  end

  test "call runs in the given directory" do
    Dir.mktmpdir do |dir|
      assert_equal File.realpath(dir), Versioning::Shell.new(dir).call(%w[ pwd ]).strip
    end
  end

  test "call raises Failed when the command fails" do
    error = assert_raises(Versioning::Shell::Failed) { Versioning::Shell.new.call(%w[ false ]) }

    assert_includes error.message, "false failed"
  end
end
