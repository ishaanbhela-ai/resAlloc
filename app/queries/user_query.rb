class UserQuery
  def all
    # Return only specific fields
    User.all.order(created_at: :asc).select(:id, :name, :email, :role, :employee_id)
  end

  def create(params)
    User.create!(params)
  end

  def destroy(user)
    user.destroy!
  end

  def find(id)
    User.find(id)
  end

  def current_user(user_id)
    User.find_by!(id: user_id)
  end

  def update_password(user, password)
    user.update!(password: password)
  end
end
