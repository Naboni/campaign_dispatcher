FactoryBot.define do
  factory :recipient do
    campaign { nil }
    name { "MyString" }
    email { "MyString" }
    status { 1 }
  end
end
