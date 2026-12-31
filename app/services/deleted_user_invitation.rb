class DeletedUserInvitation
  def initialize(user, attributes, invited_by)
    @user = user
    @attributes = attributes
    @invited_by = invited_by
  end

  # The old role, office and password must not come back with the account
  def call
    @user.assign_attributes(@attributes.slice(:name, :role, :office_id))
    @user.assign_attributes(
      deleted_at: nil,
      jurisdiction_id: nil,
      invitation_accepted_at: nil,
      password: Devise.friendly_token(40)
    )
    @user.invite!(@invited_by) { |user| user.skip_invitation = true }
    @user
  end
end
