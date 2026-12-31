module Users
  class InvitationsController < Devise::InvitationsController
    respond_to :html
    before_action :build_invite_lookup_lists, only: [:new, :create]

    skip_before_action :authenticate_user!, only: [:edit, :update, :destroy]
    skip_after_action :verify_authorized, only: [:edit, :update, :destroy]

    def new
      @user = User.new
      authorize @user

      render :new
    end

    def create
      @user = User.new(invite_params)
      authorize @user

      if existing_user && !existing_user.deleted?
        @user.errors.add(:email, :taken)
        render :new
      else
        send_invitation

        redirect_to users_path
      end
    end

    private

    def send_invitation
      @user = existing_user ? invite_deleted_user : invite_new_user

      if @user.errors.any?
        flash[:alert] = t('devise.invitations.invitation_failed')
      else
        NotifyMailer.user_invite(@user).deliver_now
        update_invitation_time
      end
    end

    def invite_new_user
      User.invite!(invite_params, current_user) do |u|
        u.skip_invitation = true
      end
    end

    def invite_deleted_user
      DeletedUserInvitation.new(existing_user, invite_params, current_user).call
    end

    def update_invitation_time
      if @user.update(invitation_sent_at: Time.zone.now)
        flash[:notice] = t('devise.invitations.send_instructions', email: @user.email)
      else
        flash[:alert] = t('devise.invitations.invitation_failed')
      end
    end

    def build_invite_lookup_lists
      @roles = if current_user.admin?
                 User::ROLES
               else
                 ['user', 'manager', 'reader']
               end
      @offices = Office.order(:name)
    end

    def invite_params
      params.require(:user).permit(:email, :role, :name, :office_id)
    end

    def existing_user
      @existing_user ||= User.with_deleted.find_by(email: normalised_email)
    end

    def normalised_email
      invite_params[:email].to_s.strip.downcase
    end
  end
end
