FactoryBot.define do
  factory :recipient do
    campaign
    name { Faker::Name.name }
    email { Faker::Internet.email }
    status { :queued }

    trait :sent do
      status { :sent }
    end

    trait :failed do
      status { :failed }
    end
  end
end
