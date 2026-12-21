# End-to-end variations: paper and online applications entered through the UI, one scenario per outcome.
# Only the office, jurisdiction and staff user come from factories - see CHANGELOG.md
module E2eVariations
  APPLICANT_NAME = 'Anna Smith'.freeze
  REPRESENTATIVE_NAME = 'Rob Lawyer'.freeze
  FEE = 300
  SUBMISSION_TOKEN = 'e2e-variations-token'.freeze

  # What the application form says.
  #   signed_by: :applicant, :representative (legal representative) or :litigation_friend
  #   refund:    true when the fee was paid 10 days ago
  #   discretion: nil, or :granted / :refused when the refunded fee was paid 4 months ago
  #   benefits:  nil (not on benefits), :dwp_yes, :dwp_no or :dwp_fault (DWP check failed with a technical fault)
  #   paper_evidence_of_benefits: staff answer when DWP did not say yes
  #   income:    monthly income, when not on benefits
  #   savings:   :under_limit or :over_limit
  #   income_evidence: :hmrc (NI number given, HMRC checks the income) or :paper (no NI number, paper evidence)
  #   probate:   true for a probate case
  Answers = Struct.new(:signed_by, :refund, :discretion, :benefits, :paper_evidence_of_benefits, :income, :savings,
                       :income_evidence, :probate, keyword_init: true) do
    def representative?
      signed_by != :applicant
    end

    def dwp_said_yes?
      benefits == :dwp_yes
    end

    def dwp_down_without_evidence?
      benefits == :dwp_fault && !paper_evidence_of_benefits
    end

    def savings_over_limit?
      savings == :over_limit
    end

    def ni_number
      return if income_evidence == :paper

      case benefits
      when :dwp_yes then Settings.dwp_mock.ni_number_yes.first
      when :dwp_no then Settings.dwp_mock.ni_number_no.first
      when :dwp_fault then Settings.dwp_mock.ni_number_technical_fault.first
      else 'AB123456A'
      end
    end
  end

  module CommonSteps
    # evidence_checks: false uses an office excluded from evidence checks; true gets one on every income
    # application with a full or part outcome (EvidenceCheckSelector 'flagExtended')
    def sign_in_staff(evidence_checks: false)
      entity_code = evidence_checks ? 'MA105' : 'NB243'
      office = create(:office, jurisdictions: [create(:jurisdiction)], entity_code: entity_code)
      user = create(:user, office: office)
      use_production_settings

      visit new_user_session_path
      fill_in 'user_email', with: user.email
      fill_in 'user_password', with: user.password
      click_button 'Sign in'
      expect(page).to have_text('Find an application') # waits for the dashboard in a real browser
    end

    def use_production_settings
      allow(Settings).to receive(:dwp_api_enabled).and_return(true) # always on in production
      FeatureSwitching.create!(feature_key: 'band_calculation', enabled: true) # the calculation production uses
    end

    # rubocop:disable Metrics/ParameterLists
    def answers(signed_by:, refund: false, discretion: nil, benefits: nil, paper_evidence_of_benefits: false,
      income: nil, savings: :under_limit, income_evidence: :hmrc, probate: false)
      Answers.new(signed_by: signed_by, refund: refund, discretion: discretion, benefits: benefits,
                  paper_evidence_of_benefits: paper_evidence_of_benefits, income: income, savings: savings,
                  income_evidence: income_evidence, probate: probate)
    end
    # rubocop:enable Metrics/ParameterLists

    def fill_in_date(prefix, field, date)
      fill_in "#{prefix}_day_#{field}", with: date.day
      fill_in "#{prefix}_month_#{field}", with: date.month
      fill_in "#{prefix}_year_#{field}", with: date.year
    end
  end
end
