# One line in a list: icon tile, name with a quieter second line, and a value
# on the right. A link when given `href:`.
class Redesign::Row < RedesignComponent
  renders_one :lead
  renders_one :extra
  renders_one :value

  def initialize(name:, detail: nil, href: nil, amount: nil, amount_detail: nil, tone: nil, **opts)
    @name = name
    @detail = detail
    @href = href
    @amount = amount
    @amount_detail = amount_detail
    @tone = tone
    @opts = opts
  end

  erb_template <<~ERB
    <%= content_tag(@href ? :a : :div, **with_class("su-row", @opts), href: @href) do %>
      <%= lead %>
      <span class="su-row__t">
        <span class="su-strong"><%= @name %></span>
        <% if @detail.present? %><span class="su-caption su-muted"><%= @detail %></span><% end %>
        <%= extra %>
      </span>
      <span class="su-row__a">
        <% if @amount %><span class="<%= class_names("su-strong privacy-sensitive", @tone) %>"><%= @amount %></span><% end %>
        <% if @amount_detail %><span class="su-caption su-muted"><%= @amount_detail %></span><% end %>
        <%= value %>
      </span>
    <% end %>
  ERB
end
