module Campaignmanager
  module PagesHelper
    #: (untyped) -> untyped
    def cm_icon_for(type)
      icons = [
        ['fa fa-file-text-o','Page'],
        ['fa fa-newspaper-o','AdventureLog'],
        ['fa fa-book','HouseRule'],
        ['fa fa-lock','GameMasterNote']
      ]

      return icons.rassoc(type).first
    end
  end
end
