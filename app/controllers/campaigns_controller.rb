class CampaignsController < ApplicationController
  before_action :set_campaign, only: %i[show dispatch]

  def index
    @campaigns = Campaign.order(created_at: :desc)
  end

  def show
  end

  def new
    @campaign = Campaign.new
  end

  def create
    @campaign = Campaign.new(campaign_params)

    if @campaign.save
      redirect_to @campaign, notice: "Campaign created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def dispatch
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
    params.require(:campaign).permit(:title, recipients_attributes: %i[name email])
  end
end
