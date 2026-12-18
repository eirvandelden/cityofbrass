module Versioning
  # One of patch, minor or major. Ranked, so max picks the highest.
  class Level
    include Comparable

    NAMES = %w[ patch minor major ].freeze

    def self.parse(name)
      NAMES.include?(name.to_s) ? new(name.to_s) : raise(Fragment::Invalid, "unknown level #{name.inspect}")
    end

    def initialize(name)
      @name = name
    end

    def <=>(other)
      rank <=> other.rank
    end

    def major?
      @name == "major"
    end

    def to_s
      @name
    end

    protected
      def rank
        NAMES.index(@name)
      end
  end
end
