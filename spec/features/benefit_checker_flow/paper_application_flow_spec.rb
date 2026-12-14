require 'rails_helper'

# Feature coverage for docs/benefit_checker_flow.md - paper flow.
# Fast: rack_test only (no JS). The mocked DWP client (FAKE_BENEFIT_CHECK, or the gem mock via use_dwp_gem_mock)
# picks the benefit check result from the applicant's NI number.

# rubocop:disable RSpec/NoExpectationExample
RSpec.feature 'Benefit checker flow - paper application' do
  include Warden::Test::Helpers

  Warden.test_mode!

  let!(:jurisdictions) { create_list(:jurisdiction, 1) }
  let!(:office) { create(:office, jurisdictions: jurisdictions) }
  let!(:user) { create(:user, jurisdiction_id: jurisdictions.first.id, office: office) }

  # hwf-dwp-api gem mock citizens error_code_2001_price, error_code_1007_morton and error_code_2000_quinn
  let(:price) do
    { first_name: 'Dominic', last_name: 'Price', postcode: 'HR1 2PJ', ni_number: 'JC127808D',
      day_date_of_birth: 2, month_date_of_birth: 11, year_date_of_birth: 1993 }
  end
  let(:morton) do
    { first_name: 'Leah', last_name: 'Morton', postcode: 'CV1 5RW', ni_number: 'JC127807C',
      day_date_of_birth: 21, month_date_of_birth: 7, year_date_of_birth: 1977 }
  end
  let(:quinn) do
    { first_name: 'Martha', last_name: 'Quinn', postcode: 'BS1 4ST', ni_number: 'JC127805A',
      day_date_of_birth: 12, month_date_of_birth: 3, year_date_of_birth: 1984 }
  end

  before do
    login_as user
    start_new_application
  end

  # Scenario comments follow the docs/benefit_checker_flow.md columns:
  # | DWP Monitor | DWP State | Run BC Check | BC Outcome | Paper Display | Paper Answer | Outcome |
  # Monitor "any" = not stubbed (resolves to online here); DWP State "Auto" = no DwpWarning record.

  # | any | Auto | yes | Yes | no | - | full |
  scenario 'DWP says Yes: no evidence page, straight to declaration' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_yes.first)
    answer_on_benefits_yes
    then_declaration_page_is_displayed
  end

  # | any | Auto | yes | No | yes | yes | full |
  scenario 'DWP says No, paper evidence provided' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
    answer_on_benefits_yes
    answer_paper_evidence(provided: true)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | No | yes | no | none |
  scenario 'DWP says No, no paper evidence' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
    answer_on_benefits_yes
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_paper_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | InvalidRequest | yes | yes | full |
  scenario 'DWP rejects the applicant data (InvalidRequest), paper evidence provided' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.surname_dwp_error.first)
    answer_on_benefits_yes
    answer_paper_evidence(provided: true)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | InvalidRequest | yes | no | none | (rst-8513: not an outage, never blocks)
  scenario 'DWP rejects the applicant data (InvalidRequest), no paper evidence' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.surname_dwp_error.first)
    answer_on_benefits_yes
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_paper_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP data error (2001/1007) | yes | no | none | (fails, never pending)
  scenario 'DWP data error (2001, gem mock citizen Price), no paper evidence' do
    use_dwp_gem_mock
    drive_gem_mock_citizen_to_benefits_question(price)
    answer_on_benefits_yes
    expect(BenefitCheck.last).to be_dwp_data_error
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_paper_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP data error (2001/1007) | yes | no | none | (fails, never pending)
  scenario 'DWP data error (1007, gem mock citizen Morton), no paper evidence' do
    use_dwp_gem_mock
    drive_gem_mock_citizen_to_benefits_question(morton)
    answer_on_benefits_yes
    expect(BenefitCheck.last).to be_dwp_data_error
    then_evidence_page_explains_dwp_failure(outage: false)
    answer_paper_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | DWP error 2000 after retries | yes | no | redirect to homepage, pending list |
  scenario 'DWP error 2000 (gem mock citizen Quinn), no paper evidence' do
    use_dwp_gem_mock
    drive_gem_mock_citizen_to_benefits_question(quinn)
    answer_on_benefits_yes
    then_evidence_page_explains_dwp_failure(outage: true)
    answer_paper_evidence(provided: false)
    then_user_is_sent_home_with_cannot_process_alert
    visit dwp_failed_applications_path
    expect(page).to have_text('Martha Quinn')
  end

  # | any | Auto | yes | outage error | yes | yes | full |
  scenario 'DWP outage error, paper evidence provided' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_dwp_error.first)
    answer_on_benefits_yes
    answer_paper_evidence(provided: true)
    then_summary_page_is_displayed
  end

  # | any | Auto | yes | outage error | yes | no | redirect to homepage |
  scenario 'DWP outage error, no paper evidence' do
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_dwp_error.first)
    answer_on_benefits_yes
    then_evidence_page_explains_dwp_failure(outage: true)
    answer_paper_evidence(provided: false)
    then_user_is_sent_home_with_cannot_process_alert
  end

  # | any | offline | no | - (no check run) | yes | no | none |
  scenario 'admin sets DWP offline: no check is run and "no evidence" still processes' do
    create(:dwp_warning, check_state: DwpWarning::STATES[:offline])
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_yes.first)
    answer_on_benefits_yes
    expect(BenefitCheck.count).to eq(0)
    answer_paper_evidence(provided: false)
    then_summary_page_is_displayed
  end

  # | offline | Auto | yes | Yes | no | - | full | (banner only - monitor never stops the check)
  scenario 'monitor computes offline on Auto: banner shows but the check still runs' do
    allow(DwpMonitor).to receive(:new).and_return(instance_double(DwpMonitor, state: 'offline'))
    drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_yes.first)
    expect(page).to have_text('You will only be able to process this application if you have supporting evidence')
    answer_on_benefits_yes
    expect(BenefitCheck.count).to eq(1)
    then_declaration_page_is_displayed
  end

  # No NI number: the check cannot run, so the evidence page must still be
  # offered instead of failing the application outright.
  describe 'applicant without an NI number' do
    scenario 'paper evidence provided' do
      drive_to_benefits_question(ni_number: '')
      answer_on_benefits_yes
      then_evidence_page_explains_missing_details
      answer_paper_evidence(provided: true)
      expect(Application.last.outcome).to eq('full')
      then_summary_shows_both_rows(dwp: 'No', evidence: 'Yes')
      complete_from_summary
      then_benefits_result_is('✓ Passed (paper evidence checked)', processed: '✓ Passed (paper evidence checked)')
    end

    scenario 'no paper evidence' do
      drive_to_benefits_question(ni_number: '')
      answer_on_benefits_yes
      then_evidence_page_explains_missing_details
      answer_paper_evidence(provided: false)
      expect(Application.last.outcome).to eq('none')
      then_summary_shows_both_rows(dwp: 'No', evidence: 'No')
      complete_from_summary
      then_benefits_result_is('✗ Failed', processed: 'Failed')
    end
  end

  # The Benefits row in the Result section on the confirmation page and on the
  # processed application page for each outcome (rst-8578).
  describe 'Benefits result row' do
    scenario 'DWP says Yes' do
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_yes.first)
      answer_on_benefits_yes
      then_declaration_page_is_displayed
      choose 'application_statement_signed_by_applicant'
      click_button 'Next'
      then_summary_shows_dwp_check_passed('Yes')
      complete_from_summary
      then_benefits_result_is('✓ Passed', processed: 'Passed')
    end

    scenario 'DWP says No, paper evidence provided' do
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_on_benefits_yes
      answer_paper_evidence(provided: true)
      then_summary_shows_both_rows(dwp: 'No', evidence: 'Yes')
      complete_from_summary
      then_benefits_result_is('✓ Passed (paper evidence checked)', processed: '✓ Passed (paper evidence checked)')
    end

    scenario 'DWP says No, no paper evidence' do
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_on_benefits_yes
      answer_paper_evidence(provided: false)
      then_summary_shows_both_rows(dwp: 'No', evidence: 'No')
      complete_from_summary
      then_benefits_result_is('✗ Failed', processed: 'Failed')
    end

    scenario 'DWP says No, no paper evidence: the benefits not received letter is shown' do
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_on_benefits_yes
      answer_paper_evidence(provided: false)
      complete_from_summary
      expect(page).to have_text('we cannot find a Department for Work and Pensions (DWP) record of you receiving any of the benefits')
      expect(page).to have_no_text('we are temporarily unable to check')
    end

    scenario 'DWP says No, no paper evidence, then the NI number is corrected and DWP says Yes' do
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_no.first)
      answer_on_benefits_yes
      answer_paper_evidence(provided: false)
      then_summary_page_is_displayed
      expect(BenefitOverride.where(application: Application.last, correct: false)).to exist

      correct_ni_number_and_recheck(Settings.dwp_mock.ni_number_yes.first)
      then_declaration_page_is_displayed
      choose 'application_statement_signed_by_applicant'
      click_button 'Next'
      then_summary_shows_dwp_check_passed('Yes')
      complete_from_summary
      expect(Application.last.outcome).to eq('full')
      then_benefits_result_is('✓ Passed', processed: 'Passed')
    end

    scenario 'admin sets DWP offline, paper evidence provided' do
      create(:dwp_warning, check_state: DwpWarning::STATES[:offline])
      drive_to_benefits_question(ni_number: Settings.dwp_mock.ni_number_yes.first)
      answer_on_benefits_yes
      answer_paper_evidence(provided: true)
      complete_from_summary
      then_benefits_result_is('✓ Passed (paper evidence checked)', processed: '✓ Passed (paper evidence checked)')
    end
  end

  private

  # DWP passed: the DWP row alone, any earlier staff answer is hidden.
  def then_summary_shows_dwp_check_passed(value)
    then_summary_page_is_displayed
    expect(result_row('DWP check passed')).to have_text(value)
    expect(page).to have_no_text('Correct evidence provided')
  end

  # Staff answered the evidence question: both rows, DWP row shows the check
  # result. Only the staff answer can be changed, so only its row has a link.
  def then_summary_shows_both_rows(dwp:, evidence:)
    then_summary_page_is_displayed
    expect(result_row('DWP check passed')).to have_text(dwp)
    expect(result_row('Correct evidence provided')).to have_text(evidence)
    expect(summary_row('DWP check passed')).to have_no_link('Change')
    expect(summary_row('Correct evidence provided')).to have_link('Change')
  end

  def then_evidence_page_explains_missing_details
    expect(page).to have_xpath('//h1', text: 'Evidence of benefits')
    expect(BenefitCheck.count).to eq(0)
    expect(page).to have_text('There’s a problem with the applicant’s surname, date of birth or National Insurance number')
  end

  def correct_ni_number_and_recheck(ni_number)
    visit application_personal_informations_path(Application.last)
    fill_in 'application_ni_number', with: ni_number
    click_button 'Next'
    visit application_benefits_path(Application.last)
    answer_on_benefits_yes
  end

  def complete_from_declaration
    then_declaration_page_is_displayed
    choose 'application_statement_signed_by_applicant'
    click_button 'Next'
    complete_from_summary
  end

  def complete_from_summary
    then_summary_page_is_displayed
    click_button 'Complete processing'
    expect(page).to have_text('Application complete')
  end

  def then_benefits_result_is(confirmation, processed:)
    expect(result_row('Benefits')).to have_text(confirmation)
    visit processed_application_path(Application.last)
    expect(result_row('Benefits')).to have_text(processed)
  end

  def result_row(label)
    find(:xpath, "//dt[normalize-space()='#{label}']/following-sibling::dd[1]")
  end

  def summary_row(label)
    find(:xpath, "//dt[normalize-space()='#{label}']/ancestor::div[contains(@class, 'govuk-summary-list__row')][1]")
  end

  # Ends on the "Benefits the applicant is receiving" question page
  def drive_to_benefits_question(ni_number:)
    fill_personal_details(ni_number)
    fill_application_details
    choose 'application_min_threshold_exceeded_false'
    click_button 'Next'
  end

  def fill_personal_details(ni_number)
    dob = Time.zone.today - 25.years
    fill_in 'application_first_name', with: 'Peter'
    fill_in 'application_last_name', with: 'Smith'
    fill_in 'application_day_date_of_birth', with: dob.day
    fill_in 'application_month_date_of_birth', with: dob.month
    fill_in 'application_year_date_of_birth', with: dob.year
    fill_in 'application_ni_number', with: ni_number
    choose 'application_married_false'
    click_button 'Next'
  end

  # Gem mock citizen error_code_2001_price
  def drive_gem_mock_citizen_to_benefits_question(citizen)
    visit current_path # the postcode field only shows with the DWP API on
    fill_gem_mock_citizen_details(citizen)
    fill_application_details
    choose 'application_min_threshold_exceeded_false'
    click_button 'Next'
  end

  # citizen keys are the personal details field names without the application_ prefix
  def fill_gem_mock_citizen_details(citizen)
    citizen.each { |field, value| fill_in "application_#{field}", with: value }
    choose 'application_married_false'
    click_button 'Next'
  end

  def fill_application_details
    date_received = Time.zone.yesterday
    fill_in 'application_fee', with: 410
    find(:xpath, '(//input[starts-with(@id,"application_jurisdiction_id_")])[1]').click
    fill_in 'application_day_date_received', with: date_received.day
    fill_in 'application_month_date_received', with: date_received.month
    fill_in 'application_year_date_received', with: date_received.year
    fill_in 'Form number', with: 'ABC123'
    click_button 'Next'
  end

  def answer_on_benefits_yes
    choose 'application_benefits_true'
    click_button 'Next'
  end

  # A failure that isn't a DWP outage says the application failed, not "system error" - see CHANGELOG.md
  def then_evidence_page_explains_dwp_failure(outage:)
    expect(page).to have_text('BEFORE PROCEEDING FURTHER')
    outage ? then_evidence_page_blames_a_system_error : then_evidence_page_says_the_application_failed
  end

  def then_evidence_page_blames_a_system_error
    expect(page).to have_text('DWP evidence check has failed')
    expect(page).to have_text('This could be due to a system error')
    expect(page).to have_no_text('WARNING: The application has failed the DWP evidence check.')
    then_evidence_page_keeps_the_standard_wording
  end

  def then_evidence_page_says_the_application_failed
    expect(page).to have_text('WARNING: The application has failed the DWP evidence check.')
    expect(page).to have_no_text('DWP evidence check has failed')
    expect(page).to have_no_text('This could be due to a system error')
    expect(page).to have_text("BEFORE PROCEEDING FURTHER, you must check whether you already have supporting evidence")
    then_each_answer_explains_its_outcome
  end

  def then_evidence_page_keeps_the_standard_wording
    expect(page).to have_text("BEFORE PROCEEDING FURTHER: you must check whether you have already received supporting evidence")
    expect(page).to have_css("label", text: "Yes, by selecting this option, the applicant will be issued with a full remission")
    expect(page).to have_no_css(".govuk-radios__hint")
  end

  def answer_paper_evidence(provided:)
    expect(page).to have_xpath('//h1', text: 'Evidence of benefits')
    choose provided ? 'benefit_override_evidence_true' : 'benefit_override_evidence_false'
    click_button 'Next'
  end

  def then_declaration_page_is_displayed
    expect(page).to have_text('Declaration and statement of truth')
  end

  def then_summary_page_is_displayed
    expect(page).to have_xpath('//h1', text: 'Check details')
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
