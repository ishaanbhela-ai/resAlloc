require "pagy"

class ApplicationController < ActionController::Base
  before_action :set_cors_headers
  include Pagy::Method
  protect_from_forgery with: :null_session

  # Disable session storage completely for Devise JWT APIs
  before_action :destroy_session

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Global Exception Handling
  rescue_from StandardError, with: :render_standard_error
  rescue_from ApiErrors::BaseError, with: :render_api_error
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
  rescue_from ActionController::ParameterMissing, with: :render_parameter_missing
  private

  def destroy_session
    request.session_options[:skip] = true
  end

  def render_api_error(exception)
    render json: { error: exception.message, code: exception.code }, status: exception.status
  end

  def render_not_found(exception)
    render json: { error: "Resource Not Found", code: "NOT_FOUND" }, status: :not_found
  end

  def render_unprocessable_entity(exception)
    render json: { error: exception.record.errors.full_messages, code: "VALIDATION_FAILED" }, status: :unprocessable_entity
  end

  def render_parameter_missing(exception)
    render json: { error: exception.message, code: "PARAMETER_MISSING" }, status: :bad_request
  end

  def render_standard_error(exception)
    # Log the full error to the console/log file
    logger.error("Internal Server Error: #{exception.message}")
    logger.error(exception.backtrace.join("\n"))

    message = Rails.env.production? ? "An unexpected error occurred." : exception.message
    render json: { error: message, code: "INTERNAL_SERVER_ERROR" }, status: :internal_server_error
  end

  def authorize_admin!
    if current_user&.admin? == false
      raise ApiErrors::UnauthorizedError.new("You must be an ADMIN to perform this action.")
    end
  end

  def authorize_user!
    if current_user&.admin?
      raise ApiErrors::UnauthorizedError.new("ADMIN's cannot perform this action.")
    end
  end

  private

  def set_cors_headers
    response.set_header("Access-Control-Allow-Origin", "*")
    response.set_header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS, HEAD")
    response.set_header("Access-Control-Allow-Headers", "Origin, Content-Type, Accept, Authorization")
  end
end
