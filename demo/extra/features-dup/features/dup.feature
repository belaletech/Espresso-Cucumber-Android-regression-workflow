Feature: Duplicate names

  # F2: two passing scenarios with the SAME name in one feature.
  @dup
  Scenario: Same name
    Given the app is open
    When I add 1 item to the cart
    And I check out
    Then I see the checkout message "Order placed: 1 item(s)"

  @dup
  Scenario: Same name
    Given the app is open
    When I log in with username "demo" and password "secret123"
    Then I see the login message "Welcome, demo"
