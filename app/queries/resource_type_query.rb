class ResourceTypeQuery
  def all
    ResourceType.all.order(created_at: :desc).select(:id, :type, :schema_definition)
  end

  def create(params)
    ResourceType.create!(params)
  end

  def destroy(resource_type)
    resource_type.destroy!
  end

  def find(id)
    ResourceType.find(id)
  end
end
