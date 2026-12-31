require 'rails_helper'

RSpec.feature 'Manager transfers user' do

  include Warden::Test::Helpers

  Warden.test_mode!

  context 'Manager' do
    let(:manager) { create(:manager, office: office) }

    let(:office) { create(:office) }
    let(:manager) { create(:manager, office: office) }
    let(:user) { create(:user, office: office) }

    let(:another_office) { create(:office) }
    let(:another_manager) { create(:manager, office: another_office) }

    before { another_manager }

    scenario 'transfers user from his office to another' do
      login_as(manager)
      visit edit_user_path(user.id)

      select(another_office.name, from: 'user_office_id')
      click_button 'Save changes'

      alert = page.find('.govuk-error-summary__body')
      expect(alert).to have_text("#{user.name} moved to #{another_office.name}")
      expect(alert).to have_link(another_manager.name, href: "mailto:#{another_manager.email}")
    end

    context 'when the names contain HTML' do
      let(:user) { create(:user, office: office, name: '<img src=user>') }
      let(:another_manager) { create(:manager, office: another_office, name: '<img src=manager>') }

      scenario 'shows the names as plain text' do
        login_as(manager)
        visit edit_user_path(user.id)

        select(another_office.name, from: 'user_office_id')
        click_button 'Save changes'

        alert = page.find('.govuk-error-summary__body')
        expect(alert).to have_no_css('img')
        expect(alert).to have_text("<img src=user> moved to #{another_office.name}")
        expect(alert).to have_link('<img src=manager>', href: "mailto:#{another_manager.email}")
      end
    end
  end
end
