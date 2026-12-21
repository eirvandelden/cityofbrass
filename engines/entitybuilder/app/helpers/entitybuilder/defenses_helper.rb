module Entitybuilder
  module DefensesHelper

    #: (untyped) -> untyped
    def eb_get_armor_class(defenses)
      return defenses.first unless defenses.nil?
    end

  end
end
