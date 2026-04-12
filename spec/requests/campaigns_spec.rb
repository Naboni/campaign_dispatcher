require "rails_helper"

RSpec.describe "Campaigns", type: :request do
  describe "GET /campaigns" do
    it "returns a successful response" do
      get campaigns_path
      expect(response).to have_http_status(:ok)
    end

    it "displays existing campaigns" do
      create(:campaign, title: "Spring Outreach")
      get campaigns_path
      expect(response.body).to include("Spring Outreach")
    end
  end

  describe "GET /campaigns/new" do
    it "returns a successful response" do
      get new_campaign_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /campaigns" do
    context "with valid parameters" do
      let(:valid_params) do
        {
          campaign: { title: "Q2 Feedback" },
          recipients_text: "Jane Doe, jane@example.com\nJohn Smith, john@example.com"
        }
      end

      it "creates a new campaign" do
        expect { post campaigns_path, params: valid_params }
          .to change(Campaign, :count).by(1)
      end

      it "creates associated recipients" do
        expect { post campaigns_path, params: valid_params }
          .to change(Recipient, :count).by(2)
      end

      it "redirects to the campaign show page" do
        post campaigns_path, params: valid_params
        expect(response).to redirect_to(Campaign.last)
      end

      it "sets a success flash notice" do
        post campaigns_path, params: valid_params
        follow_redirect!
        expect(response.body).to include("Campaign created successfully.")
      end

      it "assigns pending status by default" do
        post campaigns_path, params: valid_params
        expect(Campaign.last).to be_pending
      end

      it "assigns queued status to recipients" do
        post campaigns_path, params: valid_params
        expect(Campaign.last.recipients).to all(be_queued)
      end
    end

    context "with no recipients" do
      it "creates a campaign without recipients" do
        expect {
          post campaigns_path, params: { campaign: { title: "Empty Campaign" } }
        }.to change(Campaign, :count).by(1)
           .and change(Recipient, :count).by(0)
      end
    end

    context "with invalid parameters" do
      it "does not create a campaign without a title" do
        expect {
          post campaigns_path, params: { campaign: { title: "" } }
        }.not_to change(Campaign, :count)
      end

      it "returns unprocessable entity status" do
        post campaigns_path, params: { campaign: { title: "" } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "with malformed recipient lines" do
      it "skips blank lines" do
        params = {
          campaign: { title: "Test" },
          recipients_text: "Jane Doe, jane@example.com\n\n\nBob, bob@example.com"
        }
        post campaigns_path, params: params
        expect(Campaign.last.recipients.count).to eq(2)
      end
    end
  end

  describe "GET /campaigns/:id" do
    it "returns a successful response" do
      campaign = create(:campaign, :with_recipients, recipient_count: 3)
      get campaign_path(campaign)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /campaigns/:id/deliver" do
    let(:campaign) { create(:campaign, :with_recipients, recipient_count: 2) }

    before { ActiveJob::Base.queue_adapter = :test }

    it "transitions campaign to processing and enqueues the job" do
      expect {
        post deliver_campaign_path(campaign)
      }.to have_enqueued_job(DispatchCampaignJob).with(campaign.id)

      expect(campaign.reload).to be_processing
    end

    it "redirects with a success notice" do
      post deliver_campaign_path(campaign)
      expect(response).to redirect_to(campaign)
      follow_redirect!
      expect(response.body).to include("Campaign dispatch started.")
    end

    context "when campaign is already processing" do
      before { campaign.processing! }

      it "redirects with an alert" do
        post deliver_campaign_path(campaign)
        expect(response).to redirect_to(campaign)
        follow_redirect!
        expect(response.body).to include("Campaign has already been dispatched.")
      end
    end
  end
end
