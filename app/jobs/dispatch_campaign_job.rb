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
    end

    campaign.completed!
  end
end
