require 'rails_helper'

# Not on benefits, income £1,000 declared (fee £300, single, no children). The office is not excluded
# from evidence checks, so every full or part outcome gets one (EvidenceCheckSelector 'flagExtended').
RSpec.feature 'E2E variations: paper application, evidence check' do
  include E2eVariations::CommonSteps
  include E2eVariations::PaperSteps
  include E2eVariations::FollowUpSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Anna Smith' }

  before { sign_in_staff(evidence_checks: true) }

  context 'HMRC checks the income (NI number given)' do
    context 'HMRC income £1,000: full outcome' do
      before { stub_hmrc_income(1000) }

      scenario 'signed by the applicant: eligible, no letter', qa: 'C10' do
        process_paper_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter', qa: 'C22' do
        process_paper_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'HMRC income £1,700: part outcome' do
      before { stub_hmrc_income(1700) }

      scenario 'signed by the applicant: applicant part payment letter', qa: 'C11' do
        process_paper_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_applicant_letter(applicant_name,
                                says: ["You're eligible to get some money taken off the full fee", 'Your total monthly income'],
                                does_not_say: 'The applicant is eligible to get some money taken off')
      end

      scenario 'signed by a representative: representative part payment letter', qa: 'C23' do
        process_paper_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant is eligible to get some money taken off the full fee')

        pending "the representative letter says 'Your total monthly income'"
        expect_letter_to_say("The applicant's total monthly income")
      end
    end

    context 'HMRC income £5,000: none outcome' do
      before { stub_hmrc_income(5000) }

      scenario 'signed by the applicant: applicant over income letter', qa: 'C12' do
        process_paper_application(income: 1000, signed_by: :applicant)
        complete_hmrc_check

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: ['You need to pay the full amount.', 'Your total monthly income'],
                                does_not_say: 'The applicant needs to pay the full amount.')
      end

      scenario 'signed by a representative: representative over income letter', qa: 'C24' do
        process_paper_application(income: 1000, signed_by: :representative)
        complete_hmrc_check

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: ['The applicant needs to pay the full amount.', "The applicant's total monthly income"],
                                     does_not_say: 'You need to pay the full amount.')
      end
    end
  end

  context 'paper evidence (no NI number)' do
    context 'evidence request letter after processing' do
      scenario 'signed by the applicant: applicant evidence request letter', qa: 'C1' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)

        expect(page).to have_text('Evidence of income needs to be checked')
        expect_applicant_letter(applicant_name, says: 'we need more information about')

        pending 'the applicant gets the representative letter'
        expect_applicant_letter(applicant_name,
                                says: ['we need more information about your income', 'If you are employed'],
                                does_not_say: 'the applicant')
      end

      scenario 'signed by a representative: representative evidence request letter', qa: 'C13' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)

        expect(page).to have_text('Evidence of income needs to be checked')
        expect_representative_letter(applicant_name,
                                     says: ['we need more information about the applicant’s income', 'If the applicant is employed'])
      end

      { applicant: 'C1', representative: 'C13' }.each do |signed_by, qa_id|
        scenario "signed by the #{signed_by}: every evidence section of the template", qa: qa_id do
          process_paper_application(income: 1000, income_evidence: :paper, signed_by: signed_by)

          expect_letter_to_say('Wages')
          pending 'sections follow the declared income types since RST-2711, here wages only: needs a decision'
          ['Child maintenance', 'Benefits and tax credits', 'Rental income', 'Income from selling goods'].each do |section|
            expect_letter_to_say(section)
          end
        end

        scenario "signed by the #{signed_by}: template wording used with the DWP API on", qa: qa_id do
          allow(Settings).to receive(:dwp_api_enabled).and_return(true) # as in production
          process_paper_application(income: 1000, income_evidence: :paper, signed_by: signed_by)

          expect_letter_to_say('Prisoner\'s income')
          pending 'the letter never uses the newer wording shown on the letter templates page'
          ['Financial support from others', 'Cash gifts and prizes'].each { |section| expect_letter_to_say(section) }
        end
      end
    end

    context 'evidence income £1,000: full outcome' do
      scenario 'signed by the applicant: eligible, no letter', qa: 'C4' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 1000)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter', qa: 'C16' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 1000)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'evidence income £1,700: part outcome' do
      scenario 'signed by the applicant: applicant part payment letter', qa: 'C2' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 1700)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_applicant_letter(applicant_name,
                                says: ["You're eligible to get some money taken off the full fee", 'Your total monthly income'],
                                does_not_say: 'The applicant is eligible to get some money taken off')
      end

      scenario 'signed by a representative: representative part payment letter', qa: 'C14' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 1700)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant is eligible to get some money taken off the full fee')

        pending "the representative letter says 'Your total monthly income'"
        expect_letter_to_say("The applicant's total monthly income")
      end
    end

    context 'evidence income £5,000: none outcome' do
      scenario 'signed by the applicant: applicant over income letter', qa: 'C3' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        accept_paper_evidence(income: 5000)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: ['You need to pay the full amount.', 'Your total monthly income'],
                                does_not_say: 'The applicant needs to pay the full amount.')
      end

      scenario 'signed by a representative: representative over income letter', qa: 'C15' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        accept_paper_evidence(income: 5000)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: ['The applicant needs to pay the full amount.', "The applicant's total monthly income"],
                                     does_not_say: 'You need to pay the full amount.')
      end
    end

    context 'evidence rejected (requested sources not provided)' do
      scenario 'signed by the applicant: applicant evidence problem letter', qa: 'C5' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        reject_paper_evidence

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'You have to pay the fee of',
                                does_not_say: 'The applicant has to pay the fee of')
      end

      scenario 'signed by a representative: representative evidence problem letter', qa: 'C17' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        reject_paper_evidence

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant has to pay the fee of',
                                     does_not_say: 'You have to pay the fee of')
      end
    end

    context 'application returned, evidence not arrived' do
      context 'not a refund' do
        scenario 'signed by the applicant: applicant evidence not received letter', qa: 'C6' do
          process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_applicant_letter(applicant_name,
                                  says: "we're unable to process your application. You have to pay the full fee.",
                                  does_not_say: 'The applicant will have to pay the full fee.',
                                  letter: :return)

          pending 'QA asked for the date in bold, as in the representative letter'
          expect_due_date_in_bold
        end

        scenario 'signed by a representative: representative evidence not received letter', qa: 'C18' do
          process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_representative_letter(applicant_name,
                                       says: 'The applicant will have to pay the full fee.',
                                       does_not_say: 'You have to pay the full fee.',
                                       letter: :return)
          expect_due_date_in_bold
        end
      end

      context 'refund' do
        scenario 'signed by the applicant: applicant refund evidence not received letter', qa: 'C7' do
          process_paper_application(income: 1000, refund: true, income_evidence: :paper, signed_by: :applicant)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_applicant_letter(applicant_name,
                                  says: "we're unable to process your application and no refund will be issued",
                                  does_not_say: 'We wrote to you about the applicant’s Help with Fees application',
                                  letter: :return)

          pending 'QA asked for the date in bold, as in the representative letter'
          expect_due_date_in_bold
        end

        scenario 'signed by a representative: representative refund evidence not received letter', qa: 'C19' do
          process_paper_application(income: 1000, refund: true, income_evidence: :paper, signed_by: :representative)
          return_application_waiting_for_evidence(:not_arrived_or_late)

          expect(page).to have_text('Processing complete')
          expect_representative_letter(applicant_name,
                                       says: 'We wrote to you about the applicant’s Help with Fees application',
                                       letter: :return)
          expect_due_date_in_bold
        end
      end
    end

    context 'application returned, citizen not proceeding' do
      scenario 'signed by the applicant: applicant not proceeding letter', qa: 'C8' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        return_application_waiting_for_evidence(:citizen_not_processing)

        expect(page).to have_text('Processing complete')
        expect_applicant_letter(applicant_name,
                                says: 'you no longer wish to proceed with your application',
                                letter: :return)
      end

      scenario 'signed by a representative: representative not proceeding letter', qa: 'C20' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        return_application_waiting_for_evidence(:citizen_not_processing)

        expect(page).to have_text('Processing complete')
        pending 'no representative version: this letter is always addressed to the applicant'
        expect_representative_letter(applicant_name,
                                     says: 'you no longer wish to proceed with your application',
                                     letter: :return)
      end
    end

    context 'application returned, staff error' do
      scenario 'signed by the applicant: no letter', qa: 'C9' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :applicant)
        return_application_waiting_for_evidence(:staff_error)

        expect(page).to have_text('Processing complete')
        expect_no_letter
      end

      scenario 'signed by a representative: no letter', qa: 'C21' do
        process_paper_application(income: 1000, income_evidence: :paper, signed_by: :representative)
        return_application_waiting_for_evidence(:staff_error)

        expect(page).to have_text('Processing complete')
        expect_no_letter
      end
    end
  end
end
