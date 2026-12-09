# Paper application entered page by page - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module PaperSteps
    def process_paper_application(**form)
      form = answers(**form)
      click_button 'Start now'
      fill_in_fee_status(form)
      return if form.discretion == :refused # the application cannot go past the fee status page

      fill_in_personal_details(form)
      fill_in_application_details(form)
      fill_in_savings(form)
      fill_in_benefits_or_income(form) unless form.savings_over_limit?
      return if form.dwp_down_without_evidence? # staff are sent back to the dashboard

      fill_in_declaration(form)
      click_button 'Complete processing'
    end

    private

    def fill_in_fee_status(form)
      fill_in_date('application', 'date_received', Time.zone.yesterday)
      if form.refund
        choose 'application_refund_true'
        fill_in_date('application', 'date_fee_paid', form.discretion ? 4.months.ago : 10.days.ago)
      else
        choose 'application_refund_false'
      end
      fill_in_discretion(form) if form.discretion
      click_button 'Next'
    end

    def fill_in_discretion(form)
      if form.discretion == :granted
        choose 'application_discretion_applied_true'
        fill_in 'application_discretion_manager_name', with: 'Dan Manager'
        fill_in 'application_discretion_reason', with: 'Applicant was in hospital'
      else
        choose 'application_discretion_applied_false'
      end
    end

    def fill_in_personal_details(form)
      first_name, last_name = APPLICANT_NAME.split
      fill_in 'application_first_name', with: first_name
      fill_in 'application_last_name', with: last_name
      fill_in_date('application', 'date_of_birth', Date.new(1980, 1, 1))
      fill_in 'application_ni_number', with: form.ni_number if form.ni_number
      choose 'application_married_false'
      click_button 'Next'
    end

    def fill_in_application_details(form)
      fill_in 'application_fee', with: FEE
      first('input[id^="application_jurisdiction_id_"]').click
      fill_in 'application_form_name', with: 'C100'
      fill_in 'application_case_number', with: 'AB12'
      fill_in_probate if form.probate
      click_button 'Next'
    end

    def fill_in_probate
      check 'application_probate'
      fill_in 'application_deceased_name', with: 'John Smith'
      fill_in_date('application', 'date_of_death', 1.month.ago)
    end

    def fill_in_savings(form)
      choose(form.savings_over_limit? ? 'application_choice_more' : 'application_choice_less')
      click_button 'Next'
    end

    def fill_in_benefits_or_income(form)
      if form.benefits
        choose 'application_benefits_true'
        click_button 'Next'
        answer_paper_benefits_evidence(form) unless form.dwp_said_yes?
      else
        choose 'application_benefits_false'
        click_button 'Next'
        fill_in_income(form)
      end
    end

    def answer_paper_benefits_evidence(form)
      choose(form.paper_evidence_of_benefits ? 'Yes' : 'No')
      click_button 'Next'
    end

    def fill_in_income(form)
      choose 'application_dependents_false'
      click_button 'Next'
      check 'application_income_kind_applicant_wage'
      click_button 'Next'
      fill_in 'application_income', with: form.income
      choose 'application_income_period_last_month'
      click_button 'Next'
    end

    def fill_in_declaration(form)
      if form.representative?
        choose "application_statement_signed_by_#{form.signed_by == :litigation_friend ? 'litigation_friend' : 'legal_representative'}"
        click_button 'Next'
        fill_in_representative
      else
        choose 'application_statement_signed_by_applicant'
      end
      click_button 'Next'
    end

    def fill_in_representative
      first_name, last_name = REPRESENTATIVE_NAME.split
      fill_in 'application_first_name', with: first_name
      fill_in 'application_last_name', with: last_name
      fill_in 'application_organisation', with: 'Law Ltd'
    end
  end
end
