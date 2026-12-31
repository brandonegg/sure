class Redesign::Card < RedesignComponent
  renders_one :aside

  def initialize(title: nil, link: nil, **opts)
    @title = title
    @link = link
    @opts = opts
  end

  erb_template <<~ERB
    <%= tag.section(**with_class("su-card", @opts)) do %>
      <% if @title %>
        <div class="su-card__head">
          <h2 class="su-heading"><%= @title %></h2>
          <% if aside? %>
            <%= aside %>
          <% elsif @link %>
            <%= link_to @link[:text], @link[:href], class: "su-link su-caption" %>
          <% end %>
        </div>
      <% end %>
      <%= content %>
    <% end %>
  ERB
end
