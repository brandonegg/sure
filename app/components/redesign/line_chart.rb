# A smooth line with a soft fill, an optional dashed limit, and a tooltip that
# follows the pointer. `points` are [value, tooltip text] pairs.
class Redesign::LineChart < RedesignComponent
  WIDTH = 600.0
  HEIGHT = 200.0

  def initialize(points:, label:, height: 176, min: nil, max: nil, limit: nil, limit_label: nil, axis: nil, dot: true)
    @values = points.map { |value, _| value.to_f }
    @texts = points.map(&:last)
    @label = label
    @height = height
    @min = min&.to_f || @values.min
    @max = max&.to_f || @values.max
    @limit = limit&.to_f
    @limit_label = limit_label
    @axis = axis
    @dot = dot
  end

  def render?
    @values.size >= 2
  end

  def coordinates
    @coordinates ||= @values.each_with_index.map { |value, i| [ i.fdiv(@values.size - 1) * WIDTH, y_for(value) ] }
  end

  # Monotone cubic interpolation, so the curve never dips below or rises above
  # the values it passes through.
  def line_path
    @line_path ||= begin
      points = coordinates
      slopes = points.each_cons(2).map { |(x0, y0), (x1, y1)| (y1 - y0) / (x1 - x0) }
      tangents = [ slopes.first, *slopes.each_cons(2).map { |a, b| (a * b).positive? ? 2 * a * b / (a + b) : 0 }, slopes.last ]

      points.each_cons(2).with_index.inject("M#{pair(*points.first)}") do |path, (((x0, y0), (x1, y1)), i)|
        third = (x1 - x0) / 3
        path + "C#{pair(x0 + third, y0 + tangents[i] * third)},#{pair(x1 - third, y1 - tangents[i + 1] * third)},#{pair(x1, y1)}"
      end
    end
  end

  def area_path
    "#{line_path}L#{pair(WIDTH, HEIGHT)}L0,#{HEIGHT.to_i}Z"
  end

  def top_percent(value)
    (y_for(value) / HEIGHT * 100).round(1)
  end

  # Percentages, so the controller can place the tooltip at any size.
  def scrub_points
    @values.zip(@texts).map { |value, text| [ top_percent(value), text ] }
  end

  erb_template <<~ERB
    <div class="su-chart privacy-sensitive privacy-sensitive-interactive" style="height: <%= @height %>px"
         data-controller="redesign-chart"
         data-redesign-chart-points-value="<%= scrub_points.to_json %>"
         data-action="pointermove->redesign-chart#show pointerdown->redesign-chart#show pointerleave->redesign-chart#hide">
      <svg viewBox="0 0 <%= WIDTH.to_i %> <%= HEIGHT.to_i %>" preserveAspectRatio="none" role="img" aria-label="<%= @label %>">
        <path class="su-chart__area" d="<%= area_path %>"></path>
        <path class="su-chart__line" vector-effect="non-scaling-stroke" d="<%= line_path %>"></path>
      </svg>
      <% if @limit %>
        <div class="su-chart__limit" style="top: <%= top_percent(@limit) %>%"><span class="su-caption"><%= @limit_label %></span></div>
      <% end %>
      <% if @dot %><span class="su-chart__dot" style="left: 100%; top: <%= top_percent(@values.last) %>%"></span><% end %>
      <span class="su-chart__cur" data-redesign-chart-target="cursor" hidden></span>
      <span class="su-chart__tip su-caption su-strong" data-redesign-chart-target="tip" hidden></span>
    </div>
    <% if @axis %>
      <div class="su-axis su-caption"><% @axis.each do |text| %><span><%= text %></span><% end %></div>
    <% end %>
  ERB

  private
    def y_for(value)
      span = @max - @min
      # A flat series sits in the middle instead of dividing by zero.
      return HEIGHT / 2 if span.zero?

      HEIGHT - (value - @min) / span * HEIGHT
    end

    def pair(x, y)
      "#{x.round(1)},#{y.round(1)}"
    end
end
