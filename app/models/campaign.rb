class Campaign < ApplicationRecord
  has_many :recipients, dependent: :destroy

  enum :status, { pending: 0, processing: 1, completed: 2 }

  validates :title, presence: true
end
