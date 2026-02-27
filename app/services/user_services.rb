class UserServices
  def create_user(params:)
    UserQuery.new.create(params)
  end

  def get_all
    UserQuery.new.all
  end

  def delete_user(user_id:)
    user = UserQuery.new.find(user_id)
    UserQuery.new.destroy(user)
  end

  def current_user(user_id:)
    UserQuery.new.current_user(user_id)
  end

  def update_password(current_user:, params:)
    old_password = params[:old_password]
    new_password = params[:new_password]
    confirm_password = params[:new_password_confirmation]

    if new_password != confirm_password
      raise ApiErrors::BadRequestError.new("New password and confirmation do not match.")
    end

    if current_user.valid_password?(old_password) == false
      raise ApiErrors::UnauthorizedError.new("Incorrect old password.")
    end

    if new_password.length < 6
      raise ApiErrors::BadRequestError.new("Password must be at least 6 characters.")
    end

    UserQuery.new.update_password(current_user, new_password)
  end
end
