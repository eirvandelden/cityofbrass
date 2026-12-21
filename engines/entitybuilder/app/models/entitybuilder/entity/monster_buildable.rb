module Entitybuilder
  class Entity
    # The 4e monster builder: level, role and group fill in the business card numbers.
    module MonsterBuildable
      extend ActiveSupport::Concern

      ENCOUNTER_RULES = "dnd4e".freeze

      include Validations

      included do
        belongs_to :encounter_campaign, class_name: "Campaignmanager::Campaign", optional: true
        normalizes :encounter_campaign_id, with: ->(value) { value.presence }
        validate :validate_encounter_campaign, if: :will_save_change_to_encounter_campaign_id?
      end

      #: () -> untyped
      def monster_buildable?
        CoreRules::Entity.monster_builder?(core_rules)
      end

      #: () -> untyped
      def monster_built?
        monster_buildable? && MonsterStats::LEVELS.cover?(monster_level)
      end

      #: () -> untyped
      def monster_stats
        return unless monster_built?

        MonsterStats.new(level: monster_level, role: monster_role, group: monster_group,
                         defense_bonuses: monster_defense_bonuses)
      end

      #: () -> untyped
      def encounter_campaign_options
        resident.campaigns.where(core_rules: ENCOUNTER_RULES).order(:name)
      end

      # True while the stored campaign is still one of the resident's own 4e campaigns.
      #: () -> untyped
      def encounter_campaign_available?
        encounter_campaign_id.present? && encounter_campaign_options.exists?(id: encounter_campaign_id)
      end

      #: () -> untyped
      def encounter_difficulty
        campaign = saved_encounter_campaign
        return unless monster_built? && campaign

        EncounterDifficulty.new(campaign_name: campaign.name, monster_experience: monster_stats.experience,
                                party_levels: party_levels(campaign))
      end

      #: (untyped) -> untyped
      def rebuild_monster(attributes)
        previous = previous_monster_stats
        transaction do
          assign_attributes(attributes)
          saved = save
          write_monster_targets(previous) if saved && monster_built?
          saved
        end
      end

      #: () -> untyped
      def monster_values
        stats = monster_stats
        return {} unless stats

        MonsterTarget.all.to_h { |target| [ target.key, monster_value(target, target.calculated(stats)) ] }
      end

      #: (untyped) -> untyped
      def reset_monster_value(key)
        target = MonsterTarget.fetch(key)
        target.write(self, target.calculated(monster_stats))
      end

      # Writes the changed values, or none when one of them is refused.
      #: (untyped) -> untyped
      def store_monster_values(values)
        changes = changed_monster_values(values)
        refused = changes.reject { |target, value| target.accepts?(value) }.keys
        refused.each { |target| errors.add(:base, monster_value_error(target)) }
        return false if refused.any?

        write_monster_values(changes)
      end

      #: () -> untyped
      def extra_action?
        return false unless MonsterStats::PICKING_GROUPS.include?(monster_group)

        monster_extra_action.nil? ? monster_group == "Solo" : monster_extra_action
      end

      #: () -> untyped
      def extra_action_label
        case monster_group
        when "Solo" then I18n.t("entitybuilder.monster_builder.extra_action.solo")
        when "Elite" then I18n.t("entitybuilder.monster_builder.extra_action.elite")
        end
      end

      private

      # The campaign last saved, while it is still one of the resident's 4e campaigns:
      # a refused choice on the form is never rated.
      def saved_encounter_campaign
        saved_id = encounter_campaign_id_in_database
        encounter_campaign_options.find_by(id: saved_id) if saved_id
      end

      def party_levels(campaign)
        campaign.characters.includes(:class_levels).map(&:character_level)
      end

      def validate_encounter_campaign
        return if encounter_campaign_id.nil? || encounter_campaign_options.exists?(id: encounter_campaign_id)

        errors.add(:encounter_campaign_id, I18n.t("entitybuilder.monster_builder.errors.encounter_campaign"))
      end

      def previous_monster_stats
        level = attribute_in_database(:monster_level)
        return unless level

        MonsterStats.new(level: level, role: attribute_in_database(:monster_role),
                         group: attribute_in_database(:monster_group),
                         defense_bonuses: parse_json_array(attribute_in_database(:monster_defense_bonuses)))
      end

      def write_monster_targets(previous)
        stats = monster_stats
        MonsterTarget.all.each do |target|
          target.write(self, target.calculated(stats)) if overwritable_monster_target?(target, previous)
        end
      end

      def overwritable_monster_target?(target, previous)
        return target.untouched_template?(self) unless previous

        !target.edited?(self, target.calculated(previous))
      end

      def write_monster_values(changes)
        transaction do
          changes.each { |target, value| write_monster_value(target, value) }
          raise ActiveRecord::Rollback if errors.any?
        end
        errors.empty?
      end

      def write_monster_value(target, value)
        target.write(self, value)
      rescue ActiveRecord::RecordInvalid => error
        errors.add(:base, monster_refusal(target, error.record))
      end

      def changed_monster_values(values)
        values.each_pair.to_h { |key, value| [ MonsterTarget.fetch(key), value.to_s.strip ] }
              .reject { |target, value| target.stored(self).to_s == value }
      end

      def monster_refusal(target, row)
        I18n.t("entitybuilder.monster_builder.errors.refused_value", name: target.row_name,
                                                                     message: row.errors.full_messages.to_sentence)
      end

      def monster_value_error(target)
        I18n.t("entitybuilder.monster_builder.errors.whole_number", name: target.row_name)
      end

      def monster_value(target, calculated)
        Value.new(target: target, stored: target.stored(self), calculated: calculated,
                  edited: target.edited?(self, calculated))
      end
    end
  end
end
