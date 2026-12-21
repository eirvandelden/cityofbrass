class User < ApplicationRecord
  include Authenticatable

  attr_accessor :current_password #: untyped

  STATUS_OPTIONS  = [ "active", "alpha", "beta", "trial", "free", "vip", "locked", "canceled" ]
  ACTIVE_STATUS   = [ "active", "alpha", "beta", "trial", "free", "vip" ]
  VIP_STATUS      = [ "alpha", "beta", "vip", "locked" ] # <=== billing exempt

  scope :active, -> { where(status: ACTIVE_STATUS) }
  scope :order_email, -> { order(:email) }
  scope :order_status, -> { order(:status) }

  has_one :subscription, class_name: "Billing::Subscription"
  has_one :resident

  validates :email, presence: true, uniqueness: true, format: { with: /\A([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})\z/i }
  validates :password, presence: true, on: :create
  validates :password_confirmation, presence: true, on: :create

  after_validation :set_status, on: :create

  validates :status, presence: true
  validates :locale, presence: true, inclusion: { in: %w[en nl it] }

  #: () -> untyped
  def active?
    return false unless status.present?
    ACTIVE_STATUS.include? status
  end

  #: (untyped) -> untyped
  def update_account(attributes)
    attributes = attributes.to_h.with_indifferent_access

    if current_password_required_for?(attributes)
      update_with_current_password(attributes)
    else
      update(attributes.except(:password, :password_confirmation, :current_password))
    end
  end

  #: () -> untyped
  def is_free?
    status == "free"
  end

  #: () -> untyped
  def is_not_free?
    status != "free"
  end

  #: () -> untyped
  def inactive?
    return true unless status.present?
    return true unless ACTIVE_STATUS.include? status
    false
  end

  #: () -> untyped
  def has_vip_status?
    return false unless status.present?
    VIP_STATUS.include? status
  end

  #: () -> untyped
  def stripe_customer
    begin
      if stripe_customer_token.present?
        Stripe::Customer.retrieve(self.stripe_customer_token)
      else
        customer = Stripe::Customer.create(email: self.email)
        self.stripe_customer_token = customer.id
        save!
        customer
      end
    rescue Stripe::StripeError => e
      logger.error "Stripe error while creating customer: #{e.message}"
      errors.add :base, "There was a problem with your credit card."
      nil
    end
  end

  #: (untyped) -> untyped
  def self.search(search)
    joins("LEFT JOIN residents ON residents.user_id = users.id").where("email like ? or residents.name like ?", "%#{search}%", "%#{search}%")
  end

  #: () -> untyped
  def make_active
    unless self.has_vip_status?
      self.status = "active"
      save!
    end
  end

  #: () -> untyped
  def self.trial_expiration_warning
    trials = User.select("id, email").where([ "status = ? AND created_at > ? AND created_at < ?", :trial, 28.days.ago, 27.days.ago ])

    trials.each do |user|
        UserMailer.user_trial_warning(user).deliver_later
    end

    puts "Emailing #{trials.size} trial(s) about to expire."
  end

  #: () -> untyped
  def self.cancel_trials
    trials = User.select("id, email").where([ "status = ? AND created_at < ?", :trial, 30.days.ago ])

    trials.each do |user|
        UserMailer.user_trial_end(user).deliver_later
    end

    puts "Canceling #{trials.size} expired trial(s)."
    User.where([ "status = ? AND created_at < ?", :trial, 30.days.ago ]).update_all(status: "canceled")
  end

  #: () -> untyped
  def trial_days_remaining
    days_used = (Time.now.to_date - self.created_at.to_date).to_i
    days_left = 31 - days_used
    return days_left if days_left > 0
    0
  end

  protected
    def set_status
      self.status = "free" unless status.present?
    end

  private
    def current_password_required_for?(attributes)
      email_changed_for?(attributes) || password_changed_for?(attributes)
    end

    def email_changed_for?(attributes)
      attributes[:email].present? && attributes[:email] != email
    end

    def password_changed_for?(attributes)
      attributes[:password].present? || attributes[:password_confirmation].present?
    end

    def update_with_current_password(attributes)
      return update(attributes.except(:current_password)) if authenticate(attributes[:current_password])

      errors.add(:current_password, :invalid)
      false
    end
end
