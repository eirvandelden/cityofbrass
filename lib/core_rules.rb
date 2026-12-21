require "core_rules/rulebook"
require "core_rules/entity"
require "core_rules/rule"
require "core_rules/seeder"

module CoreRules
  mattr_accessor :rulebooks

  #: (?untyped) -> Array[Rulebook]
  def self.all(show_all = false)
    config = show_all ? rulebooks : rulebooks.select { |v| v["active"] == "true" }
    config.map do |v|
      Rulebook.new(
        slug:         v["slug"],
        name:         v["name"],
        active:       v["active"],
        stock:        v["stock"],
        d20_system:   v["d20_system"],
        default_dice: v["default_dice"],
        license:      v["license"]
      )
    end
  end

  #: (untyped) -> Rulebook?
  def self.find(slug)
    all(true).detect { |r| r.slug == slug }
  end

  #: (untyped) -> String?
  def self.display_name(slug)
    find(slug)&.name
  end

  #: (untyped) -> bool
  def self.d20_system?(slug)
    rulebooks.any? { |v| v["slug"] == slug && v["d20_system"] == "true" }
  end

  #: (untyped) -> bool
  def self.stock?(slug)
    rulebooks.any? { |v| v["slug"] == slug && v["stock"] == "true" }
  end

  #: (untyped) -> untyped
  def self.license(slug)
    rulebook = rulebooks.detect { |v| v["slug"] == slug }
    rulebook["license"] if rulebook.present?
  end

  #: (untyped) -> untyped
  def self.default_dice(slug)
    rulebook = rulebooks.detect { |v| v["slug"] == slug }
    rulebook["default_dice"] if rulebook.present?
  end
end
