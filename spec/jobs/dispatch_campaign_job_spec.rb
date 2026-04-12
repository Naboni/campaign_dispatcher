require "rails_helper"

RSpec.describe DispatchCampaignJob, type: :job do
  let(:campaign) { create(:campaign, :with_recipients, recipient_count: 5) }

  before do
    allow_any_instance_of(described_class).to receive(:sleep)
    allow(Turbo::StreamsChannel).to receive(:broadcast_replace_to)
  end

  describe "#perform" do
    context "when campaign is processing" do
      before { campaign.processing! }

      it "updates all recipients to sent or failed" do
        described_class.new.perform(campaign.id)

        campaign.recipients.reload.each do |recipient|
          expect(recipient.status).to be_in(%w[sent failed])
        end
      end

      it "marks the campaign as completed" do
        described_class.new.perform(campaign.id)
        expect(campaign.reload).to be_completed
      end

      it "processes only queued recipients" do
        campaign.recipients.first.sent!
        campaign.recipients.second.failed!
        remaining = campaign.recipients.queued.count

        described_class.new.perform(campaign.id)

        expect(campaign.recipients.queued.count).to eq(0)
        expect(campaign.recipients.sent.count + campaign.recipients.failed.count).to eq(5)
      end

      it "broadcasts a Turbo Stream update for each recipient" do
        described_class.new.perform(campaign.id)

        campaign.recipients.each do |recipient|
          expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
            campaign,
            target: recipient,
            partial: "campaigns/recipient",
            locals: { recipient: recipient }
          )
        end
      end

      it "broadcasts progress after each recipient plus a final update" do
        described_class.new.perform(campaign.id)

        expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
          campaign,
          target: "campaign_progress",
          partial: "campaigns/progress",
          locals: { campaign: campaign }
        ).exactly(6).times
      end

      it "broadcasts campaign status when completed" do
        described_class.new.perform(campaign.id)

        expect(Turbo::StreamsChannel).to have_received(:broadcast_replace_to).with(
          campaign,
          target: "campaign_status",
          partial: "campaigns/status",
          locals: { campaign: campaign }
        ).once
      end
    end

    context "when campaign is not processing" do
      it "does nothing for a pending campaign" do
        described_class.new.perform(campaign.id)

        expect(campaign.reload).to be_pending
        expect(campaign.recipients.queued.count).to eq(5)
      end

      it "does nothing for a completed campaign" do
        campaign.update!(status: :completed)
        described_class.new.perform(campaign.id)

        expect(campaign.recipients.queued.count).to eq(5)
      end
    end

    context "with deterministic failure rate" do
      before { campaign.processing! }

      it "marks recipients as sent when rand is above failure rate" do
        allow_any_instance_of(described_class).to receive(:rand).and_return(0.5)

        described_class.new.perform(campaign.id)

        expect(campaign.recipients.reload).to all(be_sent)
      end

      it "marks recipients as failed when rand is below failure rate" do
        allow_any_instance_of(described_class).to receive(:rand).and_return(0.05)

        described_class.new.perform(campaign.id)

        expect(campaign.recipients.reload).to all(be_failed)
      end
    end
  end

  describe "queue" do
    it "is enqueued in the default queue" do
      expect(described_class.new.queue_name).to eq("default")
    end
  end
end
