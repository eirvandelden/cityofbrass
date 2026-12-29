# Base controller for Mission Control Jobs at /jobs: admins only.
class MissionControlController < ActionController::Base
  include Authentication

  before_action :load_translations
  before_action :authenticate_admin!

  private
    # Mission Control narrows I18n.config to English during its actions. A first
    # lookup there would store English only, for the rest of the process.
    def load_translations
      I18n.eager_load!
    end
end
