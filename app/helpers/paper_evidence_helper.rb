module PaperEvidenceHelper

  def error_message_partial(application)
    @error_message_partial ||= benefit_check_error_message(application)
  end

  def show_dwp_retry_button?(application)
    Settings.dwp_retry_button_enabled && application.last_benefit_check.try(:dwp_result) == 'Rate limited'
  end

  private

  def benefit_check_error_message(application)
    if missing_data?(application)
      'missing_details'
    elsif no_dwp_outcome?(application)
      'technical_error'
    elsif discretion_applied(application) == true
      nil
    else
      last_benefit_check_result_partial(application)
    end
  end

  def missing_data?(application)
    !BenefitCheckRunner.new(application).can_run?
  end

  def last_benefit_check_result(application)
    application.last_benefit_check.try(:dwp_result).try(:downcase)
  end

  def no_dwp_outcome?(application)
    application.last_benefit_check.try(:dwp_result).nil? && discretion_applied(application).nil?
  end

  def discretion_applied(application)
    application.detail.discretion_applied
  end

  # A failure the DWP monitor doesn't count as an outage says the application failed - see CHANGELOG.md
  def last_benefit_check_result_partial(application)
    partial = dwp_result_partial(application)
    return 'dwp_failed' if ['no_record', 'technical_error'].include?(partial) && failed_without_outage?(application)

    partial
  end

  def failed_without_outage?(application)
    last_benefit_check = application.last_benefit_check
    last_benefit_check.present? && !last_benefit_check.dwp_outage_failure?
  end

  def dwp_result_partial(application)
    case last_benefit_check_result(application)
    when "no", "undetermined", "deceased", "deleted", "superseded"
      'no_record'
    when 'server unavailable', 'unspecified error', 'badrequest', 'technical fault', 'invalidrequest'
      'technical_error'
    when 'rate limited'
      'rate_limit_error'
    end
  end
end
