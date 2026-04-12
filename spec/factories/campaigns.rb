FactoryBot.define do
  factory :campaign do
    title { Faker::Marketing.buzzwords.capitalize }
    status { :pending }

    trait :with_recipients do
      transient do
        recipient_count { 5 }
      end

      after(:create) do |campaign, evaluator|
        create_list(:recipient, evaluator.recipient_count, campaign: campaign)
      end
    end

    trait :processing do
      status { :processing }
    end

    trait :completed do
      status { :completed }
    end
  end
end
