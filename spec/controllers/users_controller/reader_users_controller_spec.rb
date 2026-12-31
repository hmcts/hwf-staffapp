require 'rails_helper'

RSpec.describe UsersController do
  render_views

  let(:office) { create(:office) }
  let(:other_office) { create(:office) }
  let(:jurisdiction) { office.jurisdictions.first }
  let(:reader) { create(:reader, office: office, jurisdiction: jurisdiction) }

  before { sign_in reader }

  describe 'PUT #update of their own account' do
    it 'allows the name to change' do
      put :update, params: { id: reader.id, user: { name: 'New Name' } }
      expect(reader.reload.name).to eq 'New Name'
    end

    it 'does not allow the office to change' do
      expect {
        bypass_rescue
        put :update, params: { id: reader.id, user: { office_id: other_office.id } }
      }.to raise_error Pundit::NotAuthorizedError
      expect(reader.reload.office).to eq office
    end

    it 'does not allow the jurisdiction to change' do
      expect {
        bypass_rescue
        put :update, params: { id: reader.id, user: { jurisdiction_id: office.jurisdictions.last.id } }
      }.to raise_error Pundit::NotAuthorizedError
      expect(reader.reload.jurisdiction).to eq jurisdiction
    end
  end

  describe 'PUT #update of their own account as a user' do
    let(:user) { create(:user, office: office) }

    it 'still allows the office to change' do
      sign_in user
      put :update, params: { id: user.id, user: { office_id: other_office.id } }
      expect(user.reload.office).to eq other_office
    end
  end
end
