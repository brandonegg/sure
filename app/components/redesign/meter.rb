class Redesign::Meter < RedesignComponent
  def initialize(percent:, label:, over: false, fill: nil)
    @percent = percent.to_f.clamp(0, 100).round(1)
    @label = label
    @over = over
    @fill = fill
  end

  def call
    tag.span(tag.i(style: "width: #{@percent}%;#{" background: #{@fill};" if @fill}"),
      class: class_names("su-meter", "su-meter--over": @over), role: "img", aria: { label: @label })
  end
end
