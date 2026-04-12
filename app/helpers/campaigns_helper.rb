module CampaignsHelper
  CAMPAIGN_STATUS_STYLES = {
    "pending" => "border border-amber-700/40 bg-amber-900/20 text-amber-400",
    "processing" => "border border-violet-700/40 bg-violet-900/20 text-violet-400",
    "completed" => "border border-green-700/40 bg-green-900/20 text-green-400"
  }.freeze

  RECIPIENT_STATUS_STYLES = {
    "queued" => "text-gray-500",
    "sent" => "text-green-400",
    "failed" => "text-red-400"
  }.freeze

  def campaign_status_badge(status)
    tag.span status.capitalize,
      class: "inline-flex items-center rounded-md px-2 py-0.5 text-xs font-medium #{CAMPAIGN_STATUS_STYLES[status]}"
  end

  def recipient_status_badge(status)
    tag.span status.capitalize,
      class: "text-xs font-medium #{RECIPIENT_STATUS_STYLES[status]}"
  end
end
