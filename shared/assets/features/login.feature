Feature: Login

  @smoke @HH @FI
  Scenario: Login valid
    Given the app is open
    When I log in with username "demo" and password "secret123"
    Then I see the login message "Welcome, demo"

  @smoke @HH @SE
  Scenario: Login invalid
    Given the app is open
    When I log in with username "demo" and password "wrong-password"
    Then I see the login message "Invalid credentials"
