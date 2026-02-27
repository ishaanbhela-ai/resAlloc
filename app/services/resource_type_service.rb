class ResourceTypeService
  def create_resource_type(params:)
    ResourceTypeQuery.new.create(params)
  end

  def get_all
    ResourceTypeQuery.new.all
  end

  def get_resource_type(resource_type_id:)
    ResourceTypeQuery.new.find(resource_type_id)
  end

  def delete_resource_type(resource_type_id:)
    resource_type = ResourceTypeQuery.new.find(resource_type_id)

    if ResourceQuery.new.num_resources_of_res_type(resource_type: resource_type) > 0
      raise ApiErrors::ConflictError.new("Cannot delete a resource type that still has resources assigned to it.")
    end

    ResourceTypeQuery.new.destroy(resource_type)
  end
end
