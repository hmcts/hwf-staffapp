# frozen_string_literal: true

require 'rails_helper'

# rubocop:disable RSpec/LetSetup
RSpec.describe Views::Reports::PowerBiNewExport do
  subject(:report) { described_class.new(start_date, end_date) }

  let(:office) { create(:office) }
  let(:business_entity) { create(:business_entity) }
  let(:start_date) { (Time.zone.today - 1.month).to_s }
  let(:end_date) { (Time.zone.today + 1.month).to_s }

  after do
    FileUtils.rm_f(report.zipfile_path) if report.zipfile_path && File.exist?(report.zipfile_path)
  end

  describe '#export1 (processed only by decision_date)' do
    context 'with processed application' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity, decision_date: Time.zone.now)
      end

      it 'generates a zip file' do
        report.export1
        expect(File.exist?(report.zipfile_path)).to be true
      end

      it 'includes processed applications with reference' do
        report.export1
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
        expect(row['HwF reference number']).to eq(application.reference)
      end

      it 'shows N/A for passed on re-opening benefits when the evidence was not reviewed' do
        report.export1
        row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id }

        expect(row['Passed on re-opening benefits']).to eq('N/A')
      end

      context 'when the benefit evidence was reviewed' do
        before { create(:appeal, application: application, correct: true) }

        it 'shows the latest review result next to benefits granted' do
          report.export1
          row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id }

          expect(row['Passed on re-opening benefits']).to eq('true')
          expect(row.headers.index('Passed on re-opening benefits')).to eq(row.headers.index('Benefits granted?') + 1)
        end
      end
    end

    context 'with waiting_for_evidence application' do
      let!(:application) do
        create(:application_full_remission, :waiting_for_evidence_state,
               office: office, business_entity: business_entity, decision_date: Time.zone.now)
      end

      it 'excludes waiting_for_evidence applications' do
        report.export1
        csv_content = read_csv_from_zip

        expect(csv_content).to be_empty
      end
    end

    context 'with created application' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity, decision_date: Time.zone.now)
      end

      it 'excludes created applications' do
        report.export1
        csv_content = read_csv_from_zip

        expect(csv_content).to be_empty
      end
    end
  end

  # RST-7882: the six DWP benefit check columns, shared with the other exports. See CHANGELOG.md
  describe 'DWP benefit check columns' do
    before { allow(Settings).to receive(:dwp_api_enabled).and_return(true) }
    let(:columns) { ['Benefit checker response?', 'Benefit checker errors', 'Date of death', 'Benefit type', 'Benefit status', 'Take home pay'] }
    let!(:application) do
      app = create(:application_full_remission, :processed_state, office: office, business_entity: business_entity,
                                                                  application_type: 'benefit', benefits: true)
      app.detail.update!(date_received: 2.weeks.ago)
      app
    end

    def benefit_columns(id)
      report.export2
      read_csv_from_zip.find { |r| r['Id'].to_i == id }.values_at(*columns)
    end

    it 'exports what the DWP check decided on' do
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp',
                             benefit_types: 'universal_credit', claim_status: 'active', take_home_pay: 449_528)

      expect(benefit_columns(application.id)).to eq(['Yes', 'N/A', 'N/A', 'universal_credit', 'active', '4495'])
    end

    it 'exports a flagged date of death' do
      create(:benefit_check, applicationable: application, dwp_result: 'No', checker: 'dwp', date_of_death: Date.new(2026, 9, 20))

      expect(benefit_columns(application.id).values_at(0, 2)).to eq(['No', '2026-09-20'])
    end

    it 'exports LAA for a check made through the old checker' do
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: nil)

      expect(benefit_columns(application.id)).to eq(['LAA'] * 6)
    end

    it 'exports N/A when there was no check' do
      expect(benefit_columns(application.id)).to eq(['N/A'] * 6)
    end

    # Hidden until the DWP check is switched on. See CHANGELOG.md
    context 'when the DWP check is switched off' do
      before { allow(Settings).to receive(:dwp_api_enabled).and_return(false) }

      it 'leaves the columns out' do
        report.export2
        headers = read_csv_from_zip.headers

        expect(headers).not_to include(*columns)
        expect(headers.last).to eq('HMRC request date range')
      end
    end

    it 'exports the check made on an unlinked online application' do
      online_application = create(:online_application, date_received: Time.zone.today, reference: 'HWF-OA1-DWP', benefits: true)
      create(:benefit_check, applicationable: online_application, dwp_result: 'Yes', checker: 'dwp',
                             benefit_types: 'pensions_credit', claim_status: 'active')

      expect(benefit_columns(online_application.id)).to eq(['Yes', 'N/A', 'N/A', 'pensions_credit', 'active', 'N/A'])
    end
  end

  describe '#export2 (all states by date_received)' do
    context 'with processed application' do
      let!(:application) do
        app = create(:application_full_remission, :processed_state,
                     office: office, business_entity: business_entity, created_at: 6.months.ago)
        app.detail.update!(date_received: 2.weeks.ago)
        app
      end

      it 'includes processed applications' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with waiting_for_evidence application' do
      let!(:application) do
        app = create(:application_full_remission, :waiting_for_evidence_state,
                     office: office, business_entity: business_entity, created_at: 6.months.ago)
        app.detail.update!(date_received: 1.week.ago)
        app
      end

      it 'includes waiting_for_evidence applications' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with waiting_for_part_payment application' do
      let!(:application) do
        create(:application_full_remission, :waiting_for_part_payment_state,
               office: office, business_entity: business_entity)
      end

      it 'includes waiting_for_part_payment applications' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with created application' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity)
      end

      it 'includes created applications' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with application missing date_received' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity)
      end

      before do
        application.detail.update!(date_received: nil)
      end

      it 'excludes the application' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_nil
      end
    end

    context 'with unlinked online_application with date_received' do
      let!(:online_application) do
        create(:online_application, date_received: Time.zone.today,
                                    fee: 300, form_name: 'EX160',
                                    reference: 'HWF-OA1-TEST')
      end

      it 'includes the online application with reference' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == online_application.id }

        expect(row).to be_present
        expect(row['HwF reference number']).to eq('HWF-OA1-TEST')
        expect(row['Source']).to eq('digital')
      end
    end

    context 'with unlinked online_application without date_received' do
      let!(:online_application) do
        create(:online_application, date_received: nil)
      end

      it 'excludes the online application' do
        report.export2
        csv_content = read_csv_from_zip

        expect(csv_content).to be_empty
      end
    end

    context 'with linked online_application (no duplicates)' do
      let!(:online_application) do
        create(:online_application, date_received: Time.zone.today,
                                    fee: 300, form_name: 'EX160')
      end
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity,
               online_application: online_application)
      end

      it 'includes only one row for the linked application' do
        report.export2
        csv_content = read_csv_from_zip

        expect(csv_content.size).to eq(1)
        expect(csv_content.first['Id'].to_i).to eq(application.id)
      end
    end
  end

  describe '#export2_by_created_at (all states by created_at)' do
    context 'with a created application that has no date_received' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity, created_at: Time.zone.now)
      end

      before { application.detail.update!(date_received: nil) }

      it 'includes it (filtered on created_at, all states, date_received not required)' do
        report.export2_by_created_at
        row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with an application created outside the range but received inside it' do
      let!(:application) do
        app = create(:application_full_remission, :processed_state,
                     office: office, business_entity: business_entity, created_at: 6.months.ago)
        app.detail.update!(date_received: 1.week.ago)
        app
      end

      it 'excludes it (created_at is the filter, not date_received)' do
        report.export2_by_created_at
        row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_nil
      end
    end

    context 'with an unlinked online_application created in range without date_received' do
      let!(:online_application) do
        create(:online_application, date_received: nil, created_at: Time.zone.now,
                                    fee: 300, form_name: 'EX160', reference: 'HWF-OA2-TEST')
      end

      it 'includes the online application by its created_at' do
        report.export2_by_created_at
        row = read_csv_from_zip.find { |r| r['Id'].to_i == online_application.id }

        expect(row).to be_present
        expect(row['HwF reference number']).to eq('HWF-OA2-TEST')
      end
    end

    # Blank shows as N/A, as in Power BI exports 1 and 3. See CHANGELOG.md
    context 'when there is no evidence check' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity, created_at: Time.zone.now)
      end
      let!(:online_application) do
        create(:online_application, created_at: Time.zone.now, fee: 300, form_name: 'EX160', reference: 'HWF-OA3-TEST')
      end

      before { report.export2_by_created_at }

      it 'shows N/A as the DB evidence check type of an application' do
        row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id && r['HwF reference number'] != 'HWF-OA3-TEST' }

        expect(row['DB evidence check type']).to eq('N/A')
      end

      it 'shows N/A as the DB evidence check type of an unlinked online application' do
        row = read_csv_from_zip.find { |r| r['HwF reference number'] == 'HWF-OA3-TEST' }

        expect(row['DB evidence check type']).to eq('N/A')
      end
    end

    context 'when there is an evidence check' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity, created_at: Time.zone.now)
      end

      before do
        create(:evidence_check, application: application, check_type: 'random')
        report.export2_by_created_at
      end

      it 'shows its check type' do
        row = read_csv_from_zip.find { |r| r['Id'].to_i == application.id }

        expect(row['DB evidence check type']).to eq('random')
      end
    end
  end

  describe '#export3 (waiting states only by date_received)' do
    context 'with waiting_for_evidence application' do
      let!(:application) do
        app = create(:application_full_remission, :waiting_for_evidence_state,
                     office: office, business_entity: business_entity, created_at: 6.months.ago)
        app.detail.update!(date_received: 2.weeks.ago)
        app
      end

      it 'generates a zip file' do
        report.export3
        expect(File.exist?(report.zipfile_path)).to be true
      end

      it 'includes waiting_for_evidence applications' do
        report.export3
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with waiting_for_part_payment application' do
      let!(:application) do
        app = create(:application_full_remission, :waiting_for_part_payment_state,
                     office: office, business_entity: business_entity, created_at: 6.months.ago)
        app.detail.update!(date_received: 1.week.ago)
        app
      end

      it 'includes waiting_for_part_payment applications' do
        report.export3
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row).to be_present
      end
    end

    context 'with processed application' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity)
      end

      it 'excludes processed applications' do
        report.export3
        csv_content = read_csv_from_zip

        expect(csv_content).to be_empty
      end
    end

    context 'with created application' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity)
      end

      it 'excludes created applications' do
        report.export3
        csv_content = read_csv_from_zip

        expect(csv_content).to be_empty
      end
    end
  end

  describe 'excluded offices' do
    let!(:digital_office) { create(:office, name: 'Digital') }
    let!(:hmcts_office) { create(:office, name: 'HMCTS HQ Team') }

    context 'with application from Digital office' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: digital_office, business_entity: business_entity,
               decision_date: Time.zone.now)
      end

      it 'excludes from export1' do
        report.export1
        csv_content = read_csv_from_zip
        expect(csv_content).to be_empty
      end

      it 'excludes from export2' do
        report.export2
        csv_content = read_csv_from_zip
        expect(csv_content).to be_empty
      end
    end

    context 'with application from HMCTS HQ Team office' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: hmcts_office, business_entity: business_entity,
               decision_date: Time.zone.now)
      end

      it 'excludes from export1' do
        report.export1
        csv_content = read_csv_from_zip
        expect(csv_content).to be_empty
      end

      it 'excludes from export2' do
        report.export2
        csv_content = read_csv_from_zip
        expect(csv_content).to be_empty
      end
    end
  end

  describe 'evidence check data' do
    let!(:application) do
      create(:application_part_remission,
             office: office, business_entity: business_entity,
             income: 500, state: :waiting_for_evidence)
    end
    let!(:evidence_check) do
      create(:evidence_check, application: application,
                              income: 1200,
                              outcome: 'part',
                              check_type: 'random',
                              income_check_type: 'hmrc',
                              hmrc_income_used: 1150.50,
                              completed_at: 1.day.ago)
    end

    it 'includes evidence check income as post evidence income' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['Post evidence income']).to eq('1200')
    end

    it 'includes evidence check outcome' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['Evidence check outcome']).to eq('part')
    end

    it 'includes DB evidence check type' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['DB evidence check type']).to eq('random')
    end

    it 'includes DB income check type' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['DB income check type']).to eq('hmrc')
    end

    it 'includes HMRC total income' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['HMRC total income']).to eq('1150.5')
    end

    it 'marks evidence checked as yes' do
      report.export2
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['Evidence checked?']).to eq('yes')
    end
  end

  describe 'status column' do
    context 'with processed application' do
      let!(:application) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity,
               decision_date: Time.zone.now, completed_at: 1.day.ago)
      end

      it 'returns Completed' do
        report.export1
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).to eq('Completed')
      end
    end

    context 'with waiting_for_evidence application' do
      let!(:application) do
        create(:application_full_remission, :waiting_for_evidence_state,
               office: office, business_entity: business_entity)
      end

      it 'returns Waiting for evidence' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).to eq('Waiting for evidence')
      end
    end

    context 'with waiting_for_part_payment application' do
      let!(:application) do
        create(:application_full_remission, :waiting_for_part_payment_state,
               office: office, business_entity: business_entity)
      end

      it 'returns Waiting for part-payment' do
        report.export3
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).to eq('Waiting for part-payment')
      end
    end

    context 'with deleted application' do
      let!(:application) do
        create(:application_full_remission, :deleted_state,
               office: office, business_entity: business_entity)
      end

      it 'returns Deleted' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).to eq('Deleted')
      end
    end

    context 'when online application is picked up by staff but not completed' do
      let!(:online_application) do
        create(:online_application, date_received: Time.zone.today,
                                    fee: 300, form_name: 'EX160',
                                    reference: 'HWF-OA3-TEST')
      end
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity,
               online_application: online_application,
               completed_at: nil)
      end

      before do
        # In production, details.refund is NULL when staff picks up an online app
        # but the refund data is on the online_application itself
        application.detail.update!(refund: nil)
      end

      it 'returns Unprocessed (falls back to online_application refund)' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).to eq('Unprocessed')
      end
    end

    context 'with paper application missing refund data' do
      let!(:application) do
        create(:application_full_remission,
               office: office, business_entity: business_entity,
               completed_at: nil)
      end

      before do
        application.detail.update!(refund: nil)
      end

      it 'does not return Unprocessed' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == application.id }

        expect(row['Status']).not_to eq('Unprocessed')
      end
    end

    context 'when unlinked online application has date_received and refund' do
      let!(:online_application) do
        create(:online_application, date_received: Time.zone.today,
                                    fee: 300, form_name: 'EX160',
                                    reference: 'HWF-OA2-TEST')
      end

      it 'returns Unprocessed' do
        report.export2
        csv_content = read_csv_from_zip
        row = csv_content.find { |r| r['Id'].to_i == online_application.id }

        expect(row['Status']).to eq('Unprocessed')
      end
    end
  end

  describe 'running export2 then export3 on the same instance' do
    let!(:online_application) do
      create(:online_application, date_received: Time.zone.today,
                                  fee: 300, form_name: 'EX160',
                                  reference: 'HWF-REUSE-TEST')
    end
    let!(:application) do
      create(:application_full_remission, :waiting_for_evidence_state,
             office: office, business_entity: business_entity)
    end

    it 'export3 does not include unlinked online applications from export2' do
      report.export2
      FileUtils.rm_f(report.zipfile_path)

      report.export3
      csv_content = read_csv_from_zip
      online_app_row = csv_content.find { |r| r['HwF reference number'] == 'HWF-REUSE-TEST' }

      expect(online_app_row).to be_nil
      expect(csv_content.size).to eq(1)
      expect(csv_content.first['Id'].to_i).to eq(application.id)
    end
  end

  describe 'file names' do
    let(:other_report) { described_class.new(start_date, end_date) }

    after { FileUtils.rm_f(other_report.zipfile_path) if other_report.zipfile_path }

    it 'gives two exports run in the same second different files' do
      freeze_time do
        report.export2
        other_report.export2
      end

      expect(report.zipfile_path).not_to eq(other_report.zipfile_path)
    end
  end

  describe 'ordering' do
    context 'export1 orders by decision_date' do
      let!(:older_app) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity,
               decision_date: 2.weeks.ago)
      end
      let!(:newer_app) do
        create(:application_full_remission, :processed_state,
               office: office, business_entity: business_entity,
               decision_date: 1.week.ago)
      end

      it 'returns applications ordered by decision_date' do
        report.export1
        csv_content = read_csv_from_zip
        ids = csv_content.map { |r| r['Id'].to_i }

        expect(ids).to eq([older_app.id, newer_app.id])
      end
    end

    context 'export2 orders by date_received' do
      let!(:older_app) do
        app = create(:application_full_remission, :processed_state,
                     office: office, business_entity: business_entity, created_at: 1.day.ago)
        app.detail.update!(date_received: 2.weeks.ago)
        app
      end
      let!(:newer_app) do
        app = create(:application_full_remission, :processed_state,
                     office: office, business_entity: business_entity, created_at: 2.days.ago)
        app.detail.update!(date_received: 1.week.ago)
        app
      end

      it 'returns applications ordered by date_received not created_at' do
        report.export2
        csv_content = read_csv_from_zip
        ids = csv_content.map { |r| r['Id'].to_i }

        expect(ids).to eq([older_app.id, newer_app.id])
      end
    end

    context 'export3 orders by date_received' do
      let!(:older_app) do
        app = create(:application_full_remission, :waiting_for_evidence_state,
                     office: office, business_entity: business_entity, created_at: 1.day.ago)
        app.detail.update!(date_received: 2.weeks.ago)
        app
      end
      let!(:newer_app) do
        app = create(:application_full_remission, :waiting_for_part_payment_state,
                     office: office, business_entity: business_entity, created_at: 2.days.ago)
        app.detail.update!(date_received: 1.week.ago)
        app
      end

      it 'returns applications ordered by date_received not created_at' do
        report.export3
        csv_content = read_csv_from_zip
        ids = csv_content.map { |r| r['Id'].to_i }

        expect(ids).to eq([older_app.id, newer_app.id])
      end
    end
  end

  describe 'reading rows from the database' do
    let!(:applications) do
      Array.new(5) do
        create(:application_full_remission, office: office, business_entity: business_entity,
                                            created_at: Time.zone.now)
      end
    end

    before { stub_const("#{described_class}::FETCH_SIZE", 2) }

    it 'runs the export query once instead of paging with OFFSET' do
      queries = []
      record_query = ->(*, payload) { queries << payload[:sql] }
      ActiveSupport::Notifications.subscribed(record_query, 'sql.active_record') do
        report.export2_by_created_at
      end

      expect(queries.grep(/OFFSET/i)).to be_empty
      expect(queries.grep(/FROM applications/).size).to eq(1)
    end

    it 'exports every row once when there are more rows than one fetch' do
      report.export2_by_created_at
      ids = read_csv_from_zip.map { |r| r['Id'].to_i }

      expect(ids).to match_array(applications.map(&:id))
    end

    it 'orders rows with the same date by id' do
      applications.each { |app| app.detail.update!(date_received: Time.zone.yesterday) }
      report.export2_by_created_at
      ids = read_csv_from_zip.map { |r| r['Id'].to_i }

      expect(ids).to eq(applications.map(&:id).sort)
    end
  end

  describe 'part payment data' do
    let!(:application) do
      create(:application_part_remission, :waiting_for_part_payment_state,
             office: office, business_entity: business_entity)
    end
    let!(:part_payment) do
      create(:part_payment, application: application, outcome: 'part')
    end

    it 'includes part payment outcome' do
      report.export3
      csv_content = read_csv_from_zip
      row = csv_content.find { |r| r['Id'].to_i == application.id }

      expect(row['PP outcome']).to eq('part')
    end
  end

  describe '#export1 DB income check type' do
    let!(:application) do
      create(:application_full_remission, :processed_state,
             office: office, business_entity: business_entity, decision_date: Time.zone.now,
             detail_traits: detail_traits)
    end
    let(:detail_traits) { [] }

    before do
      create(:evidence_check, application: application, income_check_type: income_check_type,
                              completed_at: Time.zone.now)
      report.export1
    end

    subject(:row) { read_csv_from_zip.find { |r| r['Id'].to_i == application.id } }

    context 'when the application is pre UCD and the income check type is blank' do
      let(:income_check_type) { nil }

      it { expect(row['DB income check type']).to eq 'paper' }
    end

    context 'when the application is post UCD and the income check type is blank' do
      let(:detail_traits) { [:post_ucd] }
      let(:income_check_type) { nil }

      it { expect(row['DB income check type']).to be_nil }
    end

    context 'when the application is pre UCD with an hmrc income check type' do
      let(:income_check_type) { 'hmrc' }

      it { expect(row['DB income check type']).to eq 'hmrc' }
    end
  end

  # RST-8592: 'flagExtended' is the remaining pool rule. See CHANGELOG.md
  describe '#export1 DB evidence check type' do
    let!(:application) do
      create(:application_full_remission, :processed_state,
             office: office, business_entity: business_entity, decision_date: Time.zone.now)
    end
    let(:evidence_check) do
      create(:evidence_check, application: application, check_type: check_type, income_check_type: income_check_type,
                              completed_at: Time.zone.now)
    end
    let(:income_check_type) { 'paper' }

    before { evidence_check }

    subject(:row) do
      report.export1
      read_csv_from_zip.find { |r| r['Id'].to_i == application.id }
    end

    context 'when the remaining pool rule selected the application' do
      let(:check_type) { 'flagExtended' }

      it { expect(row['DB evidence check type']).to eq 'flagExtended' }

      context 'with paper income check and no HMRC check' do
        it { expect(row['Evidence check type']).to eq 'Manual FlagExtended' }
      end

      context 'with hmrc income check' do
        let(:income_check_type) { 'hmrc' }

        it { expect(row['Evidence check type']).to eq 'HMRC FlagExtended' }
      end

      context 'with paper income check after an HMRC check' do
        before { create(:hmrc_check, evidence_check: evidence_check, created_at: 1.day.ago) }

        it { expect(row['Evidence check type']).to eq 'ManualAfterHMRC' }
      end
    end

    context 'when the NI duplicate rule selected the application' do
      let(:check_type) { 'ni_exist' }

      context 'with paper income check and no HMRC check' do
        it { expect(row['Evidence check type']).to eq 'Manual NIDuplicate' }
      end

      context 'with paper income check after an HMRC check' do
        before { create(:hmrc_check, evidence_check: evidence_check, created_at: 1.day.ago) }

        it { expect(row['Evidence check type']).to eq 'ManualAfterHMRC' }
      end
    end

    context 'when another rule selected the application' do
      let(:check_type) { 'low_income' }

      it { expect(row['DB evidence check type']).to eq 'low_income' }
      it { expect(row['Evidence check type']).to eq 'Manual LowIncome' }
    end
  end

  private

  describe 'applicant pays for a none decision' do
    # amount_to_pay is the column default 0 on failed benefit applications, see CHANGELOG.md
    let!(:application) do
      create(:application_no_remission, :processed_state,
             office: office, business_entity: business_entity, decision_date: Time.zone.now,
             application_type: 'benefit', income: nil, amount_to_pay: 0, decision_cost: 0, fee: 300)
    end

    def row_for_application
      report.export1
      read_csv_from_zip.find { |r| r['Id'].to_i == application.id }
    end

    it 'shows the full fee as what the applicant pays' do
      expect(row_for_application['Applicant pays']).to eq('300.0')
    end

    it 'leaves the estimate columns as stored' do
      row = row_for_application
      expect(row['Applicant pays estimate']).to eq('0.0')
      expect(row['Departmental cost estimate']).to eq('300.0')
    end

    context 'when the application was granted on evidence after a none outcome' do
      before do
        application.update(decision: 'full', decision_type: 'evidence_check', decision_cost: 300)
        create(:evidence_check_full_outcome, application: application, amount_to_pay: 0)
      end

      it 'shows what the evidence check decided' do
        expect(row_for_application['Applicant pays']).to eq('0.0')
      end
    end

    context 'when a manager overrode the decision to full' do
      before { application.update(decision: 'full', decision_type: 'override', decision_cost: 300, amount_to_pay: 300) }

      it 'shows the applicant pays nothing and the fee as the departmental cost' do
        row = row_for_application
        expect(row['Applicant pays']).to eq('0.0')
        expect(row['Departmental cost']).to eq('300.0')
      end
    end

    context 'when a manager overrode a failed evidence check to full' do
      before do
        application.update(decision: 'full', decision_type: 'override', decision_cost: 300)
        create(:evidence_check_incorrect, application: application, amount_to_pay: 300)
      end

      it 'shows the applicant pays nothing' do
        expect(row_for_application['Applicant pays']).to eq('0.0')
      end
    end
  end

  def read_csv_from_zip
    csv_content = nil
    Zip::File.open(report.zipfile_path) do |zip_file|
      zip_file.each do |entry|
        csv_content = CSV.parse(entry.get_input_stream.read, headers: true)
      end
    end
    csv_content
  end
end
# rubocop:enable RSpec/LetSetup
