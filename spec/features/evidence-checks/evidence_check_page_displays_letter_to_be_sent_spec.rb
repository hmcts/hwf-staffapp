require 'rails_helper'

RSpec.feature 'Evidence check page displays letter to be sent' do

  include Warden::Test::Helpers

  Warden.test_mode!

  let(:office) { create(:office) }
  let(:user) { create(:user, office: office) }

  before do
    login_as user
  end

  let(:application) { create(:application_full_remission, office: office) }
  let(:evidence_check) { create(:evidence_check, application: application) }

  scenario 'without a representative: the applicant evidence request letter has all required details' do
    visit evidence_check_path(evidence_check)

    within '.confirmation-letter' do
      expect(page).to have_text(application.reference)
      expect(page).to have_text(application.applicant.full_name)
      expect(page).to have_text(user.name)
      expect(page).to have_text('28 days')
    end
  end

  context 'when no income types were declared' do
    let(:sections) do
      ['Wages', 'Bank statements', 'Child maintenance', 'Benefits and tax credits', 'Rental income',
       'Income from selling goods', 'Money from friends and family or any other income', "Prisoner's income"]
    end

    before { application.update(income_kind: nil) }

    scenario 'without a representative: the applicant evidence request letter has every section' do
      visit evidence_check_path(evidence_check)

      within '.confirmation-letter' do
        sections.each { |section| expect(page).to have_text(section) }
        expect(page).to have_text('If you are employed')
        expect(page).to have_no_text('the applicant')
        expect(page).to have_no_text('Translation missing')
      end
    end

    scenario 'with a representative: the representative evidence request letter has every section' do
      create(:representative, application: application)
      visit evidence_check_path(evidence_check)

      within '.confirmation-letter' do
        sections.each { |section| expect(page).to have_text(section) }
        expect(page).to have_text('If the applicant is employed')
        expect(page).to have_no_text('If you are employed')
      end
    end
  end
end
