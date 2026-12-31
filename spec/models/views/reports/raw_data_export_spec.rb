# coding: utf-8

require 'rails_helper'

RSpec.describe Views::Reports::RawDataExport do
  subject(:data) { described_class.new(start_date_params, end_date_params) }

  let(:office) { create(:office) }
  let(:decision_date) { Time.zone.now.freeze }
  let(:shared_parameters) { { office: office, business_entity: business_entity, decision_date: } }
  let(:business_entity) { create(:business_entity, sop_code: 135864) }
  let(:start_date) { Time.zone.today - 1.month }
  let(:start_date_params) {
    { day: start_date.day, month: start_date.month, year: start_date.year }
  }
  let(:end_date) { Time.zone.today + 1.month }
  let(:end_date_params) {
    { day: end_date.day, month: end_date.month, year: end_date.year }
  }
  let(:digital_office) { create(:office, name: 'Digital') }
  let(:hmcts_hq_office) { create(:office, name: 'HMCTS HQ Team') }

  describe 'when initialised with valid data' do
    it { is_expected.to be_a described_class }
  end

  describe 'office filter' do
    let!(:application) { create(:application_full_remission, :processed_state, shared_parameters) }

    before { create(:application_full_remission, :processed_state, shared_parameters.merge(office: create(:office))) }

    it 'returns only applications from the office' do
      export = described_class.new(start_date_params, end_date_params, office.id.to_s)
      references = CSV.parse(export.to_csv, headers: true).pluck('HwF reference number')
      expect(references).to eq [application.reference]
    end

    it 'rejects an office id that is not a number' do
      expect {
        described_class.new(start_date_params, end_date_params, "#{office.id} OR 1=1").to_csv
      }.to raise_error ArgumentError
    end
  end

  describe '#to_csv' do
    before { create_list(:application_full_remission, 7, :processed_state, shared_parameters) }

    subject { data.to_csv }

    it { is_expected.to be_a String }

  end

  describe 'data returned should only include processed applications' do
    subject { data.total_count }

    let(:alternative_parameters) { { office: create(:office), business_entity: create(:business_entity), decision_date: } }
    let(:digital_office_parameters) { { office: digital_office, business_entity: business_entity, decision_date: } }
    let(:hmcts_hq_parameters) { { office: hmcts_hq_office, business_entity: business_entity, decision_date: } }

    before do
      # include these
      create_list(:application_full_remission, 1, :processed_state, shared_parameters)
      create(:application_full_remission, :processed_state, alternative_parameters)
      create(:application_part_remission, :processed_state, shared_parameters)
      create(:application_no_remission, :processed_state, shared_parameters)
      # and exclude the following
      create(:application_full_remission, :processed_state, business_entity: business_entity, decision_date: 2.months.ago.freeze)
      create(:application_full_remission, :processed_state, digital_office_parameters)
      create(:application_full_remission, :processed_state, hmcts_hq_parameters)
      create(:application_full_remission, :waiting_for_evidence_state, shared_parameters)
      create(:application_full_remission, :waiting_for_part_payment_state, shared_parameters)
      create(:application_full_remission, :deleted_state, shared_parameters)
    end

    it {
      excluded_office_ids = [digital_office.id, hmcts_hq_office.id]
      expected_records_in_db = Application.where(state: 3, decision_date: start_date..end_date).where.not(office_id: excluded_office_ids)
      # testing duplications cause by sql
      expect(expected_records_in_db.count).to eq 4
      is_expected.to eq 4
    }
  end

  describe 'cost estimations' do
    let(:evidence_check_part) { create(:evidence_check_part_outcome, amount_to_pay: 100, application: part_ec, income: 1005) }
    let(:evidence_check_full) { create(:evidence_check_full_outcome, amount_to_pay: 0, application: full_ec, income: 222) }
    let(:evidence_check_none) { create(:evidence_check_incorrect, amount_to_pay: 300.34, application: none_ec, income: 5555, income_check_type: 'paper', completed_at: Date.parse('2025/1/1')) }
    let(:part_payment_none) { create(:part_payment_none_outcome) }
    let(:part_payment_return) { create(:part_payment_return_outcome) }
    let(:part_payment_part) { create(:part_payment_part_outcome, completed_at: Date.parse('1/3/2025')) }

    let(:applicant1) { none_no_ec.applicant }
    let(:applicant2) { none_ec.applicant }
    let(:applicant3) { full_no_ec.applicant }
    let(:dob) { 30.years.ago }
    let(:over_66) { false }
    let(:date_received) { Time.zone.today }
    let(:date_online_received) { Time.zone.today }
    let(:partner_over_66) { nil }
    let(:online_application) { create(:online_application, created_at: date_online_received) }

    before {
      evidence_check_part
      evidence_check_full
      evidence_check_none
      applicant1.update(married: true, ho_number: 'L123456', ni_number: nil)
      applicant2.update(married: true, ni_number: 'SN123456C', ho_number: nil, date_of_birth: dob, partner_ni_number: '')
      applicant3.update(married: true, ni_number: nil, ho_number: nil, partner_ni_number: 'SN896325A')
    }
    let(:full_no_ec) {
      create(:application_full_remission, :processed_state, :applicant_full,
             decision_date:, office: office, business_entity: business_entity,
             amount_to_pay: 0, decision_cost: 300.24, income_min_threshold_exceeded: true,
             detail: full_no_ec_detail, children_age_band: { one: 1, two: 0 }, income_period: 'last_month')
    }
    let(:full_no_ec_detail) { create(:complete_detail, :litigation_friend, case_number: 'JK123455B', fee: 300.24, jurisdiction: business_entity.jurisdiction, calculation_scheme: 'post_ucd') }

    let(:part_no_ec) {
      create(:application_part_remission, :processed_state,
             decision_date:, office: office, business_entity: business_entity,
             amount_to_pay: 50, decision_cost: 250, part_payment: part_payment_part, detail: part_no_ec_detail, income_period: 'average')
    }
    let(:part_no_ec_detail) { create(:complete_detail, :legal_representative, case_number: 'JK123456C', fee: 300, jurisdiction: business_entity.jurisdiction, calculation_scheme: 'pre_ucd') }

    let(:part_no_ec_return_pp) {
      create(:application_part_remission, :processed_state,
             decision_date:, office: office, business_entity: business_entity,
             amount_to_pay: 50.6, decision_cost: 0, part_payment: part_payment_return, detail: part_no_ec_return_pp_detail)
    }

    let(:part_no_ec_return_pp_detail) { create(:complete_detail, :applicant, case_number: 'JK123456F', fee: 300.45, jurisdiction: business_entity.jurisdiction) }

    let(:part_no_ec_none_pp) {
      create(:application_part_remission, :processed_state, decision_date:, office: office, business_entity: business_entity,
                                                            amount_to_pay: 50.6, decision_cost: 0, fee: 300.45, part_payment: part_payment_none)
    }

    let(:full_ec) {
      create(:application_full_remission, :processed_state, decision_date:, office: office, business_entity: business_entity,
                                                            amount_to_pay: 0, decision_cost: 300, fee: 300)
    }

    let(:part_ec) {
      create(:application_part_remission, :processed_state, decision_date:, office: office, business_entity: business_entity,
                                                            amount_to_pay: 50, decision_cost: 200, fee: 300, children_age_band: { one: 1, two: 2 })
    }

    let(:none_no_ec) {
      create(:application_no_remission, :processed_state, :applicant_full,
             decision_date:, office: office, business_entity: business_entity,
             amount_to_pay: 300.34, decision_cost: 0, fee: 300.34, children: 3, income: 2000, children_age_band: { one: 1, two: 2 })
    }

    let(:none_ec) {
      create(:application_no_remission, :processed_state, :applicant_full,
             decision_date:, office: office, business_entity: business_entity,
             amount_to_pay: 0, decision_cost: 0, children: 3, decision_type: none_decision_type,
             income: 2000, income_max_threshold_exceeded: true, detail: none_ec_detail,
             online_application: online_application, children_age_band: { one: 1, two: 2 }, saving: none_ec_saving)
    }
    let(:none_ec_detail) { create(:complete_detail, :applicant, case_number: 'JK123555F', fee: 300.34, date_received: date_received, jurisdiction: business_entity.jurisdiction) }
    let(:none_ec_saving) { create(:saving, over_66: over_66) }

    let(:none_under_100) { create(:application_no_remission, :processed_state, :applicant_full, decision_date:, office:, income: 100, business_entity: business_entity) }
    let(:none_benefits) { create(:application_no_remission, :processed_state, :applicant_full, decision_date:, office:, income: nil, business_entity: business_entity) }
    let(:none_decision_type) { 'application' }

    context 'no_remission under 100' do
      it do
        id = none_under_100.id
        reference = none_under_100.reference
        export = data.to_csv.split("\n")
        row = "#{id},#{office.name},#{reference}"
        matching_row = export.find { |line| line.include?(row) }
        expect(matching_row).to include('NI number,1,N/A,N/A,false,No,none,No,410.0,N/A,paper,false,N/A,N/A,false,Medium,3500.0,N/A,N/A,true,JK123456A')
      end
    end

    context 'no_remission benefits no income' do
      it do
        id = none_benefits.id
        reference = none_benefits.reference
        export = data.to_csv.split("\n")
        row = "#{id},#{office.name},#{reference}"
        matching_row = export.find { |line| line.include?(row) }
        expect(matching_row).to include('NI number,1,N/A,N/A,false,No,none,No,410.0,N/A,paper,false,N/A,N/A,false,Medium,3500.0,N/A,N/A,N/A,JK123456A')
      end
    end

    context 'full_remission' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        full_no_ec
        export = data.to_csv
        jurisdiction = full_no_ec.detail.jurisdiction.name
        office = full_no_ec.office.name
        dob = full_no_ec.applicant.date_of_birth.to_fs
        date_received = full_no_ec.detail.date_received.to_fs
        row = "#{jurisdiction},135864,300.24,N/A,N/A,N/A,0.0,300.24,income,ABC123,false,false,10,N/A,last_month,None,1,1,0,true,No,full,No,0.0,300.24,paper,false"

        expect(export).to include(row)
        expect(export).to include("#{office},#{full_no_ec.reference}")
        completed_at = full_no_ec.completed_at.to_fs
        expect(export).to include("JK123455B,N/A,#{dob},#{date_received},#{decision_date.to_fs},N/A,#{completed_at},N/A,N/A,litigation_friend,false,false,post_ucd,N/A,N/A,N/A,N/A")
      end
    end

    context 'part_remission' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        part_no_ec
        export = data.to_csv
        jurisdiction = part_no_ec.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.0,N/A,N/A,N/A,50.0,250.0,income,ABC123,false,false,2000,N/A,average,NI number,3,1,2,true,No,part,No,50.0,250.0,paper"
        dob = part_no_ec.applicant.date_of_birth.to_fs
        date_received = part_no_ec.detail.date_received.to_fs
        completed_at = part_no_ec.completed_at.to_fs

        expect(export).to include(row)
        expect(export).to include("true,part,false,JK123456C,N/A,#{dob},#{date_received},#{decision_date.to_fs},N/A,#{completed_at},N/A,N/A,legal_representative,true,true,pre_ucd,N/A,N/A,N/A,N/A")
      end

      it 'part payment outcome is "return"' do
        part_no_ec_return_pp
        export = data.to_csv
        jurisdiction = part_no_ec_return_pp.detail.jurisdiction.name
        date_received = part_no_ec_return_pp.detail.date_received.to_fs
        row = "#{jurisdiction},135864,300.45,N/A,N/A,N/A,50.6,249.85,income,ABC123,false,false,2000,N/A,last_month,NI number,3,1,2,true,No,part,No,300.45,0.0,paper"
        dob = part_no_ec_return_pp.applicant.date_of_birth.to_fs
        completed_at = part_no_ec_return_pp.completed_at.to_fs

        expect(export).to include(row)
        expect(export).to include("return,return,false,JK123456F,N/A,#{dob},#{date_received},#{decision_date.to_fs},N/A,#{completed_at},N/A,N/A,applicant,true,true,N/A,N/A,N/A,N/A,N/A")
      end

      it 'part payment outcome is "none"' do
        part_no_ec_none_pp
        export = data.to_csv
        jurisdiction = part_no_ec_none_pp.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.45,N/A,N/A,N/A,50.6,249.85,income,ABC123,false,false,2000,N/A,last_month,NI number,3,1,2,true,No,part,No,300.45,0.0,paper"
        part_no_ec_none_pp.applicant.date_of_birth.to_fs

        expect(export).to include(row)
        expect(export).to include("false,none,false,JK123456A")
      end
    end

    context 'no_remission' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        none_no_ec
        export = data.to_csv
        jurisdiction = none_no_ec.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.34,N/A,N/A,N/A,300.34,0.0,income,ABC123,false,false,2000,N/A,N/A,Home Office number,3,1,2,true,No,none,No,300.34,0.0,paper,false,N/A,N/A,false,Medium,3500.0,N/A,N/A,false,JK123456A"
        expect(export).to include(row)
      end
    end

    context 'paper application with a staff-entered postcode' do
      it 'exports the applicant postcode' do
        none_no_ec.applicant.update(postcode: 'GL7 1HT')
        export = data.to_csv
        dob = none_no_ec.applicant.date_of_birth.to_fs
        expect(export).to include("JK123456A,GL7 1HT,#{dob},")
      end
    end

    context 'no_remission with evidence check' do
      let(:none_decision_type) { 'evidence_check' }

      it 'fills in estimated_cost based on fee and amount_to_pay' do
        none_ec
        export = data.to_csv
        jurisdiction = none_ec.detail.jurisdiction.name
        date_received = none_ec.detail.date_received.to_fs
        dob = none_ec.applicant.date_of_birth.to_fs
        postcode = none_ec.online_application.postcode
        online_date = none_ec.online_application.created_at.to_fs
        date_completed_ec = none_ec.evidence_check.completed_at.to_fs
        completed_at = none_ec.completed_at.to_fs
        row = "#{jurisdiction},135864,300.34,N/A,N/A,N/A,0.0,300.34,income,ABC123,false,false,2000,5555,N/A,NI number,3,1,2,true,No,none,No,300.34,0.0,paper"
        expect(export).to include(row)
        expect(export).to include("JK123555F,#{postcode},#{dob},#{date_received},#{decision_date.to_fs},N/A,#{completed_at},#{date_completed_ec},#{online_date},applicant,false,false,N/A,random,paper,0.0,none")
      end

      context 'over_66' do
        let(:over_66) { true }
        # it matters what they choose not dob filled
        let(:dob) { 60.years.ago }

        it 'fills in estimated_cost based on fee and amount_to_pay' do
          none_ec
          export = data.to_csv
          jurisdiction = none_ec.detail.jurisdiction.name
          row = "#{jurisdiction},135864,300.34,N/A,N/A,N/A,0.0,300.34,income,ABC123,false,false,2000,5555,N/A,NI number,3,1,2,true,Yes,none,No,300.34,0.0,paper"
          expect(export).to include(row)
          expect(export).to include("random,paper,0.0,none")
        end

        context 'date received' do
          let(:date_received) { 1.month.ago }
          let(:date_online_received) { 2.years.from_now }
          it 'fills in estimated_cost based on fee and amount_to_pay' do
            none_ec
            export = data.to_csv
            jurisdiction = none_ec.detail.jurisdiction.name
            row = "#{jurisdiction},135864,300.34,N/A,N/A,N/A,0.0,300.34,income,ABC123,false,false,2000,5555,N/A,NI number,3,1,2,true,Yes,none,No,300.34,0.0,paper"
            expect(export).to include(row)
            expect(export).to include("random,paper,0.0,none")
          end
        end
      end
    end

    context 'full_remission with evidence check' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        full_ec
        export = data.to_csv
        jurisdiction = full_ec.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.0,N/A,N/A,N/A,0.0,300.0,income,ABC123,false,false,10,222,last_month,NI number,1,N/A,N/A,true,No,full,No,0.0,300.0,paper"
        expect(export).to include(row)
        # pre-UCD evidence check with blank income_check_type now exports 'paper'
        expect(export).to include("random,paper,0.0,full")
      end
    end

    context 'nil amount_to_pay defaults to zero' do
      let(:nil_amount_app) {
        create(:application_full_remission, :processed_state,
               decision_date:, office: office, business_entity: business_entity,
               amount_to_pay: nil, decision_cost: 300, fee: 300)
      }

      it 'exports zero for estimated and final amount to pay' do
        nil_amount_app
        export = data.to_csv
        jurisdiction = nil_amount_app.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.0,N/A,N/A,N/A,0.0,300.0"
        expect(export).to include(row)
      end
    end

    context 'part_remission with evidence check' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        part_ec
        export = data.to_csv
        jurisdiction = part_ec.detail.jurisdiction.name
        row = "#{jurisdiction},135864,300.0,N/A,N/A,N/A,50.0,250.0,income,ABC123,false,false,2000,1005,last_month,NI number,3,1,2,true,No,part,No,100.0,200.0,paper"
        expect(export).to include(row)
        # pre-UCD evidence check with blank income_check_type now exports 'paper'
        expect(export).to include("random,paper,0.0,part")
      end
    end
  end

  describe 'savings values' do
    let(:date_fee_paid) { '' }
    subject { data.total_count }
    let(:application_no_remission) {
      create(:application_no_remission, :processed_state, :applicant_full, decision_date:, office: office, business_entity: business_entity,
                                                                           amount_to_pay: 300.34, decision_cost: 0, fee: 300.34, children: 3, income: 2000,
                                                                           date_received: date_received, date_fee_paid: date_fee_paid)
    }
    let(:applicant1) {
      application_no_remission.applicant
    }

    let(:savings_under_3_no_max) {
      application_no_remission.saving.update(min_threshold_exceeded: min_threshold, max_threshold_exceeded: max_threshold, amount: nil,
                                             passed: saving_passed, fee_threshold: nil, over_66: nil)
    }
    let(:saving_passed) { nil }

    before do
      savings_under_3_no_max
      applicant1.update(married: true, ho_number: 'L123456', ni_number: nil, date_of_birth: '25/11/2000')
    end

    context 'more then 16 - High (post-UCD)' do
      let(:date_received) { '10/11/2020' }
      let(:date_fee_paid) { '10/10/2020' }
      let(:min_threshold) { true }
      let(:max_threshold) { true }

      it {
        expect(Application.count).to eq 1
        is_expected.to eq 1
      }

      it 'true max true min threshold' do
        export = data.to_csv
        row = "paper,false,N/A,N/A,false,High,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020,#{decision_date.to_fs}"

        expect(export).to include(row)
        expect(export).to include("Home Office number,3,N/A,N/A,true,No,none,N/A,300.34")
      end

      context 'saving passed' do
        let(:saving_passed) { true }

        it 'true max true min threshold' do
          export = data.to_csv
          row = "paper,false,N/A,N/A,false,High,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020,#{decision_date.to_fs}"
          expect(export).to include(row)
          expect(export).to include("Home Office number,3,N/A,N/A,true,No,none,No,300.34")
        end
      end

      context 'saving failed' do
        let(:saving_passed) { false }

        it 'true max true min threshold' do
          export = data.to_csv
          row = "paper,false,N/A,N/A,false,High,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020,#{decision_date.to_fs}"
          expect(export).to include(row)
          expect(export).to include("Home Office number,3,N/A,N/A,true,No,none,Yes,300.34")
        end
      end
    end

    context 'between 3 and 16 - Medium (post-UCD)' do
      let(:date_received) { '10/11/2020' }
      let(:min_threshold) { true }
      let(:max_threshold) { false }

      it 'false max true min threshold' do
        export = data.to_csv
        row = "paper,false,N/A,N/A,false,Medium,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020,#{decision_date.to_fs}"
        expect(export).to include(row)
      end
    end

    context '3000 or more - High (pre-UCD)' do
      let(:date_received) { '12/11/2020' }
      let(:min_threshold) { true }
      let(:max_threshold) { nil }

      it 'nil max true min threshold' do
        export = data.to_csv
        row = "paper,false,N/A,N/A,false,High,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,12/11/2020"
        expect(export).to include(row)
      end
    end

    context 'under 3000 - Low (pre-UCD)' do
      let(:date_received) { '10/11/2020' }
      let(:min_threshold) { false }
      let(:max_threshold) { nil }

      it 'false min and nil max threshold' do
        export = data.to_csv
        row = "paper,false,N/A,N/A,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
        expect(export).to include(row)
      end
    end

    context 'under 3000 max_threshold false - Low (post-UCD)' do
      let(:date_received) { '10/11/2020' }
      let(:min_threshold) { false }
      let(:max_threshold) { false }
      let(:benefit_overrides) { create(:benefit_override, application: application_no_remission, correct: correct_override) }
      let(:decision_overrides) { create(:decision_override, application: application_no_remission) }
      let(:correct_override) { true }

      it 'false min and false max threshold' do
        export = data.to_csv
        row = "paper,false,N/A,N/A,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
        expect(export).to include(row)
      end

      it 'with override details' do
        benefit_overrides
        decision_overrides

        export = data.to_csv
        row = "paper,true,Yes,N/A,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
        expect(export).to include(row)
      end

      context 'benefit override is false' do
        let(:correct_override) { false }

        it 'with override details' do
          benefit_overrides
          decision_overrides

          export = data.to_csv
          row = "paper,true,No,N/A,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
          expect(export).to include(row)
        end
      end

      context 'benefits re-opened after the application failed' do
        it 'passed on re-opening when the latest review found the evidence correct' do
          benefit_overrides
          create(:appeal, application: application_no_remission, correct: true)

          export = data.to_csv
          row = "paper,false,Yes,true,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
          expect(export).to include(row)
        end

        it 'not passed on re-opening when the latest review found the evidence not correct' do
          benefit_overrides
          create(:appeal, application: application_no_remission, correct: false)

          export = data.to_csv
          row = "paper,false,Yes,false,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
          expect(export).to include(row)
        end
      end

      it 'benefit override is correct - paper evidence provided' do
        benefit_overrides
        decision_overrides

        export = data.to_csv
        row = "paper,true,Yes,N/A,false,Low,N/A,N/A,N/A,false,JK123456A,N/A,25/11/2000,10/11/2020"
        expect(export).to include(row)
      end
    end

  end

  describe 'HMRC check data' do
    let(:date_fee_paid) { '' }
    let(:application2) { create(:application, :processed_state, office: office, decision_date: decision_date, business_entity: business_entity) }
    let(:date_range) { { date_range: { from: "1/7/2022", to: "31/7/2022" } } }
    let(:evidence_check) {
      create(:evidence_check_incorrect, amount_to_pay: 300.34, application: application2, income: 5555, hmrc_income_used: 512.10,
                                        check_type: 'flag', income_check_type: 'hmrc', completed_at: Date.parse('2025/1/1'))
    }
    let(:hmrc_check) {
      create(:hmrc_check, evidence_check: evidence_check,
                          created_at: 2.days.ago, income: nil, tax_credit: nil, request_params: date_range, additional_income: 100)
    }

    context 'part_remission with evidence check' do
      it 'fills in estimated_cost based on fee and amount_to_pay' do
        hmrc_check
        export = data.to_csv
        application2.detail.jurisdiction.name
        row = "flag,hmrc,512.1,none,HMRC NIFlag,Yes,N/A,Yes,100,5555,1/7/2022 - 31/7/2022"
        expect(export).to include(row)
      end
    end

    context 'avoid multiple checks for the same application' do
      before {
        create(:hmrc_check, evidence_check: evidence_check, created_at: 1.day.ago, income: { "taxablePay" => 1536 }, tax_credit: nil, request_params: date_range)
        create(:hmrc_check, evidence_check: evidence_check, created_at: 1.day.ago, income: { "taxablePay" => 1534 }, tax_credit: nil, request_params: date_range)
        create(:hmrc_check, evidence_check: evidence_check, created_at: 1.day.ago, income: { "taxablePay" => 1533 }, tax_credit: nil, request_params: date_range)
      }
      it { expect(data.total_count).to eq 1 }
    end

    context 'low_income check_type' do
      let(:low_income_evidence_check) {
        create(:evidence_check, amount_to_pay: 0, application: application2, income: 100,
                                check_type: 'low_income', income_check_type: income_check_type, completed_at: Date.parse('2025/1/1'))
      }

      context 'with paper income_check_type and no HMRC check' do
        let(:income_check_type) { 'paper' }

        it 'returns Manual LowIncome evidence check type' do
          low_income_evidence_check
          export = data.to_csv
          expect(export).to include('Manual LowIncome')
        end
      end

      context 'with hmrc income_check_type' do
        let(:income_check_type) { 'hmrc' }

        it 'returns HMRC LowIncome evidence check type' do
          low_income_evidence_check
          export = data.to_csv
          expect(export).to include('HMRC LowIncome')
        end
      end

      context 'with paper income_check_type and HMRC check present' do
        let(:income_check_type) { 'paper' }

        it 'returns ManualAfterHMRC evidence check type' do
          low_income_evidence_check
          create(:hmrc_check, evidence_check: low_income_evidence_check, created_at: 1.day.ago, request_params: date_range)
          export = data.to_csv
          expect(export).to include('ManualAfterHMRC')
        end
      end
    end
  end

  describe 'fee population (FREG)' do
    let(:application) {
      create(:application_full_remission, :processed_state, :applicant_full,
             decision_date:, office: office, business_entity: business_entity,
             detail: detail)
    }

    context 'when fee_entry_method is auto (FREG provided the fee)' do
      let(:detail) {
        create(:complete_detail, :applicant, fee: 205, jurisdiction: business_entity.jurisdiction,
                                             fee_code: 'FEE0202',
                                             claim_amount: 1500.50, fee_entry_method: 'auto')
      }

      it 'reports auto populated with the fee details' do
        application
        export = data.to_csv
        expect(export).to include('FEE0202,1500.5,auto populated')
      end
    end

    context 'when fee_entry_method is manual (rateable fee, user typed value)' do
      let(:detail) {
        create(:complete_detail, :applicant, fee: 205, jurisdiction: business_entity.jurisdiction,
                                             fee_code: 'FEE0203',
                                             claim_amount: nil, fee_entry_method: 'manual')
      }

      it 'reports entered even though a fee_code was selected' do
        application
        export = data.to_csv
        expect(export).to include('FEE0203,N/A,entered')
      end
    end

    context 'when fee_entry_method is blank (legacy data, pre-column)' do
      let(:detail) {
        create(:complete_detail, :applicant, fee: 205, jurisdiction: business_entity.jurisdiction,
                                             fee_code: nil,
                                             claim_amount: nil, fee_entry_method: nil)
      }

      it 'reports N/A so legacy rows are not misclassified' do
        application
        export = data.to_csv
        expect(export).to include('N/A,N/A,N/A')
      end
    end

    it 'includes the new columns in the header row' do
      export = data.to_csv.split("\n").first
      expect(export).to include('Fee code', 'Claim amount', 'Fee population')
    end

    it 'places fee code, claim amount and fee population immediately after fee' do
      headers = data.to_csv.split("\n").first
      expect(headers).to include('Fee,Fee code,Claim amount,Fee population,Applicant pays estimate')
    end
  end

  describe 'Income' do
    let(:date_fee_paid) { '' }
    let(:application2) { create(:application, :processed_state, office: office, decision_date: decision_date, business_entity: business_entity, income: income) }
    let(:date_range) { { date_range: { from: "1/7/2022", to: "31/7/2022" } } }

    context 'low income' do
      let(:income) { 101 }
      it do
        application2
        export = data.to_csv
        row = "false,N/A,N/A,false,Medium,3500.0,N/A,N/A,true,JK123456A"
        expect(export).to include(row)
      end
    end

    context 'not low income' do
      let(:income) { 102 }
      it do
        application2
        export = data.to_csv
        row = "false,N/A,N/A,false,Medium,3500.0,N/A,N/A,false,JK123456A"
        expect(export).to include(row)
      end
    end

    context 'blank income is N/A value' do
      let(:income) { nil }
      it do
        application2
        export = data.to_csv
        row = "false,N/A,N/A,false,Medium,3500.0,N/A,N/A,N/A,JK123456A"
        expect(export).to include(row)
      end
    end
  end

  describe 'DB income check type' do
    subject(:row) do
      CSV.parse(data.to_csv, headers: true).find { |r| r['HwF reference number'] == application.reference }
    end

    let(:application) do
      create(:application_full_remission, :processed_state, shared_parameters.merge(detail_traits: detail_traits))
    end
    let(:detail_traits) { [] }

    before do
      create(:evidence_check, application: application, income_check_type: income_check_type,
                              completed_at: decision_date)
    end

    context 'when the application is pre UCD and the income check type is blank' do
      let(:income_check_type) { nil }

      it { expect(row['DB income check type']).to eq 'paper' }
    end

    context 'when the application is post UCD and the income check type is blank' do
      let(:detail_traits) { [:post_ucd] }
      let(:income_check_type) { nil }

      it { expect(row['DB income check type']).to eq 'N/A' }
    end

    context 'when the application is pre UCD with an hmrc income check type' do
      let(:income_check_type) { 'hmrc' }

      it { expect(row['DB income check type']).to eq 'hmrc' }
    end
  end

  # RST-8592: 'flagExtended' is the remaining pool rule. See CHANGELOG.md
  describe 'DB evidence check type' do
    subject(:row) do
      CSV.parse(data.to_csv, headers: true).find { |r| r['HwF reference number'] == application.reference }
    end

    let(:application) { create(:application_full_remission, :processed_state, shared_parameters) }
    let(:evidence_check) do
      create(:evidence_check, application: application, check_type: check_type, income_check_type: income_check_type,
                              completed_at: decision_date)
    end
    let(:income_check_type) { 'paper' }

    before { evidence_check }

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

  # RST-7882: the DWP benefit check columns come from the latest benefit check. See CHANGELOG.md
  describe 'DWP benefit check columns' do
    before { allow(Settings).to receive(:dwp_api_enabled).and_return(true) }
    let(:application) do
      create(:application_full_remission, :processed_state, shared_parameters.merge(application_type: 'benefit', benefits: true))
    end

    # The row's last seven columns: HMRC request date range, then the six benefit check columns
    def benefit_columns(application)
      row = data.to_csv.lines.find { |line| line.start_with?("#{application.id},") }
      row.strip.split(',').last(6)
    end

    it 'exports what the DWP check decided on' do
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp',
                             benefit_types: 'universal_credit', claim_status: 'active', take_home_pay: 449_528)

      expect(benefit_columns(application)).to eq(['Yes', 'N/A', 'N/A', 'universal_credit', 'active', '4495'])
    end

    it 'drops the pence from take home pay without rounding' do
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp',
                             benefit_types: 'universal_credit', claim_status: 'active', take_home_pay: 41_099)

      expect(benefit_columns(application).last).to eq('410')
    end

    it 'exports the error and N/A for the response when the check failed' do
      create(:benefit_check, applicationable: application, dwp_result: 'Server unavailable', checker: 'dwp',
                             error_message: 'The benefits checker is not available at the moment. Please check again later.')

      expect(benefit_columns(application)).to eq(['N/A', 'The benefits checker is not available at the moment. Please check again later.', 'N/A', 'N/A', 'N/A', 'N/A'])
    end

    it 'exports a flagged date of death as yyyy-mm-dd' do
      create(:benefit_check, applicationable: application, dwp_result: 'No', checker: 'dwp',
                             date_of_death: Date.new(2026, 9, 20), benefit_types: 'universal_credit', claim_status: 'not active')

      expect(benefit_columns(application)).to eq(['No', 'N/A', '2026-09-20', 'universal_credit', 'not active', 'N/A'])
    end

    it 'exports LAA for a check made through the old checker' do
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: nil)

      expect(benefit_columns(application)).to eq(['LAA', 'LAA', 'LAA', 'LAA', 'LAA', 'LAA'])
    end

    it 'exports N/A when staff said the applicant has no benefits' do
      application.update(benefits: false)
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp', benefit_types: 'universal_credit')

      expect(benefit_columns(application)).to eq(['N/A', 'N/A', 'N/A', 'N/A', 'N/A', 'N/A'])
    end

    it 'exports N/A for an income application' do
      application.update(application_type: 'income')
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp', benefit_types: 'universal_credit')

      expect(benefit_columns(application)).to eq(['N/A', 'N/A', 'N/A', 'N/A', 'N/A', 'N/A'])
    end

    it 'exports N/A when there was no check' do
      expect(benefit_columns(application)).to eq(['N/A', 'N/A', 'N/A', 'N/A', 'N/A', 'N/A'])
    end

    # Hidden until the DWP check is switched on, so staff do not see them early. See CHANGELOG.md
    context 'when the DWP check is switched off' do
      before { allow(Settings).to receive(:dwp_api_enabled).and_return(false) }

      it 'leaves the columns out' do
        headers = data.to_csv.lines.first.strip.split(',')

        expect(headers).not_to include('Benefit checker response?')
        expect(headers.last).to eq('HMRC request date range')
      end
    end

    it 'uses the latest check when there are several' do
      create(:benefit_check, applicationable: application, dwp_result: 'No', checker: 'dwp', claim_status: 'not active', created_at: 2.days.ago)
      create(:benefit_check, applicationable: application, dwp_result: 'Yes', checker: 'dwp', claim_status: 'active', created_at: 1.day.ago)

      expect(benefit_columns(application).first).to eq('Yes')
      expect(benefit_columns(application)[4]).to eq('active')
    end

    it 'finds the check made on the online application before it was converted' do
      online_application = create(:online_application, :with_reference)
      application.update(online_application: online_application)
      create(:benefit_check, applicationable: online_application, dwp_result: 'Yes', checker: 'dwp', benefit_types: 'pensions_credit', claim_status: 'active')

      expect(benefit_columns(application)).to eq(['Yes', 'N/A', 'N/A', 'pensions_credit', 'active', 'N/A'])
    end
  end

  describe 'applicant pays for a none decision' do
    subject(:row) { CSV.parse(data.to_csv, headers: true).find { |r| r['HwF reference number'] == application.reference } }

    # amount_to_pay is the column default 0 on failed benefit applications, see CHANGELOG.md
    let!(:application) do
      create(:application_no_remission, :processed_state, shared_parameters.merge(
                                                            application_type: 'benefit', income: nil, amount_to_pay: 0,
                                                            decision_cost: 0, fee: 300
                                                          ))
    end

    it 'shows the full fee as what the applicant pays' do
      expect(row['Applicant pays']).to eq('300.0')
    end

    it 'shows no departmental cost' do
      expect(row['Departmental cost']).to eq('0.0')
    end

    it 'leaves the estimate columns as stored' do
      expect(row['Applicant pays estimate']).to eq('0.0')
      expect(row['Departmental cost estimate']).to eq('300.0')
    end

    context 'when the application was granted on evidence after a none outcome' do
      before do
        application.update(decision: 'full', decision_type: 'evidence_check', decision_cost: 300)
        create(:evidence_check_full_outcome, application: application, amount_to_pay: 0)
      end

      it 'shows what the evidence check decided' do
        expect(row['Applicant pays']).to eq('0.0')
      end
    end

    context 'when a manager overrode the decision to full' do
      before { application.update(decision: 'full', decision_type: 'override', decision_cost: 300, amount_to_pay: 300) }

      it 'shows the applicant pays nothing and the fee as the departmental cost' do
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
        expect(row['Applicant pays']).to eq('0.0')
      end
    end
  end
end
