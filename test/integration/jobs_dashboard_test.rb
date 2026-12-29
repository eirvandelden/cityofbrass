require "test_helper"

class JobsDashboardTest < ActionDispatch::IntegrationTest
  test "signed out visitor is redirected to the admin login" do
    get "/jobs"

    assert_redirected_to "/admins/login"
  end

  test "admin can open the jobs dashboard" do
    sign_in admins(:dan)

    get "/jobs"

    assert_response :success
  end

  test "user cannot open the jobs dashboard" do
    sign_in users(:dan)

    get "/jobs"

    assert_redirected_to "/admins/login"
  end

  test "opening the jobs dashboard first keeps the Dutch and Italian translations" do
    sign_in admins(:dan)
    original_backend = I18n.backend
    I18n.backend = I18n::Backend::Simple.new

    get "/jobs"

    assert_response :success
    assert_equal "Spel", I18n.t("domain.game", locale: :nl)
    assert_equal "Gioco", I18n.t("domain.game", locale: :it)
  ensure
    I18n.backend = original_backend
  end
end
