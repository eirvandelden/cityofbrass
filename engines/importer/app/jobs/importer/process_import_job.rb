module Importer
  class ProcessImportJob < ApplicationJob
    queue_as :imports

    #: (untyped) -> void
    def perform(import_id)
      Import.find(import_id).process!
    end
  end
end
