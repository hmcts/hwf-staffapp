require 'rails_helper'

# On benefits: the DWP check decides the outcome (fee £300, savings under the limit)
RSpec.feature 'E2E variations: online application, benefits route' do
  include E2eVariations::CommonSteps
  include E2eVariations::OnlineSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Ms Anna Smith' }

  before { sign_in_staff }

  context 'full outcome (DWP says yes)' do
    context 'not a refund' do
      scenario 'signed by the applicant: eligible, no letter' do
        process_online_application(benefits: :dwp_yes, signed_by: :applicant)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter' do
        process_online_application(benefits: :dwp_yes, signed_by: :representative)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant full refund letter' do
        process_online_application(benefits: :dwp_yes, refund: true, signed_by: :applicant)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_applicant_letter(applicant_name,
                                says: 'We have received your refund Help with Fees application.',
                                does_not_say: "We have received the applicant's refund")
      end

      scenario 'signed by a representative: representative full refund letter' do
        process_online_application(benefits: :dwp_yes, refund: true, signed_by: :representative)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_representative_letter(applicant_name,
                                     says: "We have received the applicant's refund Help with Fees application.",
                                     does_not_say: 'We have received your refund')
      end
    end
  end

  context 'none outcome (DWP says no, no paper evidence)' do
    context 'not a refund' do
      scenario 'signed by the applicant: applicant no benefits letter' do
        process_online_application(benefits: :dwp_no, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        pending 'online applications without a representative get the representative letter (representative.present?)'
        expect_applicant_letter(applicant_name,
                                says: 'Unfortunately, you are not eligible for help with paying the fee.',
                                does_not_say: 'Unfortunately, the applicant is not eligible for help with paying the fee.')
      end

      scenario 'signed by a representative: representative no benefits letter' do
        process_online_application(benefits: :dwp_no, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'Unfortunately, the applicant is not eligible for help with paying the fee.',
                                     does_not_say: 'Unfortunately, you are not eligible for help with paying the fee.')
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant no benefits refund letter' do
        process_online_application(benefits: :dwp_no, refund: true, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        pending 'online applications without a representative get the representative letter (representative.present?)'
        expect_applicant_letter(applicant_name,
                                says: 'Unfortunately, you are not eligible for a refund of the fee paid.',
                                does_not_say: 'Unfortunately, the applicant is not eligible for a refund of the fee paid.')
      end

      scenario 'signed by a representative: representative no benefits refund letter' do
        process_online_application(benefits: :dwp_no, refund: true, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'Unfortunately, the applicant is not eligible for a refund of the fee paid.',
                                     does_not_say: 'Unfortunately, you are not eligible for a refund of the fee paid.')
      end
    end
  end

  context 'full outcome (DWP says no, paper evidence of benefits accepted)' do
    scenario 'signed by the applicant: eligible, no letter' do
      process_online_application(benefits: :dwp_no, paper_evidence_of_benefits: true, signed_by: :applicant)

      expect(page).to have_text('Eligible for help with fees')
      expect_no_letter
    end

    scenario 'signed by a representative: eligible, no letter' do
      process_online_application(benefits: :dwp_no, paper_evidence_of_benefits: true, signed_by: :representative)

      expect(page).to have_text('Eligible for help with fees')
      expect_no_letter
    end
  end

  context 'DWP check failed with a technical fault' do
    context 'paper evidence of benefits accepted: full outcome' do
      scenario 'signed by the applicant: eligible, no letter' do
        process_online_application(benefits: :dwp_fault, paper_evidence_of_benefits: true, signed_by: :applicant)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'no paper evidence of benefits: cannot be processed until DWP is back' do
      scenario 'signed by the applicant: told to try again later' do
        process_online_application(benefits: :dwp_fault, signed_by: :applicant)

        expect(page).to have_text('Try again later when the DWP checker is available')
        expect_no_letter
      end

      scenario 'signed by a representative: told to try again later' do
        process_online_application(benefits: :dwp_fault, signed_by: :representative)

        expect(page).to have_text('Try again later when the DWP checker is available')
        expect_no_letter
      end
    end
  end
end
