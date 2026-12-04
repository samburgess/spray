require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 1000 ]

  def after_teardown
    # Chrome 158 rejects Capybara's storage reset origin "*"; close test sessions first.
    Capybara.send(:session_pool).each_value { |session| session.driver.quit }
    super
  end
end
