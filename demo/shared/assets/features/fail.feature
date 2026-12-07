Feature: Intentional failure

  # This scenario fails ON PURPOSE, so we can check that failures are reported.
  @fail
  Scenario: Intentional failure
    Given the app is open
    When I log in with username "demo" and password "secret123"
    Then I see the login message "This text never appears"
