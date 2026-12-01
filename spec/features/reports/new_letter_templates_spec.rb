require 'rails_helper'

RSpec.feature 'New scheme letter templates page' do

  include Warden::Test::Helpers

  Warden.test_mode!

  let(:user) { create(:user) }
  let(:dwp_down_letters) do
    {
      'application-rejected-because-benefits-not-received-on-issue' =>
        'Application rejected because benefits not received-on issue (while DWP checker down)',
      'application-rejected-because-benefits-not-received-refund' =>
        'Application rejected because benefits not received-refund (while DWP checker down)',
      'application-rejected-because-benefits-not-received-refund-representation' =>
        'Application rejected because benefits not received-refund-representation (while DWP checker down)',
      'application-rejected-because-benefits-not-received-on-issue-representation' =>
        'Application rejected because benefits not received-on issue-representation (while DWP checker down)'
    }
  end

  before do
    allow(Settings).to receive(:dwp_api_enabled).and_return(true)
    login_as(user)
    visit new_letter_templates_path
  end

  scenario 'retitles the benefits not received letters and keeps their links' do
    dwp_down_letters.each do |anchor, title|
      expect(page).to have_link(title, href: "##{anchor}")
      expect(page).to have_css("h2##{anchor}", text: title)
    end
  end

  scenario 'tells the applicant the DWP check is temporarily unavailable' do
    applicant_letters = ['application-rejected-because-benefits-not-received-on-issue',
                         'application-rejected-because-benefits-not-received-refund']

    applicant_letters.each do |anchor|
      letter = letter_after(anchor)
      expect(letter).to have_text('we are temporarily unable to check the below benefits automatically with the Department for Work and Pensions (DWP):')
      expect(letter).to have_text('If you receive one of the benefits listed above, please double check on your DWP paperwork or bank statement')
      expect(letter).to have_text('please provide bank statements for all your accounts covering the last month')
      expect(letter).to have_text("If you're employed, please also provide wage slips for the last calendar month")
      expect(letter).to have_no_text('we cannot find a Department for Work and Pensions (DWP) record')
    end
  end

  scenario 'tells the representative the DWP check is temporarily unavailable' do
    representative_letters = ['application-rejected-because-benefits-not-received-refund-representation',
                              'application-rejected-because-benefits-not-received-on-issue-representation']

    representative_letters.each do |anchor|
      letter = letter_after(anchor)
      expect(letter).to have_text('with the Department for Work and Pensions (DWP) for the applicant:')
      expect(letter).to have_text("If the applicant receives one of the benefits listed above, please double check on the applicant's DWP paperwork or bank statement")
      expect(letter).to have_text('please provide bank statements for all their accounts covering the last month')
      expect(letter).to have_text("If they're employed, please also provide wage slips for the last calendar month")
      expect(letter).to have_no_text('we cannot find a Department for Work and Pensions (DWP) record')
    end
  end

  def letter_after(anchor)
    find(:xpath, "//h2[@id='#{anchor}']/following-sibling::div[contains(@class, 'confirmation-letter')][1]")
  end
end
