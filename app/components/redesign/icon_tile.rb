# The rounded square that carries a category or account type icon.
class Redesign::IconTile < RedesignComponent
  TONES = %w[orange indigo teal pink blue violet green slate].freeze

  # Upper bound of each hue range, in degrees.
  HUE_TONES = [ [ 65, "orange" ], [ 165, "green" ], [ 188, "teal" ], [ 214, "blue" ], [ 246, "indigo" ], [ 292, "violet" ], [ 345, "pink" ], [ 360, "orange" ] ].freeze
  # Colours this close to grey have no hue worth showing.
  GREY_CHROMA = 24

  # Categories hold any hex colour. The tiles have eight fixed pairs that were
  # checked for contrast in both themes, so a category gets the nearest hue.
  def self.tone_for(hex)
    return "slate" unless hex.to_s.match?(/\A#\h{6}\z/)

    r, g, b = hex.delete("#").scan(/../).map(&:hex)
    max, min = [ r, g, b ].minmax.reverse
    chroma = max - min
    return "slate" if chroma < GREY_CHROMA

    hue = if max == r
      ((g - b).fdiv(chroma) % 6) * 60
    elsif max == g
      ((b - r).fdiv(chroma) + 2) * 60
    else
      ((r - g).fdiv(chroma) + 4) * 60
    end
    HUE_TONES.find { |limit, _| hue <= limit }.last
  end

  def self.for_category(category, size: nil)
    return new(icon: "circle-help", tone: "slate", size: size) if category.nil? || category.uncategorized?

    new(icon: category.lucide_icon, tone: tone_for(category.color), size: size)
  end

  def initialize(icon:, tone: "slate", size: nil)
    @icon = icon
    @tone = TONES.include?(tone.to_s) ? tone : "slate"
    @size = size
  end

  def call
    tag.span(glyph(@icon, size: @size == :lg ? "xl" : "md"),
      class: class_names("su-tile su-tile--#{@tone}", ("su-tile--#{@size}" if @size)))
  end
end
