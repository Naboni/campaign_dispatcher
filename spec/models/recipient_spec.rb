require "rails_helper"

RSpec.describe Recipient, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:campaign) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }

    it "rejects invalid email formats" do
      recipient = build(:recipient, email: "not-an-email")
      expect(recipient).not_to be_valid
      expect(recipient.errors[:email]).to include("is invalid")
    end

    it "accepts valid email formats" do
      recipient = build(:recipient, email: "user@example.com")
      expect(recipient).to be_valid
    end
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values(queued: 0, sent: 1, failed: 2) }
  end

  describe "defaults" do
    it "starts with queued status" do
      recipient = create(:recipient)
      expect(recipient).to be_queued
    end
  end
end
