# A row of choices where one is on. Items are hashes with :text, :href and
# :active, plus any link options.
class Redesign::Segmented < RedesignComponent
  def initialize(items:, label:)
    @items = items
    @label = label
  end

  erb_template <<~ERB
    <div class="su-seg su-caption" role="group" aria-label="<%= @label %>">
      <% @items.each do |item| %>
        <%= link_to item[:text], item[:href], aria: { current: ("true" if item[:active]) }, **item.except(:text, :href, :active) %>
      <% end %>
    </div>
  ERB
end
