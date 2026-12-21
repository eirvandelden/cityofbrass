class PasswordsController < ApplicationController
  SCOPES = { "user" => User, "admin" => Admin }.freeze

  before_action :set_scope
  before_action :set_account_by_token, only: %i[edit update]

  #: () -> void
  def new
    @account = @model.new
    @form_url = passwords_path
  end

  #: () -> void
  def create
    account = @model.find_by(email: params.expect(@scope => [ :email ])[:email].to_s)
    deliver_reset(account) if account
    redirect_to login_path, notice: t("passwords.create.sent")
  end

  #: () -> void
  def edit; end

  #: () -> void
  def update
    if @account.reset_password(**new_password)
      start_new_session_for(@account)
      redirect_to main_app.root_path, notice: t("passwords.update.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_scope
      @scope = params.fetch(:scope)
      @model = SCOPES.fetch(@scope)
    end

    def set_account_by_token
      @account = @model.find_by_password_reset_token(params[:token])
      @form_url = password_path(params[:token])
      redirect_to new_password_path, alert: t("passwords.update.expired") unless @account
    end

    def password_path(token)
      @scope == "admin" ? admin_password_path(token) : user_password_path(token)
    end

    def new_password_path
      @scope == "admin" ? new_admin_password_path : new_user_password_path
    end

    def passwords_path
      @scope == "admin" ? admin_passwords_path : user_passwords_path
    end

    def deliver_reset(account)
      PasswordsMailer.reset(account, edit_password_url(account.password_reset_token)).deliver_later
    end

    def edit_password_url(token)
      @scope == "admin" ? edit_admin_password_url(token) : edit_user_password_url(token)
    end

    def login_path
      @scope == "admin" ? new_admin_session_path : new_user_session_path
    end

    # A missing confirmation becomes "", which fails the confirmation check instead of raising.
    def new_password
      attributes = params.expect(@scope => [ :password, :password_confirmation ])
      { password: attributes[:password], password_confirmation: attributes[:password_confirmation].to_s }
    end
end
