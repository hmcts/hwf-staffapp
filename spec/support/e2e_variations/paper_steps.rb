# Paper application entered page by page - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module PaperSteps
    def process_paper_application(**form)
      form = answers(**form)
      click_button 'Start now'
      fill_in_fee_status(form)
      fill_in_personal_details(form)
      fill_in_application_details
      fill_in_savings(form)
      fill_in_benefits_or_income(form) unless form.savings_over_limit?
      fill_in_declaration(form)
      click_button 'Complete processing'
    end

    private

    def fill_in_fee_status(form)
      fill_in_date('application', 'date_received', Time.zone.yesterday)
      if form.refund
        choose 'application_refund_true'
        fill_in_date('application', 'date_fee_paid', 10.days.ago)
      else
        choose 'application_refund_false'
      end
      click_button 'Next'
    end

    def fill_in_personal_details(form)
      first_name, last_name = APPLICANT_NAME.split
      fill_in 'application_first_name', with: first_name
      fill_in 'application_last_name', with: last_name
      fill_in_date('application', 'date_of_birth', Date.new(1980, 1, 1))
      fill_in 'application_ni_number', with: form.ni_number
      choose 'application_married_false'
      click_button 'Next'
    end

    def fill_in_application_details
      fill_in 'application_fee', with: FEE
      first('input[id^="application_jurisdiction_id_"]').click
      fill_in 'application_form_name', with: 'C100'
      fill_in 'application_case_number', with: 'AB12'
      click_button 'Next'
    end

    def fill_in_savings(form)
      choose(form.savings_over_limit? ? 'application_choice_more' : 'application_choice_less')
      click_button 'Next'
    end

    def fill_in_benefits_or_income(form)
      if form.benefits
        choose 'application_benefits_true'
        click_button 'Next'
        answer_no_paper_benefits_evidence if form.benefits == :dwp_no
      else
        choose 'application_benefits_false'
        click_button 'Next'
        fill_in_income(form)
      end
    end

    def answer_no_paper_benefits_evidence
      choose 'No'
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
        choose 'application_statement_signed_by_legal_representative'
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
