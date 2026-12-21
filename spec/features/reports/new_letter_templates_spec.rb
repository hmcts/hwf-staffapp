require 'rails_helper'

RSpec.feature 'New scheme letter templates page' do

  include Warden::Test::Helpers

  Warden.test_mode!

  let(:user) { create(:user) }
  let(:benefits_not_received_letters) do
    {
      'application-rejected-because-benefits-not-received-on-issue' =>
        'Application rejected because benefits not received-on issue',
      'application-rejected-because-benefits-not-received-refund' =>
        'Application rejected because benefits not received-refund',
      'application-rejected-because-benefits-not-received-refund-representation' =>
        'Application rejected because benefits not received-refund-representation',
      'application-rejected-because-benefits-not-received-on-issue-representation' =>
        'Application rejected because benefits not received-on issue-representation'
    }
  end

  before do
    allow(Settings).to receive(:dwp_api_enabled).and_return(true)
    login_as(user)
    visit new_letter_templates_path
  end

  scenario 'shows the benefits not received letters without the DWP checker down title' do
    benefits_not_received_letters.each do |anchor, title|
      expect(page).to have_link(title, href: "##{anchor}")
      expect(page).to have_css("h2##{anchor}", text: title)
    end
    expect(page).to have_no_text('(while DWP checker down)')
  end

  scenario 'tells the applicant there is no DWP record of their benefits' do
    applicant_letters = ['application-rejected-because-benefits-not-received-on-issue',
                         'application-rejected-because-benefits-not-received-refund']

    applicant_letters.each do |anchor|
      letter = letter_after(anchor)
      expect(letter).to have_text('we cannot find a Department for Work and Pensions (DWP) record of you receiving')
      expect(letter).to have_no_text('we are temporarily unable to check')
      expect(letter).to have_no_text('wage slips for the last calendar month')
    end
  end

  scenario 'tells the representative there is no DWP record of the applicant benefits' do
    representative_letters = ['application-rejected-because-benefits-not-received-refund-representation',
                              'application-rejected-because-benefits-not-received-on-issue-representation']

    representative_letters.each do |anchor|
      letter = letter_after(anchor)
      expect(letter).to have_text('we cannot find a Department for Work and Pensions (DWP) record of the applicant receiving')
      expect(letter).to have_no_text('we are temporarily unable to check')
      expect(letter).to have_no_text('wage slips for the last calendar month')
    end
  end

  scenario 'shows the representative full refund letter' do
    letter = letter_after('application-is-eligible-for-full-refund-representation')
    expect(letter).to have_text("We have received the applicant's refund Help with Fees application.")
    expect(letter).to have_no_text('We have received your refund')
  end

  scenario 'shows the applicant not proceeding letter' do
    expect(page).to have_link('applicant not proceeding', href: '#evidence-check-applicant-not-proceeding')
    letter = letter_after('evidence-check-applicant-not-proceeding')
    expect(letter).to have_text('you no longer wish to proceed with your application')
  end

  scenario 'shows the representative not proceeding letter' do
    expect(page).to have_link('applicant not proceeding-representation',
                              href: '#evidence-check-applicant-not-proceeding-representation')
    letter = letter_after('evidence-check-applicant-not-proceeding-representation')
    expect(letter).to have_text('the applicant no longer wishes to proceed with their application')
  end

  def letter_after(anchor)
    find(:xpath, "//h2[@id='#{anchor}']/following-sibling::div[contains(@class, 'confirmation-letter')][1]")
  end
end
