module RedesignHelper
  # Signed-out pages follow the instance default.
  def redesigned_ui?
    Current.user ? Current.user.redesigned_ui? : Rails.configuration.x.ui.default_design == "redesign"
  end

  # Marks a page as having a redesigned template, so the layout leaves out the
  # breadcrumb bar that classic pages rely on.
  def redesigned_page(title)
    content_for(:redesigned_page) { "1" }
    content_for(:title) { "#{title} · #{product_name}" }
  end

  # The five places in the main navigation, in order.
  def redesign_places
    [
      { name: t("redesign.nav.home"), path: root_path, icon: "house", active: page_active?(root_path) },
      { name: t("redesign.nav.transactions"), path: transactions_path, icon: "receipt-text", active: page_active?(transactions_path) },
      { name: t("redesign.nav.budget"), path: budgets_path, icon: "target", active: page_active?(budgets_path) },
      { name: t("redesign.nav.accounts"), path: accounts_path, icon: "wallet", active: page_active?(accounts_path) },
      { name: t("redesign.nav.reports"), path: reports_path, icon: "chart-column", active: page_active?(reports_path) }
    ]
  end

  # Preview features keep their own entries for the people who turned them on.
  def redesign_extra_places
    return [] unless preview_features_enabled?

    [
      bills_nav_item&.slice(:name, :path, :icon, :active),
      { name: t("redesign.nav.plan"), path: plan_path, icon: "flag", active: [ plan_path, goals_path, retirement_plan_path ].any? { |path| page_active?(path) } },
      { name: t("redesign.nav.portfolio"), path: portfolio_path, icon: "briefcase", active: page_active?(portfolio_path) },
      # Opening Insights marks them read, so the link must not be prefetched.
      { name: t("redesign.nav.insights"), path: insights_path, icon: "lightbulb", active: page_active?(insights_path), prefetch: false, insights_badge: true }
    ].compact
  end

  # Summaries show whole units. Cents only matter on single transactions.
  def whole_money(money)
    format_money(money, precision: 0)
  end

  # Money in carries a plus sign, spending is plain.
  def redesign_amount(entry, precision: nil)
    text = format_money(entry.amount_money.abs, { precision: precision }.compact)
    entry.amount.negative? ? "+#{text}" : text
  end

  # A gain or loss with its sign, blurred in privacy mode.
  def redesign_change(money)
    tag.span("#{money.negative? ? "−" : "+"}#{whole_money(money.abs)}", class: "privacy-sensitive")
  end

  # "December", or "December 2025" outside the current year.
  def redesign_month_name(date)
    I18n.l(date, format: date.year == Date.current.year ? "%B" : "%B %Y")
  end

  # The category, or what the entry is when it can't have one.
  def redesign_entry_kind(entry)
    case (item = entry.entryable)
    when Transaction
      return t("redesign.transactions.transfer") if item.transfer? && item.category.nil?

      item.category&.name || t("redesign.transactions.uncategorized")
    when Trade then t("redesign.transactions.trade")
    when Valuation then t("redesign.transactions.balance_update")
    end
  end

  def redesign_entry_tile(entry, size: nil)
    case (item = entry.entryable)
    when Transaction
      return Redesign::IconTile.new(icon: "arrow-left-right", size: size) if item.transfer?

      Redesign::IconTile.for_category(item.category, size: size)
    when Trade then Redesign::IconTile.new(icon: "trending-up", tone: "blue", size: size)
    else Redesign::IconTile.new(icon: "scale", size: size)
    end
  end

  # Categories to offer in one tap: the current one, then those picked lately,
  # then the most common ones of the past three months.
  def redesign_usual_categories(current, limit: 3)
    usual = [ current, *Category.recently_used_for(family: Current.family, limit: limit) ].compact.uniq
    return usual.first(limit) if usual.size >= limit

    counts = Current.family.transactions.joins(:entry)
      .where(entries: { date: 3.months.ago.to_date.. }).where.not(category_id: [ nil, *usual.map(&:id) ])
      .group(:category_id).order(Arel.sql("COUNT(*) DESC, category_id")).limit(limit - usual.size).count
    usual + Current.family.categories.where(id: counts.keys).sort_by { |category| counts.keys.index(category.id) }
  end

  # The category this person's transactions of the same name usually get.
  def redesign_suggested_category(name)
    Current.family.transactions.merge(Account.accessible_by(Current.user))
      .name_suggestions_for_names([ name ]).first&.category
  end

  # "$81 spent" or "$50 in" for a day, without transfers. One figure per
  # currency.
  def redesign_day_total(entries)
    counted = entries.select { |entry| entry.entryable.is_a?(Transaction) && !entry.transaction.transfer? }
    counted.group_by(&:currency).filter_map do |_currency, group|
      total = group.sum(Money.new(0, group.first.currency), &:amount_money)
      next if total.zero?

      t(total.positive? ? "redesign.transactions.day_spent" : "redesign.transactions.day_received", amount: whole_money(total.abs))
    end.join(" · ")
  end

  # For the element around any page that lists transactions. See
  # redesign_list_controller.js.
  def redesign_list_attributes
    tag.attributes(data: {
      controller: "redesign-list",
      action: "turbo:submit-end@document->redesign-list#refresh close@document->redesign-list#dialogClosed:capture turbo:morph@document->redesign-list#highlight"
    })
  end

  # Accounts under Settings, where connections are managed. In the classic UI
  # that is the accounts page itself.
  def manage_accounts_path
    redesigned_ui? ? accounts_path(manage: 1) : accounts_path
  end

  REDESIGN_PERIODS = { "month" => "last_30_days", "quarter" => "last_90_days", "year" => "last_365_days", "all" => "all_time" }.freeze

  # The 1M, 3M, 1Y and All switch. A pick is remembered, like in the classic
  # period picker.
  def redesign_period_items(period)
    REDESIGN_PERIODS.map do |name, key|
      { text: t("redesign.period.#{name}"), href: url_for(period: key), active: period.key == key,
        data: { turbo_action: "replace" }, title: t("redesign.period.#{name}_long") }
    end
  end

  # "+$17,301 in the past month"
  def redesign_period_change(change, period)
    name = REDESIGN_PERIODS.key(period.key)
    t("redesign.period.change_#{name || "since"}_html", amount: redesign_change(change), date: redesign_date(period.start_date, :short))
  end

  def redesign_chart_points(series)
    series.map { |point| [ point.value.amount, "#{redesign_date(point.date, :short)}, #{whole_money(point.value)}" ] }
  end

  ACCOUNT_TYPE_TILES = {
    "depository" => [ "banknote", "green" ], "investment" => [ "trending-up", "blue" ], "property" => [ "house", "indigo" ],
    "vehicle" => [ "car", "teal" ], "crypto" => [ "bitcoin", "orange" ], "loan" => [ "landmark", "violet" ],
    "credit_card" => [ "credit-card", "pink" ]
  }.freeze

  def account_type_tile(key)
    icon, tone = ACCOUNT_TYPE_TILES.fetch(key.to_s, [ "package", "slate" ])
    Redesign::IconTile.new(icon: icon, tone: tone)
  end

  # The rule that already files this name under this category, if there is one.
  def redesign_category_rule(name, category)
    Current.family.rules.where(resource_type: "transaction", active: true).includes(:conditions, :actions).find do |rule|
      rule.conditions.size == 1 && rule.actions.size == 1 &&
        rule.conditions.first.condition_type == "transaction_name" && rule.conditions.first.value == name &&
        rule.actions.first.action_type == "set_transaction_category" && rule.actions.first.value == category.id
    end
  end

  def redesign_entry_path(entry, **options)
    transfer = entry.entryable.transfer if entry.entryable.is_a?(Transaction)
    transfer ? transfer_path(transfer, **options) : entry_path(entry, **options)
  end

  # The transactions a category total is made of.
  def category_spending_path(category, period)
    transactions_path(q: { categories: [ category.filter_value ], start_date: period.start_date, end_date: period.end_date })
  end

  # "Today", "Yesterday", then the date in the family's own format.
  def redesign_day(date)
    return t("redesign.day.today") if date == Date.current
    return t("redesign.day.yesterday") if date == Date.yesterday

    redesign_date(date, :medium)
  end

  # :long is "Thursday, December 31", :medium "Thursday, Dec 31" and :short
  # "Dec 31". The year is added once it isn't this one.
  def redesign_date(date, format = :long)
    text = I18n.l(date, format: t("redesign.day.#{format}"))
    # A year on "Tuesday, January 5" next week would be noise.
    (date - Date.current).abs < 60 || date.year == Date.current.year ? text : "#{text}, #{date.year}"
  end
end
