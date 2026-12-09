# End-to-end variations: paper and online applications entered through the UI, one scenario per outcome.
# Only the office, jurisdiction and staff user come from factories - see CHANGELOG.md
module E2eVariations
  APPLICANT_NAME = 'Anna Smith'.freeze
  REPRESENTATIVE_NAME = 'Rob Lawyer'.freeze
  FEE = 300
  SUBMISSION_TOKEN = 'e2e-variations-token'.freeze

  # What the application form says.
  #   signed_by: :applicant or :representative
  #   benefits:  nil (not on benefits), :dwp_yes or :dwp_no (no paper evidence either)
  #   income:    monthly income, when not on benefits
  #   savings:   :under_limit or :over_limit
  Answers = Struct.new(:signed_by, :refund, :benefits, :income, :savings, keyword_init: true) do
    def representative?
      signed_by == :representative
    end

    def savings_over_limit?
      savings == :over_limit
    end

    def ni_number
      case benefits
      when :dwp_yes then Settings.dwp_mock.ni_number_yes.first
      when :dwp_no then Settings.dwp_mock.ni_number_no.first
      else 'AB123456A'
      end
    end
  end

  module CommonSteps
    def sign_in_staff
      office = create(:office, jurisdictions: [create(:jurisdiction)], entity_code: 'NB243') # no random evidence check
      user = create(:user, office: office)
      FeatureSwitching.create!(feature_key: 'band_calculation', enabled: true) # the calculation production uses

      visit new_user_session_path
      fill_in 'user_email', with: user.email
      fill_in 'user_password', with: user.password
      click_button 'Sign in'
    end

    def answers(signed_by:, refund: false, benefits: nil, income: nil, savings: :under_limit)
      Answers.new(signed_by: signed_by, refund: refund, benefits: benefits, income: income, savings: savings)
    end

    def fill_in_date(prefix, field, date)
      fill_in "#{prefix}_day_#{field}", with: date.day
      fill_in "#{prefix}_month_#{field}", with: date.month
      fill_in "#{prefix}_year_#{field}", with: date.year
    end
  end
end
