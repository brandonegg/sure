# A transaction in a list. The category icon stands in for the merchant logo
# and the category pill of the classic row.
class Redesign::TransactionRow < RedesignComponent
  # `frame:` is where the details open. Only plain transactions have a panel
  # view; transfers, trades and balance updates always use the drawer.
  def initialize(entry:, show_account: true, selected: false, split: false, frame: "drawer", **opts)
    @entry = entry
    @show_account = show_account
    @selected = selected
    @split = split
    @frame = frame
    @opts = opts
  end

  def call
    row = Redesign::Row.new(
      name: @entry.name,
      detail: detail,
      href: helpers.redesign_entry_path(@entry),
      amount: helpers.redesign_amount(@entry),
      tone: ("su-pos" if income?),
      data: row_data.merge(@opts[:data] || {}),
      aria: { current: ("true" if @selected) },
      class: class_names("su-row--on": @selected, "opacity-60": @entry.excluded?),
      **@opts.except(:data)
    )
    render(row) do |slot|
      slot.with_lead { render(helpers.redesign_entry_tile(@entry)) }
    end
  end

  private
    def row_data
      return { turbo_frame: "drawer", turbo_prefetch: false } unless @frame == "redesign_panel" && transaction.is_a?(Transaction) && !transfer? && !@split

      { turbo_frame: @frame, turbo_prefetch: false, redesign_row: true, action: "click->redesign-list#open" }
    end

    def transaction
      @entry.entryable
    end

    def income?
      transaction.is_a?(Transaction) && @entry.amount.negative? && !transfer?
    end

    def transfer?
      transaction.is_a?(Transaction) && transaction.transfer?
    end

    def detail
      [
        (t("redesign.transactions.pending") if transaction.try(:pending?)),
        (t("redesign.transactions.excluded") if @entry.excluded?),
        (@split ? t("redesign.transactions.split_into") : helpers.redesign_entry_kind(@entry)),
        (@entry.account.name if @show_account)
      ].compact_blank.join(" · ")
    end
end
