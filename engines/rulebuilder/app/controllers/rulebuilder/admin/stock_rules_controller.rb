require_dependency "rulebuilder/application_controller"

module Rulebuilder
  module Admin
    class StockRulesController < RulesController
      before_action :set_type
      before_action :set_route_namespace
      before_action :check_authorization, only: [ :index, :new, :create, :edit, :update, :destroy, :options ]
      before_action :set_rule,            only: [ :show, :edit, :update, :destroy, :options ]
      before_action :set_rules,           only: [ :index ]

      #: () -> void
      def create
        @rule = klass.new(rule_params)
        @rule.is_shared = true

        respond_to do |format|
          if @rule.save
            format.html { redirect_to edit_admin_stock_rule_path(@rule), notice: @rule.name + ' was successfully created.' }
            format.json { render json: @rule, status: :created, location: @rule }
            format.js
          else
            format.html { render action: "new" }
            format.json { render json: @rule.errors, status: :unprocessable_entity }
            format.js
          end
        end
      end

      #: () -> void
      def update
        respond_to do |format|
          if @rule.update(rule_params)
            format.html { redirect_to edit_admin_stock_rule_path(@rule) }
            format.json { head :no_content }
            format.js   { flash.now[:notice] = "#{@rule.name} has been updated." }
          else
            format.html { render action: 'edit' }
            format.json { render json: @rule.errors, status: :unprocessable_entity }
            format.js
          end
        end
      end

      #: () -> void
      def destroy
        respond_to do |format|
          if @rule.update(rule_params)
            @rule.destroy
            format.html { redirect_to admin_stock_rules_path }
          else
            format.html { render action: 'options' }
          end
        end
      end

      private
        def set_route_namespace
          @route_namespace = :admin
        end

        def set_type
          @type = 'StockRule'
        end

        def set_rules
          @rules = StockRule.short.order_name.shared.search(params[:search]).core_rules_filter(params[:core_rules]).rule_type_filter(params[:rule_type]).page(params[:page]).per(100)
        end

        def set_rule
          params_id = params["#{@type.underscore}_id"] ||= params[:id]
          @rule = klass.find_by_id(params_id)

          if @rule.nil?
            render template: 'errors/404', layout: 'layouts/application', status: 404
          end
        end

        def check_authorization
          unless admin_signed_in?
            render template: 'errors/403', layout: 'layouts/application', status: 403
          end
        end
    end
  end
end
