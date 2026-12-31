class Redesign::IconButton < RedesignComponent
  def initialize(icon:, label:, href: nil, fill: false, disabled: false, **opts)
    @icon = icon
    @label = label
    @href = href unless disabled
    @fill = fill
    @disabled = disabled
    @opts = opts
  end

  def call
    options = with_class([ "su-iconbtn", ("su-iconbtn--fill" if @fill), ("opacity-40 cursor-default" if @disabled) ], @opts)
    options[:aria] = { label: @label }.merge(options[:aria] || {})
    @href ? link_to(glyph(@icon), @href, **options) : content_tag(:button, glyph(@icon), type: "button", disabled: @disabled, **options)
  end
end
