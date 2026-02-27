module ApiErrors
  class BaseError < StandardError
    attr_reader :status, :code, :message

    def initialize(msg = nil, status: :internal_server_error, code: "INTERNAL_ERROR")
      @status = status
      @code = code
      @message = msg || "An unexpected error occurred."
      super(@message)
    end
  end

  class BadRequestError < BaseError
    def initialize(msg = "Bad Request")
      super(msg, status: :bad_request, code: "BAD_REQUEST")
    end
  end

  class UnauthorizedError < BaseError
    def initialize(msg = "Unauthorized")
      super(msg, status: :unauthorized, code: "UNAUTHORIZED")
    end
  end

  class NotFoundError < BaseError
    def initialize(msg = "Resource Not Found")
      super(msg, status: :not_found, code: "NOT_FOUND")
    end
  end

  class UnprocessableEntityError < BaseError
    def initialize(msg = "Unprocessable Entity")
      super(msg, status: :unprocessable_entity, code: "UNPROCESSABLE_ENTITY")
    end
  end

  class ConflictError < BaseError
    def initialize(msg = "Conflict")
      super(msg, status: :conflict, code: "CONFLICT")
    end
  end
end
