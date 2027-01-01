# One account: its balance over time, then its activity. It inherits which tabs
# an account type has and what they hold, so holdings, loan schedules and
# statements keep their own content.
class Redesign::AccountPage < UI::AccountPage
  def initialize(entries:, pagy:, split_parents: {}, **options)
    super(**options)
    @entries = entries
    @pagy = pagy
    @split_parents = split_parents
  end

  # Statements sit in the settings menu until they are asked for.
  def tabs
    @active_tab.to_s == "statements" ? super : super - [ :statements ]
  end

  def tab_content_for(tab)
    return super unless tab == :activity

    helpers.render("accounts/redesign/activity", account: account, entries: @entries, pagy: @pagy, split_parents: @split_parents)
  end

  # A loan's chart compares the balance with its schedule, which needs the
  # classic chart card.
  def loan_chart?
    loan_chart.present?
  end

  def series
    @series ||= account.balance_series(period: chart_period, view: :balance)
  end

  def change
    series.last.value - series.first.value if series.any?
  end

  # Paying down a debt is good news, although the figure went down.
  def change_tone
    improved = account.asset? ? !change.negative? : !change.positive?
    improved ? "su-pos" : "su-att"
  end

  def balance_label
    synced_at = account.last_synced_at
    synced_at ? t("redesign.accounts.balance_updated", day: helpers.redesign_day(synced_at.to_date).then { |day| synced_at.to_date >= Date.yesterday ? day.downcase : day }) : t("redesign.accounts.balance")
  end

  def converted_balance
    return if account.currency == account.family.currency

    account.balance_money.exchange_to(account.family.currency)
  rescue Money::ConversionError
    nil
  end
end
