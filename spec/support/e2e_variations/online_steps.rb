# Online application submitted like the public app does, then processed by staff
# - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module OnlineSteps
    def process_online_application(**form)
      form = answers(**form)
      look_up_online_application(submit_online_application(form))

      fill_in_online_application_details(form)
      return if form.discretion == :refused # staff cannot complete processing

      answer_online_benefits_evidence(form) if form.benefits && !form.dwp_said_yes?
      return if form.dwp_down_without_evidence? # staff cannot complete processing

      click_button 'Complete processing'
    end

    private

    def fill_in_online_application_details(form)
      fill_in_date('online_application', 'date_received', Time.zone.today)
      choose "online_application_discretion_applied_#{form.discretion == :granted}" if form.discretion
      fill_in 'online_application_fee', with: FEE
      first('input[id^="online_application_jurisdiction_id_"]').click
      click_button 'Next'
    end

    def look_up_online_application(reference)
      visit root_path
      fill_in 'Reference', with: reference
      click_button 'Look up'
    end

    def answer_online_benefits_evidence(form)
      choose "online_application_benefits_override_#{form.paper_evidence_of_benefits}"
      click_button 'Next'
    end

    def submit_online_application(form)
      allow(Settings.submission).to receive(:token).and_return(SUBMISSION_TOKEN)
      session = ActionDispatch::Integration::Session.new(Rails.application)
      session.post '/api/submissions',
                   params: { locale: 'en', online_application: online_submission(form) },
                   headers: { 'Authorization' => ActionController::HttpAuthentication::Token.encode_credentials(SUBMISSION_TOKEN) }
      JSON.parse(session.response.body).fetch('message')
    end

    def online_submission(form)
      first_name, last_name = APPLICANT_NAME.split
      {
        married: false, over_66: false, over_16: true, children: 0, probate: false,
        min_threshold_exceeded: form.savings_over_limit?, max_threshold_exceeded: form.savings_over_limit?,
        amount: form.savings_over_limit? ? 16000 : 0,
        benefits: form.benefits.present?,
        income: form.income, income_period: 'last_month', income_kind: { applicant: ['wage'] },
        refund: form.refund, date_fee_paid: online_date_fee_paid(form),
        case_number: 'AB12', form_name: 'C100', date_of_birth: '1980-01-01',
        title: 'Ms', first_name: first_name, last_name: last_name, address: '1 The Street', postcode: 'SW1A 1AA',
        email_contact: false, phone_contact: false, post_contact: true, feedback_opt_in: false,
        calculation_scheme: 'q4_23'
      }.merge(online_identity(form), online_signed_by(form))
    end

    def online_date_fee_paid(form)
      return unless form.refund

      (form.discretion ? 4.months.ago : 10.days.ago).to_date.iso8601
    end

    # Without an NI number the applicant gives a Home Office reference, so the income evidence is on paper
    def online_identity(form)
      return { ni_number: form.ni_number } if form.ni_number

      { ho_number: 'L1234567' }
    end

    def online_signed_by(form)
      return { statement_signed_by: 'applicant' } unless form.representative?

      first_name, last_name = REPRESENTATIVE_NAME.split
      { statement_signed_by: form.signed_by == :litigation_friend ? 'litigation_friend' : 'legal_representative',
        applying_on_behalf: true,
        legal_representative_first_name: first_name, legal_representative_last_name: last_name,
        legal_representative_organisation_name: 'Law Ltd', legal_representative_position: 'solicitor' }
    end
  end
end
