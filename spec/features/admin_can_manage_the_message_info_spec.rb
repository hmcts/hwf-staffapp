require 'rails_helper'

RSpec.feature 'Admin can manage message info' do

  include Warden::Test::Helpers

  Warden.test_mode!

  let!(:office) { create(:office) }
  let(:admin) { create(:admin_user, office: office) }
  let(:manager) { create(:manager, office: office) }

  context 'admin' do
    # Sign in through the form: login_as can be used up by another request to the JS server - see CHANGELOG.md
    before do
      visit new_user_session_path
      fill_in 'user_email', with: admin.email
      fill_in 'user_password', with: admin.password
      click_button 'Sign in'
      expect(page).to have_link('Edit banner')
    end

    scenario 'can edit and view the message', :js do
      visit '/'
      click_link 'Edit banner'
      expect(page).to have_text 'Edit Notifications Message'

      # wait for Trix to initialise before typing, otherwise the typed text
      # is wiped or never synced into the hidden form input
      expect(page).to have_css('trix-toolbar')
      editor = page.find(:css, 'trix-editor#notification_message')
      editor.set('This is message from admin, hear, hear.')
      expect(editor).to have_text('This is message from admin, hear, hear.')
      expect(page).to have_field('notification[message]', type: 'hidden', with: /hear, hear/)

      check 'Show on admin homepage'
      click_button 'Save changes'
      expect(page).to have_text 'Your changes have been saved'
      visit '/'
      expect(page).to have_text 'This is message from admin, hear, hear.'
    end

    scenario 'can not add files to the message', :js do
      visit '/'
      click_link 'Edit banner'
      expect(page).to have_css('trix-toolbar')

      file_accepted = page.evaluate_script(<<~JS)
        document.querySelector('trix-editor').dispatchEvent(
          new Event('trix-file-accept', { bubbles: true, cancelable: true })
        )
      JS
      expect(file_accepted).to be false
    end
  end

  context 'manager' do
    before do
      create(:notification, message: 'This is message from admin, hear, hear.', show: true)
      login_as manager
    end

    scenario 'can view the message' do
      visit '/'
      expect(page).to have_no_text 'Edit banner'
      expect(page).to have_text 'This is message from admin, hear, hear.'
    end
  end

  context 'before log in' do
    before do
      create(:notification, message: 'This is message from admin, hear, hear.', show: true)
    end

    scenario 'can view the message' do
      visit '/'
      expect(page).to have_text 'You need to sign in before continuing.'
      expect(page).to have_text 'This is message from admin, hear, hear.'
    end
  end
end
