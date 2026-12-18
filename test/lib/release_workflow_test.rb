require "test_helper"
require "yaml"

# The release workflow is the only place that pushes to main, so its safety settings are pinned here.
class ReleaseWorkflowTest < ActiveSupport::TestCase
  PUBLISH = "bin/rails versioning:publish".freeze

  test "the release workflow runs one at a time" do
    concurrency = workflow["concurrency"]

    assert_equal "release", concurrency["group"]
    assert_not concurrency["cancel-in-progress"]
  end

  test "the release workflow pushes atomically from main" do
    checkout = steps.find { |step| step["uses"].to_s.start_with?("actions/checkout") }

    assert_equal "main", checkout["with"]["ref"]
    assert_equal 0, checkout["with"]["fetch-depth"]
    assert checkout["with"]["fetch-tags"]
    assert_not_includes path.read, "github.sha"
    assert_includes Rails.root.join("lib/versioning/repository.rb").read, '"--atomic"'
  end

  test "the release workflow uses only the github token" do
    assert_equal [ "GITHUB_TOKEN" ], path.read.scan(/secrets\.(\w+)/).flatten.uniq
    assert_equal({ "contents" => "write" }, workflow["jobs"]["release"]["permissions"])
  end

  test "the token and PUBLISH_VERSION reach only the publish step" do
    assert_not workflow["jobs"]["release"].key?("env"), "a job-level env gives every step the write token"
    assert_equal [ publish_step ], steps.select { |step| step.fetch("env", {}).key?("GH_TOKEN") }
    assert_equal [ publish_step ], steps.select { |step| step.fetch("env", {}).key?("PUBLISH_VERSION") }
    assert_equal "${{ secrets.GITHUB_TOKEN }}", publish_step["env"]["GH_TOKEN"]
    assert_equal "1", publish_step["env"]["PUBLISH_VERSION"]
  end

  test "the checkout keeps no credentials for later steps" do
    checkout = steps.find { |step| step["uses"].to_s.start_with?("actions/checkout") }

    assert_same false, checkout["with"]["persist-credentials"]
    assert_includes publish_step["run"], "git remote set-url origin"
    assert_includes publish_step["run"], "${GH_TOKEN}"
  end

  test "every third party action is pinned to a commit" do
    third_party = steps.filter_map { |step| step["uses"] }.reject { |uses| uses.start_with?("actions/") }

    assert_not_empty third_party
    third_party.each { |uses| assert_match(/@\h{40}\z/, uses, "#{uses} is a mutable reference") }
  end

  test "the release workflow runs the task on a push to main and by hand" do
    assert_equal [ "main" ], workflow["on"]["push"]["branches"]
    assert workflow["on"].key?("workflow_dispatch")
    assert_includes publish_step["run"], PUBLISH
    assert_equal "test", publish_step["env"]["RAILS_ENV"]
  end

  private
    def workflow
      YAML.safe_load(path.read).tap { |hash| hash["on"] = hash.delete(true) if hash.key?(true) }
    end

    def path
      Rails.root.join(".github/workflows/release.yml")
    end

    def steps
      workflow["jobs"]["release"]["steps"]
    end

    def publish_step
      steps.find { |step| step["run"].to_s.include?(PUBLISH) }
    end
end
