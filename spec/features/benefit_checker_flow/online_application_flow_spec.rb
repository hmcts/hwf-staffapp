require 'rails_helper'

# Feature coverage for docs/benefit_checker_flow.md - online (digital) flow.
# Fast: rack_test only (no JS). The mocked DWP client (FAKE_BENEFIT_CHECK, or the gem mock via use_dwp_gem_mock)
# picks the benefit check result from the application's NI number.

# rubocop:disable RSpec/NoExpectationExample
RSpec.feature 'Benefit checker flow - online application' do
  include Warden::Test::Helpers

  Warden.test_mode!

  let!(:jurisdictions) { create_list(:jurisdiction, 1) }
  let!(:office) { create(:office, jurisdictions: jurisdictions) }
  let!(:user) { create(:user, jurisdiction_id: jurisdictions.first.id, office: office) }

  before do
    login_as user
  end

  # Scenario comments follow the docs/benefit_checker_flow.md columns:
  # | DWP Monitor | DWP State | Run BC Check | BC Outcome | Paper Display | Paper Answer | Outcome |
  # Monitor "any" = not stubbed (resolves to online here); DWP State "Auto" = no DwpWarning record.

  # | any | Auto | yes | Yes | no | - | full |
  scenario 'DWP says Yes: no evidence page, straight to the summary' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_yes.first)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | No | yes | yes | full |
  scenario 'DWP says No, paper evidence provided' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_no.first)
    answer_online_evidence(provided: true)
    then_summary_page_is_displayed
  end

  scenario 'DWP says No, paper evidence provided for a refund: the full fee is refunded' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_no.first,
                               refund: true, date_fee_paid: 1.month.ago.to_date)
    answer_online_evidence(provided: true)
    click_button 'Complete processing'
    expect(page).to have_text('The amount to be refunded should be £300')
    expect(page).to have_text('Refer papers to the refund manager')
    expect(page).to have_no_text('not eligible for a refund')

    visit processed_application_path(Application.last)
    expect(page).to have_text('The amount to be refunded should be £300')
  end

  # | any | Auto | yes | No | yes | no | none |
  scenario 'DWP says No, no paper evidence' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_no.first)
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_online_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | InvalidRequest | yes | no | none | (rst-8513: not an outage, never blocks)
  scenario 'DWP rejects the applicant data (InvalidRequest), no paper evidence' do
    process_online_application(ni_number: Settings.dwp_mock.surname_dwp_error.first)
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_online_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP data error (2001/1007) | yes | no | none | (fails, never pending)
  scenario 'DWP data error (1007, gem mock citizen Morton), no paper evidence' do
    use_dwp_gem_mock
    process_online_application(ni_number: 'JC127807C', first_name: 'Leah', last_name: 'Morton',
                               date_of_birth: Date.new(1977, 7, 21), postcode: 'CV1 5RW')
    expect(BenefitCheck.last).to be_dwp_data_error
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_online_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP data error (2001/1007) | yes | no | none | (fails, never pending)
  scenario 'DWP data error (2001, gem mock citizen Price), no paper evidence' do
    use_dwp_gem_mock
    process_online_application(ni_number: 'JC127808D', first_name: 'Dominic', last_name: 'Price',
                               date_of_birth: Date.new(1993, 11, 2), postcode: 'HR1 2PJ')
    expect(BenefitCheck.last).to be_dwp_data_error
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_online_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP error 2000 after retries | yes | no | redirect to homepage, pending list |
  scenario 'DWP error 2000 (gem mock citizen Quinn), no paper evidence' do
    use_dwp_gem_mock
    process_online_application(ni_number: 'JC127805A', first_name: 'Martha', last_name: 'Quinn',
                               date_of_birth: Date.new(1984, 3, 12), postcode: 'BS1 4ST')
    then_evidence_page_explains_dwp_failure(outage: true)
    answer_online_evidence(provided: false)
    then_user_is_sent_home_with_cannot_process_alert
  end

  # | any | Auto | yes | outage error | yes | yes | full |
  scenario 'DWP outage error, paper evidence provided' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_dwp_error.first)
    answer_online_evidence(provided: true)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | outage error | yes | no | redirect to homepage |
  scenario 'DWP outage error, no paper evidence' do
    process_online_application(ni_number: Settings.dwp_mock.ni_number_dwp_error.first)
    then_evidence_page_explains_dwp_failure(outage: true)
    answer_online_evidence(provided: false)
    then_user_is_sent_home_with_cannot_process_alert
  end

  # | any | offline | no | - (no check run) | yes | no | none |
  scenario 'admin sets DWP offline: no check is run and "no evidence" still processes' do
    create(:dwp_warning, check_state: DwpWarning::STATES[:offline])
    process_online_application(ni_number: Settings.dwp_mock.ni_number_yes.first)
    expect(page).to have_text('DWP evidence check is disabled')
    expect(BenefitCheck.count).to eq(0)
    answer_online_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | offline | Auto | yes | Yes | no | - | full | (monitor never stops the check - same as paper)
  scenario 'monitor computes offline on Auto: the check still runs' do
    allow(DwpMonitor).to receive(:new).and_return(instance_double(DwpMonitor, state: 'offline'))
    process_online_application(ni_number: Settings.dwp_mock.ni_number_yes.first)
    expect(BenefitCheck.count).to eq(1)
    then_summary_page_is_displayed
  end

  # Benefits rows on the post-UCD check details page: the staff answer
  # ("Correct evidence provided") and the DWP result ("DWP check passed") are
  # never shown together.
  describe 'check details benefits rows (post-UCD)' do
    let(:calculation_scheme) { FeatureSwitching::CALCULATION_SCHEMAS[1] }

    scenario 'DWP says Yes' do
      process_online_application(ni_number: Settings.dwp_mock.ni_number_yes.first)
      then_summary_page_is_displayed
      then_summary_shows_dwp_check_passed('Yes')
    end

    scenario 'DWP says No, paper evidence provided' do
      process_online_application(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_online_evidence(provided: true)
      then_summary_page_is_displayed
      then_summary_shows_both_rows(dwp: 'No', evidence: 'Yes')
    end

    scenario 'DWP says No, no paper evidence' do
      process_online_application(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_online_evidence(provided: false)
      then_summary_page_is_displayed
      then_summary_shows_both_rows(dwp: 'No', evidence: 'No')
    end
  end

  private

  def calculation_scheme
    nil
  end

  # Fills the application details form and submits; the benefit check runs on
  # submit and decides whether the Evidence of benefits page is shown.
  def process_online_application(ni_number:, **attributes)
    online_application = create(:online_application, :with_reference, :benefits, :completed,
                                ni_number: ni_number, jurisdiction: jurisdictions.first,
                                calculation_scheme: calculation_scheme, **attributes)
    visit "/online_applications/#{online_application.id}/edit"
    fill_application_details
    click_button 'Next'
  end

  def fill_application_details
    date_received = Time.zone.today
    fill_in 'online_application_fee', with: 300
    choose "online_application_jurisdiction_id_#{jurisdictions.first.id}"
    fill_in 'online_application_day_date_received', with: date_received.day
    fill_in 'online_application_month_date_received', with: date_received.month
    fill_in 'online_application_year_date_received', with: date_received.year
    fill_in 'online_application_form_name', with: 'E45'
  end

  # A failure that isn't a DWP outage says the application failed - see CHANGELOG.md.
  # After an outage the monitor turns offline, so the page shows the disabled banner instead.
  def then_evidence_page_explains_dwp_failure(outage:)
    expect(page).to have_text('BEFORE PROCEEDING FURTHER')
    if outage
      expect(page).to have_no_text('WARNING: The application has failed the DWP evidence check.')
      then_evidence_page_keeps_the_standard_wording
    else
      then_evidence_page_says_the_application_failed
    end
  end

  def then_evidence_page_says_the_application_failed
    expect(page).to have_no_text('DWP evidence check has failed')
    expect(page).to have_text('WARNING: The application has failed the DWP evidence check.')
    expect(page).to have_no_text('This could be due to a system error')
    expect(page).to have_text("BEFORE PROCEEDING FURTHER, you must check whether you already have supporting evidence")
    then_each_answer_explains_its_outcome
  end

  def then_evidence_page_keeps_the_standard_wording
    expect(page).to have_text("BEFORE PROCEEDING FURTHER: you must check whether you have already received supporting evidence")
    expect(page).to have_css("label", text: "Yes, by selecting this option, the applicant will be issued with a full remission")
    expect(page).to have_no_css(".govuk-radios__hint")
  end

  def answer_online_evidence(provided:)
    expect(page).to have_xpath('//h1', text: 'Evidence of benefits')
    choose provided ? 'online_application_benefits_override_true' : 'online_application_benefits_override_false'
    click_button 'Next'
  end

  def then_summary_page_is_displayed
    expect(page).to have_xpath('//h1', text: 'Check details')
  end

  def then_summary_shows_dwp_check_passed(value)
    expect(summary_row('DWP check passed')).to have_text(value)
    expect(page).to have_no_text('Correct evidence provided')
  end

  def then_summary_shows_both_rows(dwp:, evidence:)
    expect(summary_row('DWP check passed')).to have_text(dwp)
    expect(summary_row('Correct evidence provided')).to have_text(evidence)
  end

  def summary_row(label)
    find(:xpath, "//dt[normalize-space()='#{label}']/following-sibling::dd[1]")
  end

  def then_user_is_sent_home_with_cannot_process_alert
    expect(page).to have_xpath('//h1', text: 'Find an application')
    expect(page).to have_text('Processing benefit applications without paper evidence is not working at the moment')
  end

  def then_each_answer_explains_its_outcome
    expect(page).to have_css(".govuk-radios__hint", text: "By selecting this option, the applicant will fail and no remission will be granted")
    expect(page).to have_css(".govuk-radios__hint", text: "By selecting this option, the applicant will be issued with a full remission")
  end
end
# rubocop:enable RSpec/NoExpectationExample
