module Api
  module V1
    class ResourcesController < ApplicationController
      before_action :authenticate_user!
      before_action :authorize_admin!, only: [ :create, :destroy, :update ]

      def index
        resources_relation = ResourceServices.new.get_all(params: resource_filter_params)
        @pagy, @resources = pagy(resources_relation, items_per_page: 10)
        render json: {
          data: @resources,
          meta: {
            current_page: @pagy.page,
            per_page: @pagy.limit,
            total_pages: @pagy.pages,
            total_count: @pagy.count
          }
        }, status: :ok
      end

      def create
        resource = ResourceServices.new.create_resource(params: resource_params)

        render json: { message: "Resource created successfully", resource: resource }, status: :created
      end

      def destroy
        ResourceServices.new.delete_resource(resource_id: params[:id])
        render json: { message: "Resource deleted successfully" }, status: :ok
      end

      def show
        resource = ResourceServices.new.get_resource(resource_id: params[:id])
        render json: resource, status: :ok
      end

      def update
        resource = ResourceServices.new.update_resource(resource_id: params[:id], params: resource_params)
        render json: { message: "Resource updated successfully", resource: resource }, status: :ok
      end


      private

      def resource_params
        params.require(:name)
        params.require(:resource_type_id)
        params.require(:location)
        params.require(:description)

        params.permit(:name, :resource_type_id, :location, :description, properties: {})
      end

      def resource_filter_params
        params.require(:start_time) if params[:end_time].present?
        params.require(:end_time) if params[:start_time].present?

        params.permit(:resource_type_id, :start_time, :end_time)
      end
    end
  end
end
