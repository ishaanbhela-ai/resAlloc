require 'rails_helper'

RSpec.describe ApiErrors::BaseError do
  describe '#initialize' do
    it 'initializes with default values' do
      error = ApiErrors::BaseError.new
      expect(error.message).to eq("An unexpected error occurred.")
      expect(error.status).to eq(:internal_server_error)
      expect(error.code).to eq("INTERNAL_ERROR")
    end

    it 'allows overriding values' do
      error = ApiErrors::BaseError.new("Custom crash", status: :im_a_teapot, code: "TEA_TIME")
      expect(error.message).to eq("Custom crash")
      expect(error.status).to eq(:im_a_teapot)
      expect(error.code).to eq("TEA_TIME")
    end
  end
end

RSpec.describe ApiErrors::BadRequestError do
  it 'initializes with a 400 Bad Request status and specific code' do
    error = ApiErrors::BadRequestError.new
    expect(error.message).to eq("Bad Request")
    expect(error.status).to eq(:bad_request)
    expect(error.code).to eq("BAD_REQUEST")
    expect(error).to be_a(ApiErrors::BaseError)
  end

  it 'allows overriding the default message' do
    error = ApiErrors::BadRequestError.new("Missing required parameter name")
    expect(error.message).to eq("Missing required parameter name")
  end
end

RSpec.describe ApiErrors::UnauthorizedError do
  it 'initializes with a 401 Unauthorized status and specific code' do
    error = ApiErrors::UnauthorizedError.new
    expect(error.message).to eq("Unauthorized")
    expect(error.status).to eq(:unauthorized)
    expect(error.code).to eq("UNAUTHORIZED")
    expect(error).to be_a(ApiErrors::BaseError)
  end
end

RSpec.describe ApiErrors::NotFoundError do
  it 'initializes with a 404 Not Found status and specific code' do
    error = ApiErrors::NotFoundError.new
    expect(error.message).to eq("Resource Not Found")
    expect(error.status).to eq(:not_found)
    expect(error.code).to eq("NOT_FOUND")
    expect(error).to be_a(ApiErrors::BaseError)
  end

  it 'allows overriding the default message' do
    error = ApiErrors::NotFoundError.new("This specific laptop is missing")
    expect(error.message).to eq("This specific laptop is missing")
  end
end

RSpec.describe ApiErrors::UnprocessableEntityError do
  it 'initializes with a 422 Unprocessable Entity status and specific code' do
    error = ApiErrors::UnprocessableEntityError.new
    expect(error.message).to eq("Unprocessable Entity")
    expect(error.status).to eq(:unprocessable_entity)
    expect(error.code).to eq("UNPROCESSABLE_ENTITY")
    expect(error).to be_a(ApiErrors::BaseError)
  end
end

RSpec.describe ApiErrors::ConflictError do
  it 'initializes with a 409 Conflict status and specific code' do
    error = ApiErrors::ConflictError.new
    expect(error.message).to eq("Conflict")
    expect(error.status).to eq(:conflict)
    expect(error.code).to eq("CONFLICT")
    expect(error).to be_a(ApiErrors::BaseError)
  end
end
