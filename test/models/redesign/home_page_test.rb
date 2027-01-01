require "test_helper"

class Redesign::HomePageTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = families(:empty)
    @user = users(:empty)
    @account = @family.accounts.create!(name: "Checking", currency: "USD", balance: 0, accountable: Depository.new, owner: @user)
    @food = @family.categories.create!(name: "Food", color: "#e99537", lucide_icon: "utensils")
  end

  test "the spending line ends on the amount spent" do
    today = Date.current.beginning_of_month + 9
    create_transaction(account: @account, amount: 80, category: @food, date: today - 5)
    create_transaction(account: @account, amount: -30, category: @food, date: today - 1)

    travel_to today.noon do
      home = Redesign::HomePage.new(family: @family, user: @user)
      assert_equal Money.new(50, "USD"), home.spent
      assert_equal [ today, home.spent ], home.spending_points.last
    end
  end

  test "nothing is left to show without a budget" do
    home = Redesign::HomePage.new(family: @family, user: @user)

    assert_nil home.budget
    assert_nil home.left
    assert_not home.over_budget?
  end
end
