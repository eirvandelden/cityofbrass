require "test_helper"

class ActiveplayVirtualTableTokenTest < ActionDispatch::IntegrationTest
  SECRET = "0123456789abcdef0123456789abcdef".freeze

  setup do
    @game_master = users(:dan)
    @previous_secret = ENV["ACTIVEPLAY_SECRET"]
    ENV["ACTIVEPLAY_SECRET"] = SECRET
  end

  teardown do
    ENV["ACTIVEPLAY_SECRET"] = @previous_secret
  end

  test "new_token returns a token that decodes with the secret" do
    sign_in @game_master
    campaign = create_campaign
    virtual_table = Activeplay::VirtualTable.find_by!(campaign_id: campaign.id)

    get "/ap/virtual_tables/#{virtual_table.id}/new_token", xhr: true

    assert_response :success
    payload, header = JWT.decode(token_from(response.body), SECRET, true, algorithm: "HS256")

    assert_equal "HS256", header["alg"]
    assert_equal %w[campaignId characterId color exp name residentId], payload.keys.sort
    assert_equal "GM", payload["name"]
    assert_equal campaign.id, payload["campaignId"]
    assert_equal residents(:razune).id, payload["residentId"]
  end

  private

  def create_campaign
    post "/cm/campaigns", params: { campaign: {
      name: "Token Table", privacy: "Private", core_rules: "pf1e",
      short_description: "A campaign for the token test.", full_description: "<p>A campaign.</p>"
    } }
    Campaignmanager::Campaign.find_by!(name: "Token Table")
  end

  def token_from(body)
    body[/token = '([^']+)'/, 1]
  end
end
