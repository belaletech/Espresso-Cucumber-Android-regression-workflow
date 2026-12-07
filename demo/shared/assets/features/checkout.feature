Feature: Checkout

  @smoke @FI
  Scenario: Checkout item
    Given the app is open
    When I add 1 item to the cart
    And I check out
    Then I see the checkout message "Order placed: 1 item(s)"

  # Tagged @Ignore, but it is a real, passing scenario.
  # It still runs unless a tag filter such as "not @Ignore" excludes it.
  @smoke @HH @FI @Ignore
  Scenario: Ignored item
    Given the app is open
    When I add 2 items to the cart
    Then the cart shows "Cart: 2"
