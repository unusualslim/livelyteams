class Admin::UsersController < ApplicationController
  before_action :require_internal_admin!
  before_action :set_user, only: [:edit, :update, :toggle_active]

  def index
    @users = User.includes(team_members: [:team, :role]).order(:last_name, :first_name)
  end

  def new
    @user = User.new
    load_teams_and_roles
  end

  def create
    @user = User.new(user_params)
    @user.password = generated_password

    if @user.save
      assign_team_and_role!(@user)
      redirect_to admin_users_path, notice: "User created successfully."
    else
      load_teams_and_roles
      render :new
    end
  end

  def edit
    load_teams_and_roles
  end

  def update
    if @user.update(user_update_params)
      assign_team_and_role!(@user)
      redirect_to admin_users_path, notice: "User updated successfully."
    else
      load_teams_and_roles
      render :edit
    end
  end

  def toggle_active
    @user.update!(active: !@user.active?)
    status = @user.active? ? "activated" : "deactivated"
    redirect_to admin_users_path, notice: "#{@user.full_name.presence || @user.email} #{status}."
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def require_internal_admin!
    unless current_user&.role_names&.include?("internal_admin")
      redirect_to root_path, alert: "Not authorized."
    end
  end

  def user_params
    params.require(:user).permit(:first_name, :last_name, :email, :phone_number)
  end

  def user_update_params
    params.require(:user).permit(:first_name, :last_name, :email, :phone_number)
  end

  def assign_team_and_role!(user)
    team_id = params[:user][:team_id]
    role_id = params[:user][:role_id]
    return unless team_id.present? && role_id.present?

    tm = user.team_members.first
    if tm
      tm.update!(team_id: team_id, role_id: role_id)
    else
      user.team_members.create!(team_id: team_id, role_id: role_id)
    end
  end

  def load_teams_and_roles
    @teams = Team.order(:name)
    @roles = Role.where(role: ["internal_admin", "internal_user", "external_admin", "external_user"]).order(:role)
  end

  def generated_password
    SecureRandom.hex(20)
  end
end
