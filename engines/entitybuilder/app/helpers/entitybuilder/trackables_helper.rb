module Entitybuilder
  module TrackablesHelper

    #: (untyped) -> untyped
    def eb_get_hit_points(trackables)
      return trackables.first unless trackables.nil?
    end

  end
end
