module Entitybuilder
  class Entity
    module MonsterBuildable
      # One builder number as the builder page shows it: stored, calculated, and whether they differ.
      class Value < Data.define(
        :target,      #: MonsterTarget
        :stored,      #: (Integer | String)?
        :calculated,  #: (Integer | String)?
        :edited       #: bool
      )
        #: () -> untyped
        def needs_manual_revision? = edited
      end
    end
  end
end
