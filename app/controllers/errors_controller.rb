# frozen_string_literal: true

# Renders the page for an error, set as the exceptions app in
# config/application.rb. Rails gives the status as the path, e.g. "/404".
class ErrorsController < ApplicationController
  # Public pages
  skip_after_action :verify_authorized

  def show
    @status = request.path_info.delete_prefix("/").to_i
    @status = 500 unless @status.between?(400, 599)
    return head @status unless request.format.html?

    render @status == 404 ? "not_found" : "error", status: @status
  rescue StandardError
    # The layout needs the database, so this may be what's broken
    render file: Rails.public_path.join("500.html"), layout: false, status: @status
  end

  private

  def exception
    @exception ||= request.env["action_dispatch.exception"]
  end
  helper_method :exception
end
