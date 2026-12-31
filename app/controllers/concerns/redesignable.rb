# Serves the redesigned templates to people who use the redesign. Rails looks
# for `<template>.html+redesign.erb` first and falls back to the classic
# template, so a page without a redesigned template keeps working unchanged.
module Redesignable
  extend ActiveSupport::Concern

  included do
    before_action :set_design_variant
  end

  private
    def set_design_variant
      request.variant = :redesign if Current.user&.redesigned_ui?
    end
end
