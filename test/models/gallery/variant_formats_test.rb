require "test_helper"

module Gallery
  class VariantFormatsTest < ActiveSupport::TestCase
    test "a jpeg processes thumb and medium within their limits" do
      image = MapImage.create!(name: "JPEG map", file: fixture_picture("sample-large.jpg", "image/jpeg"))

      assert_within_limits image, :thumb, 200
      assert_within_limits image, :medium, 400
    end

    test "a gif processes thumb and medium within their limits" do
      image = MapImage.create!(name: "GIF map", file: fixture_picture("sample-large.gif", "image/gif"))

      assert_within_limits image, :thumb, 200
      assert_within_limits image, :medium, 400
    end

    private

    def fixture_picture(filename, content_type)
      { io: File.open(file_fixture(filename)), filename: filename, content_type: content_type }
    end

    def assert_within_limits(image, variant, limit)
      processed = Vips::Image.new_from_buffer(image.file.variant(variant).processed.download, "")

      assert_operator processed.width, :<=, limit
      assert_operator processed.height, :<=, limit
      assert_equal limit, [ processed.width, processed.height ].max
    end
  end
end
