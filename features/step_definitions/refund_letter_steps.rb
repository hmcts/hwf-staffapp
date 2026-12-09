def sign_in_with_full_refund_application
  user = FactoryBot.create(:user)
  @application = FactoryBot.create(:application_full_remission, :refund, office: user.office, user: user)
  sign_in_page.load_page
  sign_in_page.sign_in_with user
end

Given('I successfully sign in with a full refund application') do
  sign_in_with_full_refund_application
end

Given('I successfully sign in with a full refund application with a representative') do
  sign_in_with_full_refund_application
  FactoryBot.create(:representative, application: @application)
end

# the online application builder saves a representative with blank names when there is none
Given('I successfully sign in with a full refund online application without a representative') do
  sign_in_with_full_refund_application
  @application.update(online_application: FactoryBot.create(:online_application))
  FactoryBot.create(:representative, application: @application, first_name: nil, last_name: nil, organisation: nil, position: nil)
end

When('I go to the confirmation page of that application') do
  visit application_confirmation_path(application_id: @application.id)
end

# rack_test has no scrolling; in a browser (PROOF=1) bring the letter into view
def refund_letter
  letter = find('.confirmation-letter')
  scroll_to(letter) unless Capybara.current_driver == :rack_test
  letter
end

Then('I see the full refund letter for the applicant') do
  letter = refund_letter
  expect(letter).to have_text("Dear #{@application.applicant.full_name}")
  expect(letter).to have_text('We have received your refund Help with Fees application.')
end

Then('I see the full refund letter for the representative') do
  letter = refund_letter
  expect(letter).to have_text("regarding #{@application.applicant.full_name}")
  expect(letter).to have_text("We have received the applicant's refund Help with Fees application.")
end
