class ResourceServices
  def create_resource(params:)
    validate_properties_against_schema!(
      resource_type_id: params[:resource_type_id],
      properties: params[:properties]
    )
    ResourceQuery.new.create(params)
  end

  def get_all(params: {})
    if params[:start_time].present? || params[:end_time].present?
      if params[:start_time].blank? || params[:end_time].blank?
        raise ApiErrors::BadRequestError.new("Both start_time and end_time must be provided together.")
      end

      if params[:start_time] > params[:end_time]
        raise ApiErrors::BadRequestError.new("start_time must be before end_time.")
      end
    end

    ResourceQuery.new.all(
      resource_type_id: params[:resource_type_id],
      start_time: params[:start_time],
      end_time: params[:end_time]
    )
  end


  def get_resource(resource_id:)
    ResourceQuery.new.find(resource_id)
  end

  def update_resource(resource_id:, params:)
    resource = ResourceQuery.new.find(resource_id)

    # If they are changing the resource_type_id OR providing new properties, validate them
    target_resource_type_id = params[:resource_type_id] || resource.resource_type_id
    target_properties = params[:properties] || resource.properties

    validate_properties_against_schema!(
      resource_type_id: target_resource_type_id,
      properties: target_properties
    )

    ResourceQuery.new.update(resource, params)
  end

  def delete_resource(resource_id:)
    resource = ResourceQuery.new.find(resource_id)

    reason = "Resource no longer available due to unforeseen circumstances."
    BookingServices.new.cancel_active_bookings_for_resource(resource_id: resource.id, reason: reason)

    ResourceQuery.new.destroy(resource)
  end

  private

  def validate_properties_against_schema!(resource_type_id:, properties:)
    properties = properties.to_h if properties.respond_to?(:to_h)
    resource_type = ResourceTypeQuery.new.find(resource_type_id)
    schema = resource_type.schema_definition

    # 0. Check that properties is actually a JSON Object (Hash)
    unless properties.is_a?(Hash)
      raise ApiErrors::BadRequestError.new("Properties must be a valid JSON object (Hash).")
    end

    # 1. Check for extra properties not in schema
    properties.keys.each do |key|
      unless schema.key?(key)
        raise ApiErrors::BadRequestError.new("Property '#{key}' is not defined in the ResourceType schema.")
      end
    end

    # 2. Check for missing properties
    schema.keys.each do |key|
      unless properties.key?(key)
        raise ApiErrors::BadRequestError.new("Property '#{key}' is required in the ResourceType schema.")
      end
    end

    # 3. Check types of provided properties match the definition
    properties.each do |key, value|
      expected_type = schema[key].to_s.downcase

      case expected_type
      when "string"
        unless value.is_a?(String)
          raise ApiErrors::BadRequestError.new("Property '#{key}' must be a String.")
        end
      when "number"
        unless value.is_a?(Numeric) || value.to_s.match?(/\A-?\d+(\.\d+)?\z/)
          raise ApiErrors::BadRequestError.new("Property '#{key}' must be a Number.")
        end
      end
    end
  end
end
