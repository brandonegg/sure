require "application_system_test_case"
require_relative "../support/redesign_test_helper"

class RedesignTest < ApplicationSystemTestCase
  include EntriesTestHelper
  include RedesignTestHelper

  setup do
    @user = users(:family_admin)
    use_redesign(@user)
    @account = accounts(:depository)
    @family = @user.family
    @family.entries.where(entryable_type: "Transaction").destroy_all
    @coffee = create_transaction(account: @account, name: "Corner Deli", amount: 20, date: Date.current, category: categories(:food_and_drink))
    @lunch = create_transaction(account: @account, name: "Lunch", amount: 12, date: Date.yesterday)
    sign_in @user
  end

  test "editing a transaction in the panel updates the list and keeps the selection" do
    visit transactions_path
    click_link "Lunch"
    within "#redesign_panel" do
      assert_selector "h2", text: "Lunch"
      click_button "Food & Drink"
      assert_selector "button[aria-pressed=true]", text: "Food & Drink"
    end

    assert_selector "a[data-redesign-row][aria-current=true]", text: /Lunch\s+Food & Drink/
    assert_equal categories(:food_and_drink), @lunch.transaction.reload.category

    find("#redesign_panel input[name='entry[notes]']").set("With Sam").send_keys(:tab)
    assert_eventually { @lunch.reload.notes == "With Sam" }

    find("#redesign_panel button[aria-label=Close]").click
    assert_no_selector "#redesign_panel h2", visible: true
    click_link "Corner Deli"
    assert_selector "#redesign_panel h2", text: "Corner Deli"
  end

  test "on a phone a transaction opens in a sheet and the page follows once it closes" do
    page.driver.browser.manage.window.resize_to(500, 900)
    visit transactions_path
    click_link "Lunch"
    within "dialog[data-sheet]" do
      click_button "Food & Drink"
    end
    assert_selector "dialog[data-sheet] button[aria-pressed=true]", text: "Food & Drink"
    find("dialog[data-sheet] button[aria-label=Close]").click

    assert_no_selector "dialog[open]"
    assert_selector "a[data-redesign-row]", text: /Lunch\s+Food & Drink/
  end

  test "searching narrows the list and the panel follows" do
    visit transactions_path
    find(".su-search input").set("deli")

    assert_no_link "Lunch"
    assert_link "Corner Deli"
    assert_selector "#redesign_panel h2", text: "Corner Deli"
    assert_current_path(/deli/)
  end

  test "adding an expense with a category chip" do
    visit root_path
    click_link "Add", match: :first
    within "dialog[data-sheet]" do
      fill_in "Amount", with: "24.50"
      find("input[role=combobox]", match: :first).set("Bakery")
      find("[data-redesign-category-chips-target=chip]", text: "Food & Drink").click
      assert_selector "[data-redesign-category-chips-target=chip][aria-pressed=true]", text: "Food & Drink"
      find("select[name='entry[account_id]'], button[aria-haspopup=listbox]", text: /account/i, match: :first).click
      find("[role=option]", text: @account.name, match: :first).click
      click_button "Save"
    end

    assert_no_selector "dialog[open]"
    entry = @family.entries.find_by!(name: "Bakery")
    assert_equal 24.5, entry.amount
    assert_equal categories(:food_and_drink), entry.transaction.category
  end

  test "reviewing, then taking the answer back" do
    visit transactions_categorize_path
    assert_selector "h1", text: "Lunch"
    assert_text "1 of 1"

    find(".su-option", text: "Food & Drink").click
    assert_text "You're all caught up"
    assert_text "Saved to Food & Drink"

    click_button "Undo"
    assert_selector "h1", text: "Lunch"
    assert_nil @lunch.transaction.reload.category
  end

  test "switching to the classic design and back" do
    visit settings_appearance_path
    choose "Classic"
    assert_no_selector "html[data-design=redesign]"
    choose "New"
    assert_selector "html[data-design=redesign]"
  end

  private
    def assert_eventually
      Timeout.timeout(Capybara.default_max_wait_time) { sleep 0.05 until yield }
      assert true
    end
end
