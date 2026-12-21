require 'rails_helper'

# Not on benefits: the income calculation decides the outcome (fee £300, single, no children, savings under the limit)
RSpec.feature 'E2E variations: paper application, income route' do
  include E2eVariations::CommonSteps
  include E2eVariations::PaperSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Anna Smith' }

  before { sign_in_staff }

  context 'full outcome (income £1,000)' do
    context 'not a refund' do
      scenario 'signed by the applicant: eligible, no letter', qa: 'F8' do
        process_paper_application(income: 1000, signed_by: :applicant)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end

      scenario 'signed by a representative: eligible, no letter', qa: 'G8' do
        process_paper_application(income: 1000, signed_by: :representative)

        expect(page).to have_text('Eligible for help with fees')
        expect_no_letter
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant full refund letter', qa: 'F7' do
        process_paper_application(income: 1000, refund: true, signed_by: :applicant)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_applicant_letter(applicant_name,
                                says: 'We have received your refund Help with Fees application.',
                                does_not_say: "We have received the applicant's refund")
      end

      scenario 'signed by a representative: representative full refund letter', qa: 'G7' do
        process_paper_application(income: 1000, refund: true, signed_by: :representative)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_representative_letter(applicant_name,
                                     says: "We have received the applicant's refund Help with Fees application.",
                                     does_not_say: 'We have received your refund')
      end
    end
  end

  context 'part outcome (income £1,700)' do
    context 'not a refund' do
      scenario 'signed by the applicant: applicant part payment letter', qa: 'F1' do
        process_paper_application(income: 1700, signed_by: :applicant)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_applicant_letter(applicant_name,
                                says: ["You're eligible to get some money taken off the full fee", 'Your total monthly income'],
                                does_not_say: 'The applicant is eligible to get some money taken off')
      end

      scenario 'signed by a representative: representative part payment letter', qa: 'G1' do
        process_paper_application(income: 1700, signed_by: :representative)

        expect(page).to have_text('The applicant must pay £140 towards the fee')
        expect_representative_letter(applicant_name,
                                     says: 'The applicant is eligible to get some money taken off the full fee')

        pending "the representative letter says 'Your total monthly income'"
        expect_letter_to_say("The applicant's total monthly income")
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant part refund letter', qa: 'F2' do
        process_paper_application(income: 1700, refund: true, signed_by: :applicant)

        expect(page).to have_text('The amount to be refunded should be £160')
        expect_applicant_letter(applicant_name,
                                says: 'the amount to be refunded back to you',
                                does_not_say: 'the applicant is entitled to a partial refund')
      end

      scenario 'signed by a representative: representative part refund letter', qa: 'G2' do
        process_paper_application(income: 1700, refund: true, signed_by: :representative)

        expect(page).to have_text('The amount to be refunded should be £160')
        expect_representative_letter(applicant_name,
                                     says: 'the applicant is entitled to a partial refund',
                                     does_not_say: 'the amount to be refunded back to you')

        pending "the representative letter says 'Your total monthly income'"
        expect_letter_to_say("The applicant's total monthly income")
      end
    end
  end

  context 'none outcome (income £5,000)' do
    context 'not a refund' do
      scenario 'signed by the applicant: applicant over income letter', qa: 'F3' do
        process_paper_application(income: 5000, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: ['You need to pay the full amount.', 'Your total monthly income'],
                                does_not_say: 'The applicant needs to pay the full amount.')
      end

      scenario 'signed by a representative: representative over income letter', qa: 'G3' do
        process_paper_application(income: 5000, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: ['The applicant needs to pay the full amount.', "The applicant's total monthly income"],
                                     does_not_say: 'You need to pay the full amount.')
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant refund not eligible letter', qa: 'F4' do
        process_paper_application(income: 5000, refund: true, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'meaning that you are not eligible for a refund of the fee paid',
                                does_not_say: 'meaning that the applicant is not eligible for a refund of the fee paid')
      end

      scenario 'signed by a representative: representative refund not eligible letter', qa: 'G4' do
        process_paper_application(income: 5000, refund: true, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'meaning that the applicant is not eligible for a refund of the fee paid')
      end
    end
  end

  context 'signed by a litigation friend' do
    scenario 'full outcome, refund: representative full refund letter' do
      process_paper_application(income: 1000, refund: true, signed_by: :litigation_friend)

      expect(page).to have_text('The amount to be refunded should be £300')
      expect_representative_letter(applicant_name,
                                   says: "We have received the applicant's refund Help with Fees application.",
                                   does_not_say: 'We have received your refund')
    end

    scenario 'none outcome, not a refund: representative over income letter' do
      process_paper_application(income: 5000, signed_by: :litigation_friend)

      expect(page).to have_text('Not eligible for help with fees')
      expect_representative_letter(applicant_name,
                                   says: ['The applicant needs to pay the full amount.', "The applicant's total monthly income"],
                                   does_not_say: 'You need to pay the full amount.')
    end
  end

  context 'probate case' do
    scenario 'full outcome, signed by the applicant: eligible, no letter' do
      process_paper_application(income: 1000, probate: true, signed_by: :applicant)

      expect(page).to have_text('Eligible for help with fees')
      expect_no_letter
    end
  end
end
