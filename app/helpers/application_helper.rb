module ApplicationHelper

  #: (untyped) -> untyped
  def tooltip_helper(tooltip)
    return "<span data-tooltip aria-haspopup='true' class='has-tip question-mark' title=\"#{tooltip}\"><i class='fa fa-question-circle'></i></span>".html_safe
  end

  #: (untyped) -> untyped
  def name_scrubber(name)
    scrubbed = name.gsub(/[^0-9A-Za-z \-\(\)\[\]\']/, ' ')
    return scrubbed
  end

  #: (untyped, untyped) -> untyped
  def can_add(user, type)
    return false if user.nil?
    return true if type.include?"Resident"
    return true if type.exclude?"Resident" and admin_signed_in?
    false
  end

  #: (untyped) -> untyped
  def route_target(record)
    [ @route_namespace, record ].compact
  end

  #: (untyped) -> untyped
  def route_path(record)
    polymorphic_path(route_target(record))
  end

  #: (untyped) -> untyped
  def edit_route_path(record)
    edit_polymorphic_path(route_target(record))
  end

  #: (untyped, untyped) -> untyped
  def route_child_path(record, route_name)
    polymorphic_path(route_child_target(record, route_name))
  end

  #: (untyped, untyped) -> untyped
  def new_route_child_path(record, route_name)
    new_polymorphic_path(route_child_target(record, route_name))
  end

  #: (untyped) -> untyped
  def route_collection_path(route_name)
    polymorphic_path(namespaced_route_name(route_name))
  end

  #: (untyped) -> untyped
  def new_route_collection_path(route_name)
    new_polymorphic_path(namespaced_route_name(route_name))
  end

  #: (untyped) -> untyped
  def namespaced_route_name(route_name)
    [ @route_namespace, route_name ].compact.join("_")
  end

  #: (untyped, untyped) -> untyped
  def route_child_target(record, route_name)
    [ @route_namespace, record, route_name ].compact
  end

  #: (untyped, ?untyped, ?untyped) -> untyped
  def active_menu_item(menu_item, page=nil, menu_link=nil)
    return 'active' if !page.nil? && menu_item.id==page.menu_item_id
    return 'active' if current_page?(menu_link)
    return nil
  end

  #: (untyped) -> untyped
  def type_split(type)
    return type.tableize.titleize.split(' ')
  end

  #: (untyped) -> untyped
  def full_title(page_title)
    base_title = "City of Brass"
    if page_title.empty?
      base_title
    else
      ("#{base_title} | #{page_title}").gsub('&#39;', "'")
    end
  end

  #: (untyped, untyped) -> untyped
  def city_path(parent, page)
    send "#{parent.class.to_s.demodulize.underscore}_#{page.class.to_s.demodulize.underscore}_path", parent, page
  end

  #: (untyped, untyped) -> untyped
  def edit_city_path(parent, page)
    send "edit_#{parent.class.to_s.demodulize.underscore}_#{page.class.to_s.demodulize.underscore}_path", parent, page
  end

  #: (untyped, untyped) -> untyped
  def new_city_path(parent, page_type)
    send "new_#{parent.class.to_s.demodulize.underscore}_#{page_type}_path", parent
  end

  #: (untyped, ?untyped) -> untyped
  def tcob_path(record, link_type = "slug")
    begin
      base_link = record.class.to_s.underscore
      record_type = "resident"
      record_type = "stock" if base_link.include?("stock")
      link_type = 'id' if base_link.include?("entitybuilder")

      if base_link.include?("worldbuilder")
        if base_link.include?("worldbuilder/district")
          base_link = '/wb/'
        else
          base_link = '/wb/' + record.district.slug + '/' + base_link.gsub('worldbuilder/','').pluralize + '/'
        end
      end

      if base_link.include?("storybuilder")
        link_type = 'id'
        if base_link.include?("adventure")
          base_link = "/sb/#{record_type}/adventures/"
        else
          type_array = type_split(record.adventure.type.demodulize)
          base_link = "/sb/#{type_array[0].downcase}/adventures/#{record.adventure_id}/#{base_link.gsub('storybuilder/','').pluralize }/"
          #base_link = '/sb/resident/adventures/' + record.adventure_id + '/' + base_link.gsub('storybuilder/','').pluralize + '/'
        end
      end

      if base_link.include?("campaignmanager")
        link_type = 'id'
        if base_link == "campaignmanager/campaign"
          base_link = '/cm/campaigns/'
        else
          base_link = '/cm/campaigns/' + record.campaign_id + '/' + base_link.gsub('campaignmanager/','').pluralize + '/'
        end
      end

      base_link = '/residents/' + record.resident.slug + '/eb/' + base_link.gsub('entitybuilder/','').pluralize + '/' if base_link.include?("entitybuilder")
      return "#{base_link}#{record.slug}" if link_type == 'slug'
      return "#{base_link}#{record.id}" if link_type == 'id'
    rescue => e
      logger.error "tcob_path ERROR: #{e.message}"
    end
  end

  #: (untyped) -> untyped
  def edit_tcob_path(record)
    return "#{tcob_path(record, 'id')}/edit"
  end

  #: (untyped, untyped, untyped) -> untyped
  def nested_resource_form_path(parent, record, collection)
    collection_path = "#{tcob_path(parent, 'id')}/#{collection}"
    return collection_path unless record.persisted?

    "#{collection_path}/#{record.id}"
  end

  #: (untyped) -> untyped
  def tcob_sentence(list)
    begin
      buildlist = []
      if list
        list.each do |record|
          link = link_to record.name, tcob_path(record)
          buildlist << link
        end
        buildlist.to_sentence(:two_words_connector => ' & ', :last_word_connector => ' & ').html_safe
      else
        nil
      end
    rescue => e
      logger.error "tcob_sentence ERROR: #{e.message}"
    end
  end

  #: (untyped) -> untyped
  def visible_records(records)
    Array(records).select { |record| visible_record?(record) }
  end

  #: (untyped) -> untyped
  def visible_record?(record)
    return true unless record.respond_to?(:can_show?)
    return true if record.class.respond_to?(:column_names) && record.class.column_names.exclude?('privacy')

    record.can_show?(current_user, admin_signed_in?, record.class.name)
  rescue ArgumentError
    record.can_show?(current_user, admin_signed_in?)
  end

  #: (untyped) -> untyped
  def visible_notables(list)
    Array(list).select { |record| record.entity.blank? || visible_record?(record.entity) }
  end

  #: (untyped) -> untyped
  def visible_inventory_items(inventory_items)
    Array(inventory_items).select { |inventory_item| visible_record?(inventory_item.item) }
  end

  #: (untyped) -> untyped
  def notable_link(record)
    return record.name if record.entity.blank?

    link_to record.name, notable_entity_path(record), "data-reveal-id" => "showModal", remote: true
  end

  #: (untyped) -> untyped
  def notable_entity_path(record)
    return "#{entitybuilder.polymorphic_path(record.entity)}/profile" if notable_profile_link?(record)

    entitybuilder.polymorphic_path(record.entity)
  end

  #: (untyped) -> untyped
  def notable_profile_link?(record)
    record.notableable_type.include?("Storybuilder") &&
      record.entity.can_sheet?(current_user, admin_signed_in?, record.entity.type.demodulize)
  end

  #: (untyped) -> untyped
  def visible_storybuilder_menu_items(menu_items)
    Array(menu_items).select { |menu_item| visible_storybuilder_menu_item?(menu_item) }
  end

  #: (untyped) -> untyped
  def visible_storybuilder_menu_item?(menu_item)
    join = Storybuilder::MenuItemJoin.find_by(menu_item_id: menu_item.id)
    return true if join.blank? || join.menu_item_joinable.blank?

    visible_record?(join.menu_item_joinable)
  end

  #: (untyped) -> untyped
  def notable_sentence(list)
    begin
      buildlist = []
      if list
        visible_notables(list).each { |record| buildlist << notable_link(record) }
        buildlist.to_sentence(:two_words_connector => ' & ', :last_word_connector => ' & ').html_safe
      else
        nil
      end
    rescue => e
      logger.error "notable_sentence ERROR: #{e.message}"
    end
  end

# ==== REDCARPET GEM ===== #
  #: (untyped) -> untyped
  def markdown(text)
    markdown = Redcarpet::Markdown.new(Redcarpet::Render::HTML,
      :filter_html => true,
      :autolink => true,
      :space_after_headers => true,
      :tables => true,
      :safe_links_only => true,
      :with_toc_data => true
      )
    markdown.render(text)
  end

# ===== BREAD CRUMBS ===== #
  #: (untyped) -> untyped
  def breadcrumb_str options
    items = []
    if(options.size !=0 )
      #items <<  content_tag(:li, :class => "unavailable") do
      #  link_to("City of Brass", root_path)
      #end
      options.each do |option|
        option.each do |key, value|
          unless value.nil?
            items << content_tag(:li) do
              link_to(key, value)
            end
          else
            items <<  content_tag(:li, :class => "current") do
              key
            end
          end
        end
      end
    #else
      #items << content_tag(:li, "City of Brass", :class => "current")
    end

    items.join("").html_safe
  end

  #: (untyped) -> untyped
  def breadcrumb options
    content_tag(:ul, breadcrumb_str(options), :class => "breadcrumbs")
  end

end
