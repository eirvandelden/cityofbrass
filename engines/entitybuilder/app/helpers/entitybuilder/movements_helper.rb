module Entitybuilder
  module MovementsHelper

    #: (untyped) -> untyped
    def eb_get_initiative(movements)
      return movements.detect { |d| d.name == "Initiative" } unless movements.nil?
    end

    #: (untyped) -> untyped
    def eb_get_speed(movements)
      return movements.reject { |d| d.name == "Initiative" }.first unless movements.nil?
    end

  end
end
