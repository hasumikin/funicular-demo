class Comment < ApplicationRecord
  belongs_to :post
  belongs_to :user

  validates :body, presence: true
  # A custom validation has no client-side counterpart (Funicular::Schema
  # derives only the standard validators), so this one is always the
  # server's verdict: it comes back as a 422 with { errors: ... } and
  # lands on the client-side record's errors all the same.
  validate :not_shouting

  private

  def not_shouting
    return if body.blank?
    errors.add(:body, "must not be all caps") if body == body.upcase && body.match?(/[A-Z]/)
  end
end
