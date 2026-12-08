# frozen_string_literal: true

class CoachesController < ApplicationController
  def index
    authorize :coach, :index?

    @coaches_posts = Coach::Post.includes(:user).with_rich_text_content.order(created_at: :desc)
  end
end
