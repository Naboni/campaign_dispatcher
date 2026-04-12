require "rails_helper"

RSpec.describe Campaign, type: :model do
  describe "associations" do
    it { is_expected.to have_many(:recipients).dependent(:destroy) }
    it { is_expected.to accept_nested_attributes_for(:recipients).allow_destroy(false) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:status).with_values(pending: 0, processing: 1, completed: 2) }
  end

  describe "defaults" do
    it "starts with pending status" do
      campaign = create(:campaign)
      expect(campaign).to be_pending
    end
  end

  describe "dependent destroy" do
    it "destroys recipients when campaign is destroyed" do
      campaign = create(:campaign, :with_recipients, recipient_count: 3)
      expect { campaign.destroy }.to change(Recipient, :count).by(-3)
    end
  end
end
