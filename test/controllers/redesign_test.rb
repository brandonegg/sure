require "test_helper"
require_relative "../support/redesign_test_helper"

# Every redesigned page, and the classic pages it falls back to.
class RedesignTest < ActionDispatch::IntegrationTest
  include EntriesTestHelper
  include RedesignTestHelper

  setup do
    sign_in @user = users(:family_admin)
    use_redesign(@user)
    @family = @user.family
    @entry = entries(:transaction)
  end

  test "classic users get the classic templates and no redesign styles" do
    @user.update!(preferences: @user.preferences.merge("design" => "classic"))

    [ root_path, transactions_path, accounts_path, reports_path, account_path(accounts(:depository)) ].each do |path|
      get path
      assert_response :ok
      assert_select "html[data-design=redesign]", count: 0
      assert_select "link[rel=stylesheet][href*=redesign]", count: 0
      assert_select ".su-page", count: 0
    end
  end

  test "home leads with the money left this month" do
    get root_path

    assert_response :ok
    assert_select "html[data-design=redesign]"
    assert_select "link[rel=stylesheet][href*=redesign]"
    assert_select ".su-hero .su-hero__figure", count: 1
    assert_select "nav a[aria-current=page]", text: "Home"
  end

  test "home does not create a budget" do
    @family.budgets.destroy_all

    assert_no_difference("Budget.count") { get root_path }
    assert_select ".su-hero", text: /Set a budget/
  end

  test "home invites a family without accounts to add one" do
    sign_in user = users(:empty)
    use_redesign(user)

    get root_path

    assert_response :ok
    assert_select ".su-empty", text: /Add your first account/
  end

  test "the detailed dashboard stays available inside the new shell" do
    get root_path(view: "detailed")

    assert_response :ok
    assert_select "html[data-design=redesign]"
    assert_select ".su-hero", count: 0
  end

  test "intro users keep the classic shell" do
    user = users(:intro_user)
    use_redesign(user)

    assert_not user.redesigned_ui?
  end

  test "transactions are grouped by day with the first one opened beside them" do
    get transactions_path

    assert_response :ok
    assert_select ".su-day"
    assert_select "a[data-redesign-row][aria-current=true]", count: 1
    assert_select "turbo-frame#redesign_panel[data-first]"
  end

  test "searching transactions without a match says so" do
    get transactions_path(q: { search: "no such thing" })

    assert_response :ok
    assert_select ".su-empty", text: /Nothing matches/
    assert_select "input[name='q[search]'][value='no such thing']"
  end

  test "money in filters to income and can be switched off" do
    get transactions_path(q: { types: [ "income" ] })

    assert_select "a.su-chip[aria-pressed=true]", text: "Money in", count: 1
  end

  test "the classic table keeps its view while searching" do
    get transactions_path(view: "table")

    assert_response :ok
    assert_select ".su-search", count: 0
    assert_select "form#transactions-search input[name=view][value=table]"
  end

  test "a transaction opens in the panel, in a dialog, and in full" do
    get transaction_path(@entry), headers: { "Turbo-Frame" => "redesign_panel" }
    assert_response :ok
    assert_select "turbo-frame#redesign_panel h2", text: @entry.name

    get transaction_path(@entry), headers: { "Turbo-Frame" => "drawer" }
    assert_select "dialog[data-sheet] h2", text: @entry.name

    get transaction_path(@entry, view: "full"), headers: { "Turbo-Frame" => "drawer" }
    assert_response :ok
    assert_select "dialog[data-sheet]", count: 0
  end

  test "the panel offers no edits to someone who can only read the account" do
    sign_in member = users(:family_member)
    use_redesign(member)
    @entry.account.account_shares.where(user: member).destroy_all
    @entry.account.share_with!(member, permission: "read_only")

    get transaction_path(@entry), headers: { "Turbo-Frame" => "redesign_panel" }

    assert_response :ok
    assert_select "form", count: 0
  end

  test "always use turns into an edit link once the rule exists" do
    category = categories(:food_and_drink)
    @entry.transaction.update!(category: category)

    get transaction_path(@entry), headers: { "Turbo-Frame" => "redesign_panel" }
    assert_select "form[action='#{rules_path}'] button[role=switch]"

    rule = @family.rules.create!(
      resource_type: "transaction", active: true, name: @entry.name,
      conditions: [ Rule::Condition.new(condition_type: "transaction_name", operator: "like", value: @entry.name) ],
      actions: [ Rule::Action.new(action_type: "set_transaction_category", value: category.id) ]
    )

    get transaction_path(@entry), headers: { "Turbo-Frame" => "redesign_panel" }
    assert_select "form[action='#{rules_path}']", count: 0
    assert_select "a[href='#{edit_rule_path(rule)}']"
  end

  test "the add form sends every field the classic form sends" do
    names = ->(doc) { doc.css("form[action='#{transactions_path}'] [name]").map { |field| field["name"] }.uniq.sort }

    get new_transaction_path
    redesigned = names.call(Nokogiri::HTML5(response.body))
    @user.update!(preferences: @user.preferences.merge("design" => "classic"))
    get new_transaction_path

    assert_equal names.call(Nokogiri::HTML5(response.body)), redesigned
  end

  test "the transfer form sends every field the classic form sends" do
    names = ->(doc) { doc.css("form[action='#{transfers_path}'] [name]").map { |field| field["name"] }.uniq.sort }

    get new_transfer_path
    redesigned = names.call(Nokogiri::HTML5(response.body))
    @user.update!(preferences: @user.preferences.merge("design" => "classic"))
    get new_transfer_path

    assert_equal names.call(Nokogiri::HTML5(response.body)), redesigned
  end

  test "review asks about one group and suggests what the name usually gets" do
    account = accounts(:depository)
    category = categories(:food_and_drink)
    create_transaction(account: account, name: "Corner Deli", amount: 12, category: category, date: 3.days.ago.to_date)
    2.times { create_transaction(account: account, name: "Corner Deli", amount: 9) }
    @family.entries.uncategorized_transactions.where.not(name: "Corner Deli").each { |entry| entry.transaction.update!(category: category) }

    get transactions_categorize_path

    assert_response :ok
    assert_select "h1", text: "Corner Deli"
    assert_select "#review-form input[name='entry_ids[]']", count: 2
    assert_select ".su-option", text: /#{category.name}\s+Suggested/
  end

  test "review ends on a page of its own" do
    @family.entries.uncategorized_transactions.each { |entry| entry.transaction.update!(category: categories(:food_and_drink)) }

    get transactions_categorize_path

    assert_response :ok
    assert_select ".su-empty", text: /all caught up/
  end

  test "review says what was skipped" do
    create_transaction(account: accounts(:depository), name: "Mystery")

    get transactions_categorize_path(position: 100)

    assert_response :ok
    assert_select ".su-empty", text: /still need/
  end

  test "budget shows what is left, and offers to set one up when there is none" do
    get budget_path(Budget.date_to_param(Date.current))
    assert_response :ok
    assert_select ".su-hero .su-meter"

    @family.budgets.destroy_all
    get budget_path(Budget.date_to_param(Date.current))
    assert_response :ok
    assert_select ".su-hero .su-meter", count: 0
    assert_select ".su-empty a", text: /Set a budget|Start fresh/
  end

  test "accounts shows an overview, with connections under settings" do
    get accounts_path
    assert_response :ok
    assert_select "h2", text: "What you own"
    assert_select ".su-group a[href='#{account_path(accounts(:depository))}']"

    get accounts_path(manage: 1)
    assert_response :ok
    assert_select "#manual-accounts"
    assert_select "a[aria-current=page][href='#{accounts_path(manage: 1)}']"
  end

  test "every account type has a redesigned page" do
    @family.accounts.visible.each do |account|
      get account_path(account)

      assert_response :ok, account.accountable_type
      assert_select ".su-page h1", text: account.name
      assert_select "[data-testid=account-menu]"
    end
  end

  test "the detailed account page and its frames stay classic" do
    account = accounts(:depository)

    get account_path(account, view: "detailed")
    assert_response :ok
    assert_select ".su-page", count: 0
    assert_select "#entries-search"

    get account_path(account), headers: { "Turbo-Frame" => ActionView::RecordIdentifier.dom_id(account, "entries") }
    assert_response :ok
    assert_select "#entries-search"
  end

  test "reports show one month, and filters open the detailed report" do
    get reports_path
    assert_response :ok
    assert_select ".su-hero .su-meter", count: 2
    assert_select ".su-bars__m", count: 6

    [ { view: "detailed" }, { period_type: "quarterly" }, { filter_tag_ids: [ tags(:one).id ] } ].each do |query|
      get reports_path(query)
      assert_response :ok
      assert_select ".su-hero", count: 0
      assert_select "[data-testid=report-built-at]"
    end
  end

  test "appearance switches the design and ignores unknown ones" do
    patch settings_appearance_path, params: { user: { design: "classic" } }
    assert_equal "classic", @user.reload.design

    patch settings_appearance_path, params: { user: { design: "neon" } }
    assert_equal "classic", @user.reload.design

    patch settings_appearance_path, params: { user: { design: "redesign" } }
    assert @user.reload.redesigned_ui?
  end
end
