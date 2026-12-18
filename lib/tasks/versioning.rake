namespace :versioning do
  desc "Publish the next Version from changelog.d (release workflow only)"
  task publish: :environment do # nothing here queries the database
    abort "versioning:publish runs only in the release workflow" unless ENV["PUBLISH_VERSION"] == "1"

    require "versioning"
    version = Versioning::Repository.new(root: Rails.root.to_s).publish
    puts(version ? "published #{version}" : "nothing to publish")
  end
end
