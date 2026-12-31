class Redesign::PageHeader < RedesignComponent
  renders_one :actions

  def initialize(title:, eyebrow: nil)
    @title = title
    @eyebrow = eyebrow
  end

  erb_template <<~ERB
    <header class="su-head">
      <div class="min-w-0">
        <% if @eyebrow %><p class="su-muted max-lg:text-xs"><%= @eyebrow %></p><% end %>
        <h1 class="su-title"><%= @title %></h1>
      </div>
      <% if actions? %><div class="su-head__act"><%= actions %></div><% end %>
    </header>
  ERB
end
