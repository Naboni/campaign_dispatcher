class DispatchCampaignJob < ApplicationJob
  queue_as :default

  FAILURE_RATE = 0.1

  def perform(campaign_id)
    campaign = Campaign.find(campaign_id)
    return unless campaign.processing?

    campaign.recipients.queued.find_each do |recipient|
      sleep(rand(1..3))

      if rand < FAILURE_RATE
        recipient.failed!
      else
        recipient.sent!
      end

      broadcast_recipient(campaign, recipient)
      broadcast_progress(campaign)
    end

    campaign.completed!
    broadcast_progress(campaign)
    broadcast_status(campaign)
  end

  private

  def broadcast_recipient(campaign, recipient)
    Turbo::StreamsChannel.broadcast_replace_to(
      campaign,
      target: recipient,
      partial: "campaigns/recipient",
      locals: { recipient: recipient }
    )
  end

  def broadcast_progress(campaign)
    campaign.recipients.reload

    Turbo::StreamsChannel.broadcast_replace_to(
      campaign,
      target: "campaign_progress",
      partial: "campaigns/progress",
      locals: { campaign: campaign }
    )
  end

  def broadcast_status(campaign)
    Turbo::StreamsChannel.broadcast_replace_to(
      campaign,
      target: "campaign_status",
      partial: "campaigns/status",
      locals: { campaign: campaign }
    )
  end
end
