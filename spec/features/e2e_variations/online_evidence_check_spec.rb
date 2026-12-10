require 'rails_helper'

# Online, not on benefits, income £1,000 declared (fee £300, single, no children). The office is not excluded
# from evidence checks, so every full or part outcome gets one (EvidenceCheckSelector 'flagExtended').
RSpec.feature 'E2E variations: online application, evidence check' do
  include E2eVariations::CommonSteps
  include E2eVariations::OnlineSteps
  include E2eVariations::FollowUpSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Ms Anna Smith' }

  before { sign_in_staff(evidence_checks: true) }

  context 'HMRC checks the income (NI number given)' do
    context 'HMRC income £1,000: full outcome' do
      before { stub_hmrc_income(1000) }

      scenario 'signed by the applicant: eligible, no letter' do
        process_online_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter' do
        process_online_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'HMRC income £1,700: part outcome' do
      before { stub_hmrc_income(1700) }

      scenario 'signed by the applicant: applicant part payment letter' do
        process_online_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_applicant_letter(applicant_name,
                                says: "You're eligible to get some money taken off the full fee",
                                does_not_say: 'The applicant is eligible to get some money taken off')
      end

      scenario 'signed by a representative: representative part payment letter' do
        process_online_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant is eligible to get some money taken off the full fee')
      end
    end

    context 'HMRC income £5,000: none outcome' do
      before { stub_hmrc_income(5000) }

      scenario 'signed by the applicant: applicant over income letter' do
        process_online_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'You need to pay the full amount.',
                                does_not_say: 'The applicant needs to pay the full amount.')
      end

      scenario 'signed by a representative: representative over income letter' do
        process_online_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant needs to pay the full amount.',
                                     does_not_say: 'You need to pay the full amount.')
      end
    end
  end

  context 'paper evidence (no NI number, Home Office reference instead)' do
    context 'evidence request letter after processing' do
      scenario 'signed by the applicant: applicant evidence request letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)

        expect(page).to have_text('Evidence of income needs to be checked')
        expect_applicant_letter(applicant_name,
                                says: 'we need more information about the applicant’s income')
      end

      scenario 'signed by a representative: representative evidence request letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)

        expect(page).to have_text('Evidence of income needs to be checked')
        expect_representative_letter(applicant_name,
                                     says: 'we need more information about the applicant’s income')
      end
    end

    context 'evidence income £1,000: full outcome' do
      scenario 'signed by the applicant: eligible, no letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 1000)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 1000)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'evidence income £1,700: part outcome' do
      scenario 'signed by the applicant: applicant part payment letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 1700)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_applicant_letter(applicant_name,
                                says: "You're eligible to get some money taken off the full fee",
                                does_not_say: 'The applicant is eligible to get some money taken off')
      end

      scenario 'signed by a representative: representative part payment letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 1700)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant is eligible to get some money taken off the full fee')
      end
    end

    context 'evidence income £5,000: none outcome' do
      scenario 'signed by the applicant: applicant over income letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 5000)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'You need to pay the full amount.',
                                does_not_say: 'The applicant needs to pay the full amount.')
      end

      scenario 'signed by a representative: representative over income letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 5000)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant needs to pay the full amount.',
                                     does_not_say: 'You need to pay the full amount.')
      end
    end

    context 'evidence rejected (requested sources not provided)' do
      scenario 'signed by the applicant: applicant evidence problem letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        reject_paper_evidence

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'You have to pay the fee of',
                                does_not_say: 'The applicant has to pay the fee of')
      end

      scenario 'signed by a representative: representative evidence problem letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        reject_paper_evidence

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant has to pay the fee of',
                                     does_not_say: 'You have to pay the fee of')
      end
    end

    context 'application returned, evidence not arrived' do
      context 'not a refund' do
        scenario 'signed by the applicant: applicant evidence not received letter' do
          process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_applicant_letter(applicant_name,
                                  says: "we're unable to process your application. You have to pay the full fee.",
                                  does_not_say: 'The applicant will have to pay the full fee.',
                                  letter: :return)
        end

        scenario 'signed by a representative: representative evidence not received letter' do
          process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_representative_letter(applicant_name,
                                       says: 'The applicant will have to pay the full fee.',
                                       does_not_say: 'You have to pay the full fee.',
                                       letter: :return)
        end
      end

      context 'refund' do
        scenario 'signed by the applicant: applicant refund evidence not received letter' do
          process_online_application(income: 1000, refund: true, income_evidence: :paper, signed_by: :applicant)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_applicant_letter(applicant_name,
                                  says: "we're unable to process your application and no refund will be issued",
                                  does_not_say: 'We wrote to you about the applicant’s Help with Fees application',
                                  letter: :return)
        end

        scenario 'signed by a representative: representative refund evidence not received letter' do
          process_online_application(income: 1000, refund: true, income_evidence: :paper, signed_by: :representative)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_representative_letter(applicant_name,
                                       says: 'We wrote to you about the applicant’s Help with Fees application',
                                       letter: :return)
        end
      end
    end

    context 'application returned, citizen not proceeding' do
      scenario 'signed by the applicant: applicant not proceeding letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        return_application_waiting_for_evidence(:citizen_not_processing)

        expect(page).to have_text('Processing complete')
        expect_applicant_letter(applicant_name,
                                says: 'you no longer wish to proceed with your application',
                                letter: :return)
      end

      scenario 'signed by a representative: representative not proceeding letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        return_application_waiting_for_evidence(:citizen_not_processing)

        expect(page).to have_text('Processing complete')
        pending 'no representative version: this letter is always addressed to the applicant'
        expect_representative_letter(applicant_name,
                                     says: 'you no longer wish to proceed with your application',
                                     letter: :return)
      end
    end

    context 'application returned, staff error' do
      scenario 'signed by the applicant: no letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        return_application_waiting_for_evidence(:staff_error)

        expect(page).to have_text('Processing complete')
        expect_no_letter
      end

      scenario 'signed by a representative: no letter' do
        process_online_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        return_application_waiting_for_evidence(:staff_error)

        expect(page).to have_text('Processing complete')
        expect_no_letter
      end
    end
  end
end
