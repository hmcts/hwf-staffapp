module ResultHelper

  def display_savings?(application)
    application.detail.discretion_applied != false
  end

  def display_savings_failed_letter?(application)
    return false if application.saving.blank?
    !application.saving.passed?
  end

  def display_income_failed_letter?(application)
    if application.evidence_check
      return income_increase?(application)
    elsif application.income_max_threshold_exceeded.nil?
      return false
    end
    application.income_max_threshold_exceeded
  end

  def income_failed_letter_key(application)
    if applicant_income_letter?(application)
      'new_letters.reject.reject_over_income_no_rep_html'
    else
      'new_letters.reject.reject_over_income_html'
    end
  end

  def income_failed_letter_income_type(application)
    owner = applicant_income_letter?(application) ? 'Your' : "The applicant's"
    income_duration_type(application, owner: owner)
  end

  # Applicant wording only after an evidence check, other routes unchanged - see CHANGELOG.md
  def applicant_income_letter?(application)
    application.evidence_check.present? && application.detail.statement_signed_by == 'applicant'
  end

  def display_benefit_failed_letter?(application)
    # Accepted paper evidence wins over the DWP result - see CHANGELOG.md
    return false if application.benefits != true || application.benefit_override&.correct
    checks = application.benefit_checks
    # No DWP check while DWP was offline: the paper evidence answer decides - see CHANGELOG.md
    return application.benefit_override&.correct == false if checks.blank?
    !checks.last.benefits_valid?
  end

  def display_benefit_evidence_not_eligible_letter?(application)
    return false unless application.appeal&.correct == false

    checks = application.benefit_checks

    return false if application.benefits != true || checks.blank?

    !checks.last.benefits_valid?
  end

  def display_evidence_failed_letter?(application)
    checks = application.evidence_check
    return false if checks.blank?
    checks.incorrect_reason_category.present? && checks.correct == false
  end

  def income_value(application)
    return currency_format(application.evidence_check.income) if application.evidence_check&.income&.positive?

    return currency_format(application.income) unless application.income.nil?
    if application.income_min_threshold_exceeded == true &&
       application.income_max_threshold_exceeded == true
      income = currency_format(application.income_max_threshold)
      "More than #{income}"
    end
  end

  def saving_value(application)
    if application.saving.max_threshold_exceeded
      max_threshold = currency_format(application.saving.try(:max_threshold))
      "#{max_threshold} or more"
    else
      currency_format(application.saving.try(:amount))
    end
  end

  def currency_format(value)
    return unless value
    number_to_currency(value, precision: 2).gsub('.00', '')
  end

  def exceeds_saving_threshold?(application)
    application.saving.over_66 || application.saving.max_threshold_exceeded
  end

  def exceeds_fee_threshold?(application)
    application.detail.fee.between?(1421.0, 4999.0) && application.saving.amount > (3.0 * application.detail.fee)
  end

  def exceeds_lower_fee_threshold?(application)
    application.saving.amount > Settings.ucd_savings_threshold.minimum_value && application.detail.fee < 1420.0
  end

  def display_threshold(application)
    if exceeds_saving_threshold?(application)
      currency_format(Settings.savings_threshold.maximum_value)
    elsif exceeds_fee_threshold?(application)
      currency_format(3.0 * application.detail.fee)
    elsif exceeds_lower_fee_threshold?(application)
      currency_format(Settings.ucd_savings_threshold.minimum_value)
    end
  end

end
