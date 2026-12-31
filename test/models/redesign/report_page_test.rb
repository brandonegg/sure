require "test_helper"

class Redesign::ReportPageTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = families(:empty)
    @user = users(:empty)
    @account = @family.accounts.create!(name: "Checking", currency: "USD", balance: 0, accountable: Depository.new, owner: @user)
    @food = @family.categories.create!(name: "Food", color: "#e99537", lucide_icon: "utensils")
    @salary = @family.categories.create!(name: "Salary", color: "#4da568", lucide_icon: "banknote")
    @month = Date.current.beginning_of_month
  end

  test "nets refunds and works out shares" do
    create_transaction(account: @account, amount: -1000, category: @salary, date: @month)
    create_transaction(account: @account, amount: 300, category: @food, date: @month)
    create_transaction(account: @account, amount: -50, category: @food, date: @month)

    report = page
    assert_equal Money.new(1000, "USD"), report.income
    assert_equal Money.new(250, "USD"), report.expense
    assert_equal Money.new(750, "USD"), report.kept
    assert_equal [ [ "Food", 100 ] ], report.spending.map { |share| [ share.category.name, share.percent.round ] }
    assert_equal [ "Salary" ], report.income_sources.map { |share| share.category.name }
  end

  test "covers six months, each on its own" do
    create_transaction(account: @account, amount: 40, category: @food, date: @month - 1.day)

    months = page.months
    assert_equal (0..5).map { |back| @month << back }.reverse, months.map(&:date)
    assert_equal [ 0, 40 ], months.last(2).map { |month| month.expense.amount.to_i }.reverse
  end

  test "is empty without activity" do
    assert_not page.any?
  end

  private
    def page
      Redesign::ReportPage.new(family: @family, user: @user, period: Period.custom(start_date: @month, end_date: @month.end_of_month))
    end
end
