# Month name between a back and a forward arrow. A missing link leaves the
# arrow in place but off, so the header doesn't move at either end. Content
# takes the place of the plain name.
class Redesign::MonthNav < RedesignComponent
  def initialize(name:, previous_href:, next_href:, compact: false)
    @name = name
    @previous_href = previous_href
    @next_href = next_href
    @compact = compact
  end

  erb_template <<~ERB
    <div class="flex items-center gap-1">
      <%= render Redesign::IconButton.new(icon: "chevron-left", label: t("redesign.month.previous"), href: @previous_href, disabled: @previous_href.nil?) %>
      <div class="<%= class_names("su-strong whitespace-nowrap", "max-lg:hidden": @compact) %>"><%= content || @name %></div>
      <%= render Redesign::IconButton.new(icon: "chevron-right", label: t("redesign.month.next"), href: @next_href, disabled: @next_href.nil?) %>
    </div>
  ERB
end
