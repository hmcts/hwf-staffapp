require 'rails_helper'

RSpec.describe BusinessEntitiesController do
  let!(:office) { create(:office) }
  let(:admin) { create(:admin, office: office) }
  let(:jurisdiction) { create(:jurisdiction) }

  describe 'GET #index' do
    subject { response }
    before do
      sign_in admin
      get :index, params: { office_id: office.id }
    end

    it { is_expected.to have_http_status(:success) }

    it { is_expected.to render_template(:index) }

    it 'assigns the @jurisdictions variable' do
      expect(assigns(:jurisdictions).count).to be 3
    end
  end

  describe 'GET #index with HTML in the email of a manager' do
    render_views

    it 'escapes the email' do
      create(:business_entity, office: office, jurisdiction: office.jurisdictions.first)
      create(:manager, office: office, email: "'><svg/onload=x>@justice.gov.uk")
      sign_in admin
      get :index, params: { office_id: office.id }

      expect(response.body).to have_css('.govuk-warning-text a', text: 'Managers')
      expect(response.body).to have_no_css('.govuk-warning-text svg')
    end
  end

  describe 'GET #new' do
    subject { response }

    let(:business_entity) { create(:business_entity, office: office, jurisdiction: jurisdiction) }
    let(:jurisdiction) { create(:jurisdiction) }

    before { sign_in admin }

    describe 'when an unused jurisdiction parameter is provided' do
      before { get :new, params: { office_id: office.id, jurisdiction_id: jurisdiction.id } }

      it { is_expected.to have_http_status(:success) }

      it { is_expected.to render_template(:new) }

      it 'assigns the @business_entity variable' do
        expect(assigns(:business_entity)).to be_a_new BusinessEntity
      end
    end

    describe 'when an used jurisdiction parameter is provided' do
      before { get :new, params: { office_id: office.id, jurisdiction_id: business_entity.jurisdiction.id } }

      it { is_expected.to have_http_status(:redirect) }

      it { is_expected.to redirect_to(office_business_entities_path) }

    end

    describe 'when a jursidiction parameter is not provided' do
      before { get :new, params: { office_id: office.id } }

      it { is_expected.to have_http_status(:redirect) }

      it { is_expected.to redirect_to(office_business_entities_path) }
    end
  end

  describe 'POST #create' do
    subject { response }

    let(:jurisdiction) { create(:jurisdiction) }
    let(:params) { { office_id: office.id, jurisdiction_id: jurisdiction.id, business_entity: { name: 'test - jurisdiction', be_code: 'code', sop_code: code } } }

    before do
      sign_in admin
      post :create, params: params
    end

    describe 'with the correct parameters' do
      let(:code) { '321654' }

      it { is_expected.to have_http_status(:redirect) }

      it { is_expected.to redirect_to(office_business_entities_path) }
    end

    describe 'with the incorrect parameters' do
      let(:code) { '' }

      it { is_expected.to have_http_status(:success) }

      it { is_expected.to render_template(:new) }
    end
  end

  describe 'GET #edit' do
    subject { response }

    let(:business_entity) { create(:business_entity, office: office, jurisdiction: jurisdiction) }

    before do
      sign_in admin
      get :edit, params: { office_id: office.id, id: business_entity.id }
    end

    it { is_expected.to have_http_status(:success) }

    it { is_expected.to render_template(:edit) }

    it 'assigns the @business_entity variable' do
      expect(assigns(:business_entity)).to be_a BusinessEntity
    end
  end

  describe 'PUT #update' do
    subject { response }

    let(:business_entity) { create(:business_entity, office: office, jurisdiction: jurisdiction) }
    let(:params) { { name: 'Digital - Family', be_code: 'code', sop_code: code } }

    before do
      sign_in admin
      put :update, params: { office_id: office.id, id: business_entity.id, business_entity: params }
    end

    describe 'with the correct parameters' do
      let(:code) { '321654' }

      it { is_expected.to have_http_status(:redirect) }

      it { is_expected.to redirect_to(office_business_entities_path) }
    end

    describe 'with the incorrect parameters' do
      let(:code) { '' }

      it { is_expected.to have_http_status(:success) }

      it { is_expected.to render_template(:edit) }
    end
  end

  describe 'GET #deactivate' do
    subject { response }

    let(:business_entity) { create(:business_entity, office: office, jurisdiction: jurisdiction) }

    before do
      sign_in admin
      get :deactivate, params: { office_id: office.id, id: business_entity.id }
    end

    it { is_expected.to have_http_status(:success) }

    it { is_expected.to render_template(:deactivate) }

    it 'assigns the @business_entity variable' do
      expect(assigns(:business_entity)).to eq business_entity
    end
  end

  describe 'POST #confirm_deactivate' do
    subject { response }

    let(:business_entity) { create(:business_entity, office: office, jurisdiction: jurisdiction) }

    before do
      sign_in admin
      post :confirm_deactivate, params: { office_id: office.id, id: business_entity.id }
    end

    it { is_expected.to have_http_status(:redirect) }

    it { is_expected.to redirect_to(office_business_entities_path) }
  end
end
