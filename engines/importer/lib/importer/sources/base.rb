module Importer
  module Sources
    class Base
      #: (untyped) -> bool
      def detect?(_io)
        false
      end
    end
  end
end
