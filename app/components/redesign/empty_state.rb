class Redesign::EmptyState < RedesignComponent
  renders_one :action

  def initialize(icon:, title:, text: nil, tone: "slate")
    @icon = icon
    @title = title
    @text = text
    @tone = tone
  end

  erb_template <<~ERB
    <div class="su-empty">
      <%= render Redesign::IconTile.new(icon: @icon, tone: @tone, size: :lg) %>
      <h2 class="su-heading"><%= @title %></h2>
      <% if @text %><p class="su-muted"><%= @text %></p><% end %>
      <%= action %>
    </div>
  ERB
end
