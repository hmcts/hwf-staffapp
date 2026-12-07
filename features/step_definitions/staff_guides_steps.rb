When("I am signed in on the guide page") do
  sign_in_page.load_page
  sign_in_page.user_account
  navigation_page.navigation_link.staff_guides.click
  expect(guide_page.content).to have_guide_header
  expect(guide_page).to be_displayed
end

Then("I can view the Knowledge Central link") do
  expect(guide_page.content.knowledge_central_link['href']).to eq 'https://justiceuk.sharepoint.com/sites/knowledgecentral/SitePages/Help-With-Fees.aspx'
end

Then("I can see that all guidance is hosted on Knowledge Central") do
  expect(guide_page.content).to have_guide_body
  expect(guide_page.content).to have_knowledge_central_text
  expect(guide_page.content.knowledge_central_link['href']).to eq 'https://justiceuk.sharepoint.com/sites/knowledgecentral/SitePages/Help-With-Fees.aspx'
end

Then("I can not see any guide tiles") do
  expect(guide_page.content).to have_no_guide_tiles
end

Then("I can view Staff guides link on footer") do
  expect(sign_in_page.footer).to have_see_the_guides
end

When("I click on Staff guides link") do
  sign_in_page.footer.see_the_guides.click
end

Then("I should be taken to the guide page") do
  guide_page.load_page
  expect(guide_page).to be_displayed
  expect(guide_page.content).to have_guide_header
end

Then("I can view guides by clicking on the link in the footer") do
  expect(page).to have_xpath('.//a[@href="/guide"][@target="blank"][contains(.,"See the guides")]')
  visit '/guide'
  expect(page).to have_text 'We have guidance on how to process an application, deal with evidence checks, part-payments, appeals and fraud.'
end

When("I click on the accessibility link in the footer") do
  sign_in_page.footer.accessibility_statement_link.click
end

Then("I am on the accessibility statement page") do
  expect(page).to have_text 'Accessibility statement for Help with Fees (staff service)'
end
