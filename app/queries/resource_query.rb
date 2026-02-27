class ResourceQuery
  def all(resource_type_id: nil, start_time: nil, end_time: nil)
    resources = Resource.all
    resources = resources.where(resource_type_id: resource_type_id) if resource_type_id.present?

    if start_time.present? && end_time.present?
      overlapping_booking_resource_ids = Booking
        .where(status: "Approved")
        .where("start_time < ? AND end_time > ?", end_time, start_time)
        .select(:resource_id)

      resources = resources.where.not(id: overlapping_booking_resource_ids)
    end

    resources.order(created_at: :desc).select(:id, :name, :resource_type_id, :location)
  end

  def create(params)
    Resource.create!(params)
  end

  def destroy(resource)
    resource.destroy!
  end

  def find(id)
    Resource.find(id)
  end

  def update(resource, attributes)
    resource.update!(attributes)
  end

  def num_resources_of_res_type(resource_type:)
    Resource.where(resource_type: resource_type).count
  end
end
