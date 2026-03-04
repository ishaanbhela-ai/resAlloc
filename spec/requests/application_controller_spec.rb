require 'rails_helper'

RSpec.describe ApplicationController, type: :request do
  describe "Global Exception Handling" do
    class MockController < ApplicationController
      def trigger_parameter_missing
        params.require(:required_field)
      end

      def trigger_standard_error
        raise StandardError.new("Something went horribly wrong")
      end

      def trigger_unprocessable_entity
        user = User.new
        user.validate # Forces validation errors to appear on the blank user
        raise ActiveRecord::RecordInvalid.new(user)
      end
    end

    before do
      Rails.application.routes.draw do
        get 'trigger_parameter_missing' => 'mock#trigger_parameter_missing'
        get 'trigger_standard_error' => 'mock#trigger_standard_error'
        get 'trigger_unprocessable_entity' => 'mock#trigger_unprocessable_entity'
      end
    end

    after do
      Rails.application.reload_routes!
    end

    context "when ActionController::ParameterMissing is raised" do
      it "returns a 400 Bad Request with a PARAMETER_MISSING code" do
        get '/trigger_parameter_missing'

        expect(response).to have_http_status(:bad_request)
        json = JSON.parse(response.body)
        expect(json["code"]).to eq("PARAMETER_MISSING")
        expect(json["error"]).to match(/param is missing/)
      end
    end

    context "when StandardError is raised" do
      before do
        # We stub the logger so the exception stack trace doesn't clutter our clean RSpec output
        allow(Rails.logger).to receive(:error)
      end

      it "returns a 500 Internal Server Error with INTERNAL_SERVER_ERROR code" do
        get '/trigger_standard_error'

        expect(response).to have_http_status(:internal_server_error)
        json = JSON.parse(response.body)
        expect(json["code"]).to eq("INTERNAL_SERVER_ERROR")

        # In test environment, Rails.env.production? is false, so it returns the exact error string
        expect(json["error"]).to eq("Something went horribly wrong")
      end

      it "logs the error and backtrace to the Rails logger" do
        expect(Rails.logger).to receive(:error).with("Internal Server Error: Something went horribly wrong").once
        expect(Rails.logger).to receive(:error).with(instance_of(String)).once # This matches the backtrace log

        get '/trigger_standard_error'
      end
    end

    context "when ActiveRecord::RecordInvalid is raised" do
      it 'returns an unprocessable entity with VALIDATION_FAILED code' do
        get '/trigger_unprocessable_entity'

        expect(response).to have_http_status(:unprocessable_entity)
        json = JSON.parse(response.body)
        expect(json["code"]).to eq("VALIDATION_FAILED")
        expect(json["error"]).to be_an(Array)
        expect(json["error"].first).to match(/can't be blank/)
      end
    end
  end
end
