# Base for the redesigned UI's components. Their styles are the `su-*` classes
# in app/assets/stylesheets/redesign.css.
class RedesignComponent < ApplicationComponent
  private
    # Icons take their colour from the shape around them.
    def glyph(name, size: "md", **opts)
      helpers.icon(name, size: size, color: "current", **opts)
    end

    def with_class(base, opts)
      opts.merge(class: class_names(base, opts[:class]))
    end
end
