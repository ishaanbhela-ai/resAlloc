module Api
  module V1
    class ResourceTypesController < ApplicationController
      before_action :authenticate_user!
      before_action :authorize_admin!, only: [ :create, :destroy ]

      def index
        resource_types_relation = ::ResourceTypeService.new.get_all
        @pagy, @resource_types = pagy(resource_types_relation)

        render json: {
          data: @resource_types,
          meta: {
            current_page: @pagy.page,
            per_page: @pagy.limit,
            total_pages: @pagy.pages,
            total_count: @pagy.count
          }
        }, status: :ok
      end

      def show
        resource_type = ::ResourceTypeService.new.get_resource_type(resource_type_id: params[:id])

        render json: resource_type, status: :ok
      end

      def create
        resource_type = ::ResourceTypeService.new.create_resource_type(
          params: resource_type_params
        )

        render json: resource_type, status: :created
      end

      def destroy
        ::ResourceTypeService.new.delete_resource_type(resource_type_id: params[:id])

        render json: { message: "Resource type deleted successfully" }, status: :ok
      end

      private

      def resource_type_params
        permitted = params.permit(:type)

        if params[:schema_definition].present?
          # We use permit! because the schema_definition is an arbitrary JSON mapping
          # and we strictly validate its structure within the Model itself.
          permitted[:schema_definition] = params[:schema_definition].permit!.to_h
        end

        params.require(:schema_definition).permit(:os)

        permitted
      end
    end
  end
end
