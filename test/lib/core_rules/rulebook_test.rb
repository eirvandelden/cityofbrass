require "test_helper"

class CoreRules::RulebookTest < ActiveSupport::TestCase
  test "active only when the json says true" do
    assert_predicate CoreRules::Rulebook.new(active: "true"), :active?
    assert_not CoreRules::Rulebook.new(active: "false").active?
    assert_not CoreRules::Rulebook.new.active?
  end

  test "stock only when the json says true" do
    assert_predicate CoreRules::Rulebook.new(stock: "true"), :stock?
    assert_not CoreRules::Rulebook.new(stock: "false").stock?
    assert_not CoreRules::Rulebook.new.stock?
  end

  test "d20 system only when the json says true" do
    assert_predicate CoreRules::Rulebook.new(d20_system: "true"), :d20_system?
    assert_not CoreRules::Rulebook.new(d20_system: "false").d20_system?
    assert_not CoreRules::Rulebook.new.d20_system?
  end

  test "is built from keywords" do
    assert_predicate CoreRules::Rulebook, :keyword_init?
    assert_raises(ArgumentError) { CoreRules::Rulebook.new("dnd5e") }
  end

  test "keeps the license object" do
    license = { "label" => "OGL", "core_faq" => "faq" }

    assert_equal license, CoreRules::Rulebook.new(license: license).license
    assert_nil CoreRules::Rulebook.new.license
  end
end
