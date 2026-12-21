require_relative "../../../../../app/models/concerns/json_array_columns"

module Entitybuilder
  class Entity < ApplicationRecord
    include KeysToEntitybuilder
    include JsonArrayColumns

    has_rich_text :full_description
    has_rich_text :introduction
    has_rich_text :notes

    PRIVACY_OPTIONS = [ 'Private', 'Friends', 'Residents', 'Public' ]
    NULL_ATTRS = %w[ ]

    scope :short, -> { select('id, type, resident_id, name, short_description, core_rules, privacy, sheet_privacy, parent_id, version_label') }
    scope :order_name, -> { order(:name) }

    json_array_column :tags, :monster_defense_bonuses

    has_one :campaign_join, dependent: :destroy, inverse_of: :entity
    has_one :campaign,
            through: :campaign_join,
            source: :campaign,
            class_name: "Campaignmanager::Campaign"

    has_one :district,
            -> { select('worldbuilder_districts.id, worldbuilder_districts.resident_id, worldbuilder_districts.name, worldbuilder_districts.slug, worldbuilder_districts.privacy') },
            through: :campaign,
            class_name: "Worldbuilder::District"

    has_one :gallery_image_join,
            as: :imageable,
            class_name: "Gallery::ImageJoin",
            dependent: :destroy, inverse_of: :imageable

    has_one :gallery_image,
            through: :gallery_image_join,
            source: :image,
            class_name: "Gallery::Image"

    has_many :descriptors, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :ability_scores, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :movements, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :class_levels, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :caster_levels, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :base_values, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :skills, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :trackables, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :attacks, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :defenses, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :saving_throws, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :currencies, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity

    has_many :linked_rules, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :rules, through: :linked_rules, class_name: "Rulebuilder::Rule"

    has_many :known_spells, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :spells, through: :known_spells, class_name: "Rulebuilder::Spell"
    has_many :prepared_known_spells, -> { order(:sort_order).prepared }, class_name: "KnownSpell"
    has_many :prepared_spells, through: :prepared_known_spells, class_name: "Rulebuilder::Spell", source: :spell

    has_many :inventory_items, -> { order(:sort_order) }, dependent: :destroy, inverse_of: :entity
    has_many :items, through: :inventory_items, class_name: "Rulebuilder::Item"

    has_many :modifiers, -> { order(:item) }, dependent: :destroy, inverse_of: :entity

    has_many :notables, -> { order(:sort_order) }, as: :notableable, dependent: :destroy, inverse_of: :notableable
    has_many :entities, -> { select('id, type, name') }, through: :notables, source: :entity, class_name: "Entitybuilder::Entity"

    has_many :eb_notables, -> { order(:sort_order) }, class_name: "Entitybuilder::Notable", dependent: :destroy
    has_many :sb_notables, -> { order(:sort_order) }, class_name: "Storybuilder::Notable", dependent: :destroy
    has_many :cm_notables, -> { order(:sort_order) }, class_name: "Campaignmanager::Notable", dependent: :destroy
    has_many :ap_notables, -> { order(:sort_order) }, class_name: "Activeplay::Notable", dependent: :destroy

    accepts_nested_attributes_for :gallery_image_join, allow_destroy: true
    accepts_nested_attributes_for :campaign_join, allow_destroy: true
    accepts_nested_attributes_for :descriptors, allow_destroy: true
    accepts_nested_attributes_for :ability_scores, allow_destroy: true
    accepts_nested_attributes_for :movements, allow_destroy: true
    accepts_nested_attributes_for :class_levels, allow_destroy: true
    accepts_nested_attributes_for :caster_levels, allow_destroy: true
    accepts_nested_attributes_for :base_values, allow_destroy: true
    accepts_nested_attributes_for :skills, allow_destroy: true
    accepts_nested_attributes_for :trackables, allow_destroy: true
    accepts_nested_attributes_for :attacks, allow_destroy: true
    accepts_nested_attributes_for :defenses, allow_destroy: true
    accepts_nested_attributes_for :saving_throws, allow_destroy: true
    accepts_nested_attributes_for :currencies, allow_destroy: true

    accepts_nested_attributes_for :linked_rules, allow_destroy: true

    accepts_nested_attributes_for :known_spells, allow_destroy: true
    accepts_nested_attributes_for :inventory_items, allow_destroy: true

    accepts_nested_attributes_for :notables, allow_destroy: true

    accepts_nested_attributes_for :modifiers, allow_destroy: true

    validates :name, presence: true, length: { maximum: 64 }
    validates :core_rules, presence: true
    validates :privacy, presence: true, length: { maximum: 64 }
    validate  :valid_privacy
    validates :sheet_privacy, presence: true, length: { maximum: 64 }
    validate  :valid_sheet_privacy
    validates :short_description, length: { maximum: 255 }
    validates :publisher, length: { maximum: 255 }
    validates :source, length: { maximum: 255 }
    before_validation :set_privacy
    before_validation :nil_if_blank
    before_save :mark_for_removal

    #: () -> untyped
    def badge_color
      "##{SecureRandom.hex(3)}"
    end

    #: () -> untyped
    def tag_list
      Array(tags).join(', ')
    end

    #: (untyped) -> untyped
    def tag_list=(names)
      self.tags = names.split(',').map do |n|
        n = n.parameterize.tr('-', ' ').strip
      end.uniq.sort
    end

    # Overridden by Entity::MonsterBuildable on the entities that can be built.
    #: () -> untyped
    def monster_built?
      false
    end

    #: () -> untyped
    def encounter_campaign_available?
      false
    end

    #: () -> untyped
    def monster_stats
      nil
    end

    #: () -> untyped
    def monster_elite?
      monster_group == "Elite"
    end

    #: () -> untyped
    def monster_solo?
      monster_group == "Solo"
    end

    #: (untyped, except: untyped) -> untyped
    def power_marked?(mark, except:)
      attacks.where(mark => true).where.not(id: except.id).exists?
    end

    #: () -> untyped
    def is_character?
      self.type.include? "Character"
    end

    #: () -> untyped
    def title
      title_builder = self.class_levels.first.name.titleize if type.exclude? "Creature" and self.class_levels.any?
      title_builder = 'Commoner' if title_builder.blank? and type.include? "Character"
      title_builder
    end

    #: () -> untyped
    def index_title
      title_builder = CoreRules.display_name(self.core_rules) || self.core_rules.titleize
      title_builder += " - #{title}" if title.present?
      title_builder[0, 50]
    end

    #: () -> untyped
    def profile_title
      descriptors = self.descriptors.where(name: [ 'Alignment', 'Size', 'Race', 'Species', 'Type', 'Classification', 'Ancestry' ]).pluck(:description)
      title_builder = descriptors.join(' ')
      title_builder[0, 50]
    end

    #: () -> untyped
    def badge_title
      return self.resident.name if self.type.include? "Character"
      # return self.profile_title if self.profile_title.present?
      return "Character" if self.type.include? "Character"
      return "Creature" if self.type.include? "Creature"
      "NPC" if self.type.include? "Npc"
    end

    #: () -> untyped
    def simple_type
      return "Character" if self.type.include? "Character"
      return "Creature" if self.type.include? "Creature"
      "NPC" if self.type.include? "Npc"
    end

    #: () -> untyped
    def missing_core_skills
      current_skills = skills.pluck(:name)
      skill_list = CoreRules::Entity.core_skills(core_rules).map { |m| m['name'] }
      skill_list.reject { |d| current_skills.include?(d) }
    end

    #: (untyped) -> untyped
    def self.search(search)
      where("entitybuilder_entities.name like ?", "%#{search}%")
    end

    #: (untyped) -> untyped
    def self.core_rules_filter(core_rules_filter)
      where("entitybuilder_entities.core_rules like ?", "%#{core_rules_filter}%")
    end

    #: (untyped, untyped, untyped) -> untyped
    def clickable?(current_user, admin_signed_in, _type)
      return true if can_edit?(current_user, admin_signed_in, _type)
      return true if _type.include? "Stock"
      return true if _type.include? "Proprietary"
      false
    end

    private
      def set_privacy
        self.privacy = 'Residents' if new_record? && privacy.blank?
        self.sheet_privacy = 'Private' if new_record? && sheet_privacy.blank?
      end

      def mark_for_removal
        self.gallery_image_join.mark_for_destruction if gallery_image_join && gallery_image_join.image_id.blank?
        self.campaign_join.mark_for_destruction if campaign_join && campaign_join.campaign_id.blank?
      end

      def nil_if_blank
        NULL_ATTRS.each { |attr| self[attr] = nil if self[attr].blank? }
      end

      def valid_privacy
        if privacy.present? && PRIVACY_OPTIONS.exclude?(privacy)
          errors.add(:privacy, "is not valid.")
        end
      end

      def valid_sheet_privacy
        if sheet_privacy.present? && PRIVACY_OPTIONS.exclude?(sheet_privacy)
          errors.add(:sheet_privacy, "is not valid.")
        end
      end
  end
end
