# Staff steps after processing: evidence checks, part payments and manager overrides
# - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module FollowUpSteps
    # HMRC API stubbed like features/support/helpers/datashare_helper.rb; paye is the monthly income HMRC returns
    def stub_hmrc_income(monthly_income)
      hmrc_api = instance_double(HwfHmrcApi::Connection)
      allow(HwfHmrcApi).to receive(:new).and_return(hmrc_api)
      allow(hmrc_api).to receive(:match_user)
      allow(hmrc_api).to receive_messages(child_tax_credits: [], working_tax_credits: [],
                                          paye: { 'income' => [{ 'taxablePay' => monthly_income }] },
                                          authentication: hmrc_authentication)
    end

    def hmrc_authentication
      instance_double(HwfHmrcApi::Authentication, access_token: 1, expires_in: 1.hour.from_now)
    end

    # Processing an application with an NI number ends on the HMRC check page
    def complete_hmrc_check
      click_button 'Submit'
      choose 'hmrc_check_additional_income_false'
      click_button 'Next'
      click_button 'Complete processing'
    end

    def open_application_waiting_for_evidence
      visit root_path
      click_link 'Waiting for evidence'
      within('main table tbody') { first('a').click } # the only application in this test
    end

    def accept_paper_evidence(income:)
      open_application_waiting_for_evidence
      click_link 'Start now'
      choose 'evidence_correct_true'
      click_button 'Next'
      fill_in 'evidence_income', with: income
      click_button 'Next'
      click_link 'Next'
      click_button 'Complete processing'
    end

    def reject_paper_evidence
      open_application_waiting_for_evidence
      click_link 'Start now'
      choose 'evidence_correct_false'
      click_button 'Next'
      check 'Requested sources not provided'
      click_button 'Next'
      click_button 'Complete processing'
    end

    # reason: :not_arrived_or_late, :citizen_not_processing or :staff_error
    def return_application_waiting_for_evidence(reason)
      open_application_waiting_for_evidence
      find('summary', text: "What to do if evidence hasn't arrived").click
      click_link 'Return application'
      choose "evidence_incorrect_reason_#{reason}"
      fill_in 'evidence_staff_error_details', with: 'Wrong fee entered' if reason == :staff_error
      click_button 'Next'
    end

    def open_application_waiting_for_part_payment
      visit root_path
      click_link 'Waiting for part-payments'
      within('main table tbody') { first('a').click } # the only application in this test
    end

    def accept_part_payment
      open_application_waiting_for_part_payment
      click_link 'Start now'
      choose 'part_payment_correct_true'
      click_button 'Next'
      click_button 'Complete processing'
    end

    def reject_part_payment
      open_application_waiting_for_part_payment
      click_link 'Start now'
      choose 'part_payment_correct_false'
      fill_in 'part_payment_incorrect_reason', with: 'Cheque is for the wrong amount'
      click_button 'Next'
      click_button 'Complete processing'
    end

    def return_application_waiting_for_part_payment
      open_application_waiting_for_part_payment
      find('summary', text: 'What to do when a part payment has not been received').click
      click_button 'Return application'
    end

    # A failed benefits application, later: staff record that the benefit evidence did not arrive
    def record_benefit_evidence_not_received
      allow(Settings).to receive(:dwp_api_enabled).and_return(true) # the form only shows with the DWP API on, as in production
      visit root_path
      click_link 'Processed applications'
      within('main table tbody') { first('a').click } # the only application in this test
      choose 'benefit_evidence_evidence_false'
      click_button 'Save and Continue'
    end

    # On the complete page of a none outcome
    def grant_help_with_fees_by_manager
      choose 'Your delivery manager has allowed discretion with this application'
      click_button 'Update application'
    end
  end
end
