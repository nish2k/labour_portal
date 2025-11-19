require "test_helper"

class SelfEmployed::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get self_employed_dashboard_index_url
    assert_response :success
  end
end
