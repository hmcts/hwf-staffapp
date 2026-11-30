class ApplicationCalculation
  def initialize(application)
    @application = application
  end

  def run
    if @application.saving.passed?
      if @application.benefits
        benefits_check
      else
        IncomeCalculationRunner.new(@application).run
      end
    end
  end

  private

  def online_application_check
    return nil if @application.online_application.blank?
    @application.online_application.last_benefit_check
  end

  # No remission means the applicant pays the full fee - see CHANGELOG.md
  def benefit_attributes(outcome)
    attributes = { outcome: outcome, application_type: 'benefit' }
    attributes[:amount_to_pay] = @application.detail.fee if outcome == 'none'
    attributes
  end

  def benefits_check
    if online_application_check
      outcome = online_application_check.outcome
      online_application_check.update(applicationable: @application)
      @application.update(benefit_attributes(outcome))
    else
      BenefitCheckRunner.new(@application).run
    end
  end

end
