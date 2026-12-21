module Importer
  module Sources
    class Base
      #: (untyped) -> untyped
      def detect?(_io)
        false
      end
    end
  end
end
