# A pill action. Renders a link when given `href:`, otherwise a button.
class Redesign::Button < RedesignComponent
  VARIANTS = %i[primary quiet text hero].freeze

  def initialize(text: nil, variant: :primary, href: nil, icon: nil, block: false, large: false, type: "button", **opts)
    raise ArgumentError, "Unknown variant: #{variant}" unless VARIANTS.include?(variant)

    @text = text
    @href = href
    @icon = icon
    @type = type
    @opts = opts
    @classes = [ "su-btn su-btn--#{variant}", ("su-btn--block" if block), ("su-btn--large" if large) ]
  end

  def call
    body = safe_join([ (glyph(@icon) if @icon), @text || content ].compact)
    options = with_class(@classes, @opts)
    @href ? link_to(body, @href, **options) : content_tag(:button, body, type: @type, **options)
  end
end
