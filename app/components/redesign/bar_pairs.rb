# Money in and money out side by side for each month.
class Redesign::BarPairs < RedesignComponent
  Month = Data.define(:label, :income, :expense, :income_text, :expense_text, :current)

  def initialize(months:, label:)
    @months = months
    @label = label
    @top = months.flat_map { |month| [ month.income, month.expense ] }.max.to_f
  end

  def height_for(amount)
    return 0 if @top.zero? || !amount.positive?

    [ (amount.to_f / @top * 100).round(1), 1 ].max
  end

  erb_template <<~ERB
    <div class="su-bars su-caption privacy-sensitive" role="img" aria-label="<%= @label %>">
      <% @months.each do |month| %>
        <div class="su-bars__m" title="<%= [ month.label, month.income_text, month.expense_text ].join(" · ") %>">
          <div class="su-bars__p"><i style="height: <%= height_for(month.income) %>%"></i><i style="height: <%= height_for(month.expense) %>%"></i></div>
          <span class="<%= "font-semibold text-primary" if month.current %>"><%= month.label %></span>
        </div>
      <% end %>
    </div>
  ERB
end
