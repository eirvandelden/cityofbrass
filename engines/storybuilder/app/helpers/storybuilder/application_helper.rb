module Storybuilder
  module ApplicationHelper
    #: () -> untyped
    def sb_record_types
      options = [
        ['Encounters', 'Storybuilder::Encounter'],
        ['Handouts', 'Storybuilder::Handout'],
        ['Adventures', 'Storybuilder::Story']
      ]
    end
  end
end
