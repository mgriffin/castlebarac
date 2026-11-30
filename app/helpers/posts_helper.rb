# frozen_string_literal: true

module PostsHelper
  # How many comments a post has, for those who can see comments
  def news_comment_count(post)
    pluralize(post.comments.size, "comment") if post.comments.any? && policy(post.comments).index?
  end
end
