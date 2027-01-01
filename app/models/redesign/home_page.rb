# What the redesigned Home shows: money left this month, where it went, the
# latest transactions, anything to review, net worth, and what is coming up.
class Redesign::HomePage
  UPCOMING_DAYS = 10
  UPCOMING_LIMIT = 3
  LIST_LIMIT = 4
  SPENDING_POINTS = 16

  CategorySpending = Data.define(:category, :total)
  UpcomingPayment = Data.define(:series, :date, :amount)

  attr_reader :family, :user, :today

  def initialize(family:, user:, today: Date.current)
    @family = family
    @user = user
    @today = today
  end

  def accounts?
    return @accounts if defined?(@accounts)

    @accounts = user.accessible_accounts.visible.exists?
  end

  # Read without creating one: opening Home must not write a budget.
  def budget
    return @budget if defined?(@budget)

    found = Budget.find_existing(family, start_date: today, user: user)
    @budget = found if found&.initialized? && found.budgeted_spending.positive?
  end

  # The budget month so far.
  def period
    @period ||= begin
      month = Period.current_month_for(family)
      Period.custom(start_date: month.start_date, end_date: today)
    end
  end

  def days_left
    (Period.current_month_for(family).then { |month| family.uses_custom_month_start? ? month.end_date : today.end_of_month } - today).to_i
  end

  def spent
    budget ? budget.actual_spending_money : money(net_totals.total_net_expense)
  end

  def left
    budget&.available_to_spend_money
  end

  def over_budget?
    budget.present? && budget.available_to_spend.negative?
  end

  # Net spending from the start of the month up to each date, counted the way
  # the headline is (refunds and credits netted within their category), so the
  # line ends on the number printed next to it. Sampled to keep the queries few.
  def spending_points
    @spending_points ||= begin
      step = (period.days / SPENDING_POINTS.to_f).ceil
      dates = period.date_range.to_a.reverse.each_slice(step).map(&:first).reverse
      dates.map do |date|
        to_date = Period.custom(start_date: period.start_date, end_date: date)
        [ date, date == today ? spent : money(income_statement.net_category_totals(period: to_date).total_net_expense) ]
      end
    end
  end

  def top_spending
    net_totals.net_expense_categories.sort_by { |row| -row.total }.first(LIST_LIMIT).map do |row|
      CategorySpending.new(category: row.category, total: money(row.total))
    end
  end

  def latest_entries
    @latest_entries ||= family.entries
      .where(account_id: user.accessible_accounts.visible.reorder(nil).select(:id))
      .where(entryable_type: "Transaction", excluded: false)
      .excluding_split_parents
      .excluding_scheduled
      .reverse_chronological
      .preload(:account, entryable: [ :category, { transfer_as_inflow: :outflow_transaction }, { transfer_as_outflow: :inflow_transaction } ])
      .limit(LIST_LIMIT)
      .to_a
  end

  def review_count
    @review_count ||= reviewable_entries.count
  end

  def next_review
    @next_review ||= family.entries.where(id: reviewable_entries.select(:id)).preload(:account, :entryable).reverse_chronological.first
  end

  def net_worth
    balance_sheet.net_worth_money
  end

  # From the end of last month to today.
  def net_worth_series
    @net_worth_series ||= balance_sheet.net_worth_series(
      period: Period.custom(start_date: period.start_date - 1.day, end_date: today)
    )
  end

  def upcoming
    return [] if family.recurring_transactions_disabled?

    @upcoming ||= family.recurring_transactions.accessible_by(user).active
      .where(next_expected_date: today..(today + UPCOMING_DAYS))
      .includes(:merchant)
      .order(:next_expected_date, :id)
      .limit(UPCOMING_LIMIT)
      .map { |series| UpcomingPayment.new(series: series, date: series.next_expected_date, amount: upcoming_amount(series)) }
  end

  private
    # A personal budget reads its owner's accounts, as Budget itself does.
    def income_statement
      @income_statement ||= if budget&.user_id
        family.income_statement(user: user, accounts: family.accounts.where(owner_id: budget.user_id).included_in_reports)
      else
        family.income_statement(user: user)
      end
    end

    def net_totals
      @net_totals ||= income_statement.net_category_totals(period: period)
    end

    def balance_sheet
      @balance_sheet ||= family.balance_sheet(user: user)
    end

    def reviewable_entries
      Current.annotatable_entries.uncategorized_transactions
    end

    def upcoming_amount(series)
      amount = series.manual? && series.expected_amount_avg.present? ? series.expected_amount_avg : series.amount
      Money.new(amount, series.currency)
    end

    def money(amount)
      Money.new(amount, family.currency)
    end
end
