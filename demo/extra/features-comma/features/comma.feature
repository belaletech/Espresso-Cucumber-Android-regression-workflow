Feature: Comma names

  # F3: one passing scenario with a comma in its name.
  @comma
  Scenario: Login valid, with comma
    Given the app is open
    When I log in with username "demo" and password "secret123"
    Then I see the login message "Welcome, demo"
