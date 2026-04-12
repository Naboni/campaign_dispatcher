require "rails_helper"

RSpec.describe "Campaign dispatch flow", type: :system do
  include ActiveJob::TestHelper

  before do
    driven_by :rack_test
  end

  it "creates a campaign with recipients and dispatches it" do
    visit new_campaign_path

    fill_in "Title", with: "Q2 Customer Feedback"
    fill_in "recipients_text", with: "Alice Smith, alice@example.com\nBob Jones, bob@example.com\nCharlie Brown, charlie@example.com"
    click_button "Create Campaign"

    expect(page).to have_content("Campaign created successfully.")
    expect(page).to have_content("Q2 Customer Feedback")
    expect(page).to have_content("Pending")
    expect(page).to have_content("Alice Smith")
    expect(page).to have_content("Bob Jones")
    expect(page).to have_content("Charlie Brown")
    expect(page).to have_content("alice@example.com")

    within("table") do
      expect(page).to have_content("Queued", count: 3)
    end

    expect(page).to have_content("0 / 3")
  end

  it "shows the campaign index with campaigns" do
    create(:campaign, title: "Spring Campaign", created_at: 1.day.ago)
    create(:campaign, :processing, title: "Active Campaign")

    visit campaigns_path

    expect(page).to have_content("Spring Campaign")
    expect(page).to have_content("Active Campaign")
    expect(page).to have_content("Pending")
    expect(page).to have_content("Processing")
  end

  it "dispatches a campaign and updates statuses" do
    allow_any_instance_of(DispatchCampaignJob).to receive(:sleep)
    allow_any_instance_of(DispatchCampaignJob).to receive(:rand).and_return(0.5)
    allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)

    ActiveJob::Base.queue_adapter = :inline

    campaign = create(:campaign, :with_recipients, recipient_count: 3)
    visit campaign_path(campaign)

    expect(page).to have_content("Pending")

    click_button "Dispatch"

    expect(page).to have_content("Campaign dispatch started.")

    visit campaign_path(campaign)

    expect(page).to have_content("Completed")
    within("table") do
      expect(page).to have_content("Sent", count: 3)
    end
    expect(page).to have_content("3 / 3")
  end

  it "prevents double-dispatch of a campaign" do
    campaign = create(:campaign, :processing, :with_recipients)
    visit campaign_path(campaign)

    expect(page).not_to have_button("Dispatch")
  end

  it "shows validation errors for missing title" do
    visit new_campaign_path
    click_button "Create Campaign"

    expect(page).to have_content("Title can't be blank")
  end

  it "navigates between index and campaign details" do
    campaign = create(:campaign, :with_recipients, title: "Navigation Test", recipient_count: 2)

    visit campaigns_path
    click_link "Navigation Test"

    expect(page).to have_content("Navigation Test")
    expect(page).to have_content("2 recipients".split(" ").first)

    find("a[href='#{campaigns_path}']", match: :first).click
    expect(page).to have_current_path(campaigns_path)
  end
end
