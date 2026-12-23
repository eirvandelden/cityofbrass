module Billing
  class SubscriptionMailer < ApplicationMailer

    #: (untyped) -> void
    def subscription_payment_failed(user)
      @user = user
      @url = "https://#{ENV['DEFAULT_BASE_URL']}/billing"

      mail(to: @user.email, subject: "City of Brass subscription payment failed.")
    end

  end
end
