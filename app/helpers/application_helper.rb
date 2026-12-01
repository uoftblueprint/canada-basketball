module ApplicationHelper
  def not_provided
    tag.span(t("shared.not_provided"), class: "text-base-300 italic")
  end
end
