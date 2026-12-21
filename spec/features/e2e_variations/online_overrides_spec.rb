require 'rails_helper'

# Staff decisions that change the outcome: a manager granting help with fees on the complete page,
# and Delivery Manager discretion for a refund paid more than 3 months before the application.
RSpec.feature 'E2E variations: online application, overrides and discretion' do
  include E2eVariations::CommonSteps
  include E2eVariations::OnlineSteps
  include E2eVariations::FollowUpSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Ms Anna Smith' }

  before { sign_in_staff }

  context 'none outcome (income £5,000), manager grants help with fees' do
    scenario 'signed by the applicant: granted, no letter', qa: 'H11' do
      process_online_application(income: 5000, signed_by: :applicant)
      grant_help_with_fees_by_manager

      expect(page).to have_text('Granted help with fees')
      expect(page).to have_text("Passed (by manager's decision)")
      expect_no_letter
    end

    scenario 'signed by a representative: granted, no letter', qa: 'I11' do
      process_online_application(income: 5000, signed_by: :representative)
      grant_help_with_fees_by_manager

      expect(page).to have_text('Granted help with fees')
      expect(page).to have_text("Passed (by manager's decision)")
      expect_no_letter
    end
  end

  context 'refund paid 4 months before the application' do
    context 'discretion granted, full outcome (income £1,000)' do
      scenario 'signed by the applicant: applicant full refund letter', qa: 'H10' do
        process_online_application(income: 1000, refund: true, discretion: :granted, signed_by: :applicant)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_applicant_letter(applicant_name,
                                says: 'We have received your refund Help with Fees application.',
                                does_not_say: "We have received the applicant's refund")
      end

      scenario 'signed by a representative: representative full refund letter', qa: 'I10' do
        process_online_application(income: 1000, refund: true, discretion: :granted, signed_by: :representative)

        expect(page).to have_text('The amount to be refunded should be £300')
        expect_representative_letter(applicant_name,
                                     says: "We have received the applicant's refund Help with Fees application.",
                                     does_not_say: 'We have received your refund')
      end
    end

    context 'discretion refused' do
      scenario 'staff are sent back to the start page' do
        process_online_application(income: 1000, refund: true, discretion: :refused, signed_by: :applicant)

        expect(page).to have_text('You decided not to continue processing the application received more than 3 months ago')
        expect_no_letter
      end
    end
  end
end
