# Emails are throttled like HmrcReportStatusJob - see CHANGELOG.md (rst-8817).
# Uses the real DwpMonitor state, never the admin DWP message switch.
class DwpReportStatusJob < ApplicationJob
  queue_as :default

  def perform(*_args)
    log_event("Running DWP status check at #{Time.zone.now.to_fs(:db)}")
    run_dwp_check
  end

  private

  def run_dwp_check
    StatusNotificationSchedule.new('dwp', DwpMonitor.new.state).run do |email|
      send_email(email)
    end
  rescue StandardError => e
    # e.g. a missing Notify template ID: report it and let the next check retry
    Sentry.capture_exception(e)
    log_event("DWP status email failed at #{Time.zone.now.to_fs(:db)}: #{e.message}")
  end

  def send_email(email)
    if email == :down
      NotifyMailer.dwp_is_down_notifier.deliver_now
      log_event("Sending DWP status is offline notication at #{Time.zone.now.to_fs(:db)}")
    else
      NotifyMailer.dwp_is_up_notifier.deliver_now
      log_event("Sending DWP status is online notification at #{Time.zone.now.to_fs(:db)}")
    end
  end

  def log_event(message)
    tc = ApplicationInsights::TelemetryClient.new ENV.fetch('AZURE_APP_INSIGHTS_INSTRUMENTATION_KEY', nil)
    tc.track_event(message)
    tc.flush
  end
end
