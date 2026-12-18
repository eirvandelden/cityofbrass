module Versioning
  # The next Version and its changelog notes. Pure: it calls no git and reads no clock.
  class Bump
    ORDER = %w[ Added Changed Fixed ].freeze

    def self.plan(latest:, fragments:, date:)
      level = fragments.map(&:level).max || Level.parse("patch")
      new(latest.bump(level), fragments, date)
    end

    attr_reader :version

    def initialize(version, fragments, date)
      @version = version
      @fragments = fragments
      @date = date
    end

    def notes
      [ "## #{version} - #{@date.strftime('%Y-%m-%d')}", *bulleted, upgrading ].compact.join("\n\n") + "\n"
    end

    def consumed
      @fragments.map(&:path)
    end

    def stamp_version(source)
      version.stamp(source)
    end

    def stamp_changelog(text)
      heading = notes[/\A## .*$/]
      raise ArgumentError, "#{heading} exists" if text.include?("#{heading}\n")

      first = text.index(/^## \d/) or raise ArgumentError, "no version heading in the changelog"
      text.dup.insert(first, "#{notes}\n")
    end

    private
      def bulleted
        ORDER.filter_map do |heading|
          texts = @fragments.filter_map { |fragment| fragment.sections[heading] }
          "### #{heading}\n#{texts.join("\n")}" if texts.any?
        end
      end

      def upgrading
        steps = @fragments.flat_map(&:upgrading_steps)
        return if steps.empty?

        "### Upgrading\n" + steps.each_with_index.map { |step, index| "#{index + 1}. #{step}" }.join("\n")
      end
  end
end
