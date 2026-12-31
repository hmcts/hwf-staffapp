# coding: utf-8

require 'rails_helper'

RSpec.describe Users::InvitationsController do
  render_views

  let(:office) { create(:office) }
  let(:admin_user) { create(:admin_user, office: office) }
  let(:manager_user) { create(:manager, office: office) }
  let(:user) { build(:user) }
  let(:user_email) { user.email }

  let(:invitation) do
    {
      name: user.name,
      email: user_email,
      office_id: office.id
    }
  end

  let(:manager_invitation) { invitation.merge!(role: 'manager') }
  let(:admin_invitation) { invitation.merge(role: 'admin') }

  let(:invited_user) { User.where(email: user.email).first }
  let(:user_invite_mailer) { instance_double(ActionMailer::MessageDelivery, deliver_now: true) }

  before {
    request.env["devise.mapping"] = Devise.mappings[:user]
    allow(NotifyMailer).to receive_messages(user_invite: user_invite_mailer)
  }

  context 'Manager user' do
    describe 'POST #create' do

      before { sign_in manager_user }

      describe 'does allow you to invite managers as a manager' do
        before { post :create, params: { user: manager_invitation } }

        it { expect(invited_user['email']).to eq user.email }
        it { expect(invited_user['invited_by_id']).to eq manager_user.id }
        it { expect(assigns(:roles)).to eq(['user', 'manager', 'reader']) }

      end

      context 'when manager tries to invite an admin' do
        it 'raises Pundit error' do
          expect {
            bypass_rescue
            post :create, params: { user: admin_invitation }
          }.to raise_error Pundit::NotAuthorizedError
        end
      end

      context 'when manager invites a deleted user' do
        let(:old_password) { 'old-password-123' }
        let(:deleted_user) do
          create(:deleted_user, email: user.email, role: 'admin', office: create(:office),
                                password: old_password, invitation_accepted_at: 1.year.ago)
        end

        before { deleted_user }

        it 'restores the same account with the submitted role and office' do
          post :create, params: { user: manager_invitation }
          expect(invited_user).to have_attributes(id: deleted_user.id, role: 'manager', office_id: office.id,
                                                  name: user.name, invited_by_id: manager_user.id)
          expect(response).to redirect_to(users_path)
        end

        it 'emails a working invitation' do
          post :create, params: { user: manager_invitation }
          expect(NotifyMailer).to have_received(:user_invite) do |restored|
            expect(User.find_by_invitation_token(restored.raw_invitation_token, true)).to eq deleted_user
          end
        end

        it 'stops the old password from working' do
          post :create, params: { user: manager_invitation }
          expect(invited_user).not_to be_valid_password(old_password)
          expect(Devise::Encryptor.compare(User, invited_user.encrypted_password, old_password)).to be false
        end

        it 'finds the account when the email has spaces and capitals' do
          post :create, params: { user: manager_invitation.merge(email: " #{user.email.upcase} ") }
          expect(invited_user.id).to eq deleted_user.id
        end

        it 'does not allow the admin role' do
          expect {
            bypass_rescue
            post :create, params: { user: admin_invitation }
          }.to raise_error Pundit::NotAuthorizedError
          expect(invited_user).to be_nil
        end

        it 'keeps the account deleted when the details are not valid' do
          post :create, params: { user: manager_invitation.merge(name: '') }
          expect(invited_user).to be_nil
          expect(NotifyMailer).not_to have_received(:user_invite)
          expect(flash[:alert]).to eq I18n.t('devise.invitations.invitation_failed')
        end
      end
    end

    describe 'POST #create for an email that already has an account' do
      before { sign_in manager_user }

      shared_examples 'a refused invitation' do
        it 'does not change the account' do
          expect {
            post :create, params: { user: existing_invitation }
          }.not_to(change { existing_user.reload.attributes })
        end

        it 'shows an error on the form' do
          post :create, params: { user: existing_invitation }
          expect(response).to render_template(:new)
          expect(assigns(:user).errors[:email]).to be_present
          expect(NotifyMailer).not_to have_received(:user_invite)
        end
      end

      context 'when the account is in another office' do
        let!(:existing_user) { create(:admin_user, office: create(:office)) }
        let(:existing_invitation) { manager_invitation.merge(email: existing_email) }

        context 'with the same email' do
          let(:existing_email) { existing_user.email }
          it_behaves_like 'a refused invitation'
        end

        context 'with spaces and capitals in the email' do
          let(:existing_email) { " #{existing_user.email.upcase} " }
          it_behaves_like 'a refused invitation'
        end
      end

      context 'when managers use their own email' do
        let(:existing_user) { manager_user }
        let(:existing_invitation) { manager_invitation.merge(email: manager_user.email) }

        it_behaves_like 'a refused invitation'

        it 'does not let them become an admin' do
          expect {
            bypass_rescue
            post :create, params: { user: existing_invitation.merge(role: 'admin') }
          }.to raise_error Pundit::NotAuthorizedError
          expect(manager_user.reload.role).to eq 'manager'
        end
      end
    end

    context 'Admin user' do
      describe 'POST #create' do

        before { sign_in admin_user }

        describe 'does allow you to invite managers as an admin' do
          before { post :create, params: { user: manager_invitation } }

          it { expect(invited_user['email']).to eq user.email }
          it { expect(invited_user['invited_by_id']).to eq admin_user.id }
        end

        describe 'does allow admins to invite admins' do
          before { post :create, params: { user: admin_invitation } }

          it { expect(invited_user['email']).to eq user.email }
          it { expect(invited_user['invited_by_id']).to eq admin_user.id }

          it {
            invited_user = User.last
            allow(User).to receive(:invite!).and_return invited_user
            expect(NotifyMailer).to have_received(:user_invite).with(invited_user)
          }
        end
      end
    end
  end
end
