Feature: Full refund letter

  @proof
  Scenario: Full refund letter for the applicant
    Given I successfully sign in with a full refund application
    When I go to the confirmation page of that application
    Then I see the full refund letter for the applicant

  @proof
  Scenario: Full refund letter for the representative
    Given I successfully sign in with a full refund application with a representative
    When I go to the confirmation page of that application
    Then I see the full refund letter for the representative

  @proof
  Scenario: Full refund letter for the applicant of an online application
    Given I successfully sign in with a full refund online application without a representative
    When I go to the confirmation page of that application
    Then I see the full refund letter for the applicant
