module Report
  module WorldbuilderSnapshotsHelper

    #: () -> untyped
    def report_district_count
      return Worldbuilder::District.count
    end

  end
end
