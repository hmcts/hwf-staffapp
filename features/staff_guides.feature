Feature: Staff guides

  Background: Navigate to staff guides
    Given I am on the Help with Fees staff application home page

    Scenario: See the guides
      Then I can view guides by clicking on the link in the footer

  Scenario: Verify Knowledge Central link on staff app guides page
    Then I can view Staff guides link on footer
    When I click on Staff guides link
    Then I should be taken to the guide page
    And I can view the Knowledge Central link

    Scenario: Knowledge Central
      And I am signed in on the guide page
      Then I can see that all guidance is hosted on Knowledge Central
      And I can not see any guide tiles

    Scenario: Accessibility statement footer
      When I click on the accessibility link in the footer
      Then I am on the accessibility statement page
