Feature: Calculator

  @outline
  Scenario Outline: Add numbers
    Given the app is open
    When I add the numbers <a> and <b>
    Then the sum is "<sum>"

    Examples:
      | a  | b  | sum |
      | 1  | 2  | 3   |
      | 5  | 7  | 12  |
      | 10 | -4 | 6   |
