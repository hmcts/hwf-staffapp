require 'rails_helper'

# Online, not on benefits, income £1,700 (fee £300, single, no children): part outcome, the applicant must pay £140.
# Staff then process the part payment from the 'Waiting for part-payments' list.
RSpec.feature 'E2E variations: online application, part payment' do
  include E2eVariations::CommonSteps
  include E2eVariations::OnlineSteps
  include E2eVariations::FollowUpSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Ms Anna Smith' }

  before { sign_in_staff }

  context 'part payment correct' do
    scenario 'signed by the applicant: processing complete, no letter', qa: 'D7' do
      process_online_application(income: 1700, signed_by: :applicant)
      accept_part_payment

      expect(page).to have_text('Processing complete')
      expect(page).to have_text('Copy reference into the case management system')
      expect_no_letter
    end

    scenario 'signed by a representative: processing complete, no letter', qa: 'D10' do
      process_online_application(income: 1700, signed_by: :representative)
      accept_part_payment

      expect(page).to have_text('Processing complete')
      expect(page).to have_text('Copy reference into the case management system')
      expect_no_letter
    end
  end

  context 'part payment incorrect' do
    scenario 'signed by the applicant: applicant part payment problem letter', qa: 'D8' do
      process_online_application(income: 1700, signed_by: :applicant)
      reject_part_payment

      expect(page).to have_text('Processing complete')
      expect_applicant_letter(applicant_name, says: 'However, we are unable to accept it', letter: :return)

      pending 'the applicant gets the representative letter'
      expect_applicant_letter(applicant_name,
                              says: ['We have received your part-payment towards your fee.',
                                     "we're unable to process your application and you will have to pay the full fee"],
                              does_not_say: 'the applicant will have to pay the full fee',
                              letter: :return)
    end

    scenario 'signed by a representative: representative part payment problem letter', qa: 'D11' do
      process_online_application(income: 1700, signed_by: :representative)
      reject_part_payment

      expect(page).to have_text('Processing complete')
      expect_representative_letter(applicant_name,
                                   says: 'We have received the part-payment towards the fee. However, we are unable to accept it',
                                   letter: :return)
    end
  end

  context 'part payment not received, application returned' do
    scenario 'signed by the applicant: applicant part payment not received letter', qa: 'D9' do
      process_online_application(income: 1700, signed_by: :applicant)
      return_application_waiting_for_part_payment

      expect(page).to have_text('Processing complete')
      expect_applicant_letter(applicant_name,
                              says: "As we haven't received payment, we're unable to process your application.",
                              does_not_say: "We wrote to you about the applicant's Help with Fees application",
                              letter: :return)
    end

    scenario 'signed by a representative: representative part payment not received letter', qa: 'D12' do
      process_online_application(income: 1700, signed_by: :representative)
      return_application_waiting_for_part_payment

      expect(page).to have_text('Processing complete')
      expect_representative_letter(applicant_name,
                                   says: "We wrote to you about the applicant's Help with Fees application",
                                   letter: :return)
    end
  end
end
