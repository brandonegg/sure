# The dark card that opens each screen with the one figure it is about.
class Redesign::AnswerCard < RedesignComponent
  LONG_FIGURE = 9

  renders_one :note
  renders_one :action
  renders_one :plot

  def initialize(label:, figure:, stacked: false)
    @label = label
    @figure = figure
    @stacked = stacked
  end

  def figure_classes
    class_names("su-hero__figure su-figure-hero privacy-sensitive", "su-figure--long": @figure.to_s.length > LONG_FIGURE)
  end

  erb_template <<~ERB
    <section class="<%= class_names("su-hero", "flex-col flex-nowrap!": @stacked) %>">
      <div class="<%= class_names("su-hero__text", "flex-none!": @stacked, "justify-center": !action?) %>">
        <h2 class="su-hero__label su-strong"><%= @label %></h2>
        <p class="<%= figure_classes %>"><%= @figure %></p>
        <% if note? %><p class="su-hero__note"><%= note %></p><% end %>
        <% if action? %><div class="su-hero__end"><%= action %></div><% end %>
      </div>
      <% if plot? %>
        <div class="<%= class_names("su-hero__plot", "flex-none! w-full": @stacked) %>"><%= plot %></div>
      <% end %>
    </section>
  ERB
end
