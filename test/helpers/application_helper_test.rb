require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "not_provided renders a muted placeholder" do
    assert_dom_equal '<span class="text-base-300 italic">Not provided</span>', not_provided
  end
end
