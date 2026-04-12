class Recipient < ApplicationRecord
  belongs_to :campaign

  enum :status, { queued: 0, sent: 1, failed: 2 }

  validates :name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
end
