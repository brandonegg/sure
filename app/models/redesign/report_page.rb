# What the redesigned Reports shows for one month: what was kept, where money
# went, where it came from, and the months before it. The amounts are net of
# refunds, like on Home and in the budget.
class Redesign::ReportPage
  SPENDING_LIMIT = 5
  INCOME_LIMIT = 4
  MONTHS = 6

  Share = Data.define(:category, :total, :percent)
  Month = Data.define(:date, :income, :expense)

  attr_reader :family, :user, :period

  def initialize(family:, user:, period:)
    @family = family
    @user = user
    @period = period
  end

  def income
    money(totals.total_net_income)
  end

  def expense
    money(totals.total_net_expense)
  end

  def kept
    income - expense
  end

  def any?
    !income.zero? || !expense.zero?
  end

  def spending
    shares(totals.net_expense_categories, totals.total_net_expense, SPENDING_LIMIT)
  end

  def income_sources
    shares(totals.net_income_categories, totals.total_net_income, INCOME_LIMIT)
  end

  # Oldest first, ending with this month.
  def months
    @months ||= (MONTHS - 1).downto(0).map do |back|
      first = period.start_date << back
      month = back.zero? ? totals : totals_for(Period.custom(start_date: first, end_date: (period.start_date << (back - 1)) - 1.day))
      Month.new(date: first, income: money(month.total_net_income), expense: money(month.total_net_expense))
    end
  end

  private
    def totals
      @totals ||= totals_for(period)
    end

    def totals_for(range)
      income_statement.net_category_totals(period: range)
    end

    def shares(rows, sum, limit)
      rows.sort_by { |row| -row.total }.first(limit).map do |row|
        Share.new(category: row.category, total: money(row.total), percent: sum.zero? ? 0 : row.total / sum.to_d * 100)
      end
    end

    def income_statement
      @income_statement ||= family.income_statement(user: user)
    end

    def money(amount)
      Money.new(amount, family.currency)
    end
end
