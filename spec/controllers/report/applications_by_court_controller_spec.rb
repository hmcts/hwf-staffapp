require 'rails_helper'

RSpec.describe Report::ApplicationsByCourtController do

  let(:admin)     { create(:admin_user) }
  let(:date_from) { { day: "01", month: "01", year: "2015" } }
  let(:date_to) { { day: "31", month: "12", year: "2015" } }
  let(:dates) {
    { day_date_from: '01',
      month_date_from: '01',
      year_date_from: '2015',
      day_date_to: '31',
      month_date_to: '12',
      year_date_to: '2015',
      entity_code: entity_code }
  }
  let(:entity_code) { office.id }
  let(:office) { create(:office, entity_code: 'GE401') }
  let(:hmrc_office) { create(:office, entity_code: Settings.evidence_check.hmrc.office_entity_code) }

  context 'as an admin' do
    before { sign_in admin }

    describe 'GET #show' do
      before { get :show }

      it { expect(response).to have_http_status(:success) }
      it { expect(response).to render_template('reports/applications_by_court_report') }
      it { expect(assigns(:form)).to be_a(Forms::FinanceReport) }
    end

    describe 'PUT #data_export' do

      subject { response }

      context 'with invalid data - nil date from' do
        let(:dates) {
          { day_date_from: nil,
            month_date_from: nil,
            year_date_from: nil,
            day_date_to: '31',
            month_date_to: '12',
            year_date_to: '2015' }
        }

        before { put :data_export, params: { forms_finance_report: dates } }

        it { is_expected.to have_http_status(:success) }

        it { is_expected.to render_template 'reports/applications_by_court_report' }
      end

      context 'when neither an office nor all offices is selected' do
        before {
          allow(Views::Reports::ApplicationsByCourtExport).to receive(:new)
          put :data_export, params: { forms_finance_report: dates.merge(all_offices: '0', entity_code: '') }
        }

        it { is_expected.to render_template 'reports/applications_by_court_report' }
        it { expect(assigns(:form).errors[:entity_code]).to eq ['Please select a court name'] }
        it { expect(Views::Reports::ApplicationsByCourtExport).not_to have_received(:new) }
      end

      context 'income claims builder' do
        let(:dates) {
          { day_date_from: '01',
            month_date_from: '01',
            year_date_from: '2015',
            day_date_to: '31',
            month_date_to: '12',
            year_date_to: '2015',
            entity_code: office.id }
        }
        it 'does something' do
          allow(Views::Reports::ApplicationsByCourtExport).to receive(:new).and_return([])
          put :data_export, params: { forms_finance_report: dates }
          expect(Views::Reports::ApplicationsByCourtExport).to have_received(:new).with(date_from, date_to, office.id.to_s)
        end
      end

      context 'HMRC export with valid data - both from and to dates' do
        let(:entity_code) { hmrc_office.id }
        before {
          allow(Views::Reports::ApplicationsByCourtExport).to receive(:new).and_return([])
          put :data_export, params: { forms_finance_report: dates }
        }

        it { is_expected.to have_http_status(:success) }

      end
      context 'with valid data - both from and to dates' do
        before {
          allow(Views::Reports::ApplicationsByCourtExport).to receive(:new).and_return([])
          put :data_export, params: { forms_finance_report: dates }
        }

        it { is_expected.to have_http_status(:success) }

        context 'ccmcc office' do
          it 'sets the filename' do
            expect(response.headers['Content-Disposition']).to include("help-with-fees-#{entity_code}-applications-by-court-extract-")
          end
        end

        it 'sets the file type' do
          expect(response.headers['Content-Type']).to include('text/csv')
        end
      end
    end

    context 'with valid data - both from and to dates' do
      before {
        allow(ApplicationsByCourtExportJob).to receive(:perform_later)
        put :data_export, params: { forms_finance_report: dates }
      }

      let(:dates) {
        { day_date_from: '01',
          month_date_from: '01',
          year_date_from: '2020',
          day_date_to: '31',
          month_date_to: '12',
          year_date_to: '2022',
          entity_code: office.id,
          all_offices: true }
      }

      it { expect(flash[:notice]).to eq('Applications for all offices in progress. You should receive an email with a download link in a few minutes. If not please contact technical support.') }

      it "run export in delayed job" do
        from = { day: "01", month: "01", year: "2020" }
        to = { day: "31", month: "12", year: "2022" }
        expect(ApplicationsByCourtExportJob).to have_received(:perform_later).with(from: from, to: to, user_id: admin.id, court_id: office.id.to_s, all_offices: "true")
      end
    end
  end
end
