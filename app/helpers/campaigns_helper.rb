module CampaignsHelper
  CAMPAIGN_STATUS_STYLES = {
    "pending" => "bg-gray-100 text-gray-700",
    "processing" => "bg-blue-100 text-blue-700",
    "completed" => "bg-green-100 text-green-700"
  }.freeze

  RECIPIENT_STATUS_STYLES = {
    "queued" => "bg-gray-100 text-gray-600",
    "sent" => "bg-green-100 text-green-700",
    "failed" => "bg-red-100 text-red-700"
  }.freeze

  def campaign_status_badge(status)
    tag.span status.capitalize,
      class: "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium #{CAMPAIGN_STATUS_STYLES[status]}"
  end

  def recipient_status_badge(status)
    tag.span status.capitalize,
      class: "inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-medium #{RECIPIENT_STATUS_STYLES[status]}"
  end
end
