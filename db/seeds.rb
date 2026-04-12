puts "Seeding campaigns..."

campaign = Campaign.find_or_create_by!(title: "Q2 Customer Feedback") do |c|
  c.status = :pending
end

recipients = [
  { name: "Alice Johnson", email: "alice@example.com" },
  { name: "Bob Williams", email: "bob@example.com" },
  { name: "Charlie Davis", email: "charlie@example.com" },
  { name: "Diana Martinez", email: "diana@example.com" },
  { name: "Edward Brown", email: "edward@example.com" }
]

recipients.each do |attrs|
  campaign.recipients.find_or_create_by!(email: attrs[:email]) do |r|
    r.name = attrs[:name]
  end
end

puts "Created campaign '#{campaign.title}' with #{campaign.recipients.count} recipients."
