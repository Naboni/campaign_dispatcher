class CampaignsController < ApplicationController
  before_action :set_campaign, only: %i[show deliver]

  def index
    @campaigns = Campaign.includes(:recipients).order(created_at: :desc)
  end

  def show
  end

  def new
    @campaign = Campaign.new
  end

  def create
    @campaign = Campaign.new(campaign_params)
    build_recipients_from_text

    if @campaign.save
      redirect_to @campaign, notice: "Campaign created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def deliver
    if @campaign.pending?
      @campaign.processing!
      DispatchCampaignJob.perform_later(@campaign.id)
      redirect_to @campaign, notice: "Campaign dispatch started."
    else
      redirect_to @campaign, alert: "Campaign has already been dispatched."
    end
  end

  private

  def set_campaign
    @campaign = Campaign.find(params[:id])
  end

  def campaign_params
    params.require(:campaign).permit(:title)
  end

  def build_recipients_from_text
    text = params[:recipients_text].to_s.strip
    return if text.blank?

    text.each_line do |line|
      line = line.strip
      next if line.blank?

      name, email = line.split(",", 2).map(&:strip)
      @campaign.recipients.build(name: name, email: email) if name.present?
    end
  end
end
