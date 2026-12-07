package com.example.regdemo.steps;

import static androidx.test.espresso.Espresso.closeSoftKeyboard;
import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.clearText;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.action.ViewActions.scrollTo;
import static androidx.test.espresso.action.ViewActions.typeText;
import static androidx.test.espresso.assertion.ViewAssertions.matches;
import static androidx.test.espresso.matcher.ViewMatchers.withId;
import static androidx.test.espresso.matcher.ViewMatchers.withText;

import androidx.test.core.app.ActivityScenario;

import com.example.regdemo.MainActivity;
import com.example.regdemo.R;

import io.cucumber.java.After;
import io.cucumber.java.Before;
import io.cucumber.java.en.And;
import io.cucumber.java.en.Given;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;

/**
 * Step definitions shared by the cucumber-android 4.x and 7.x suites.
 * The io.cucumber.java.* annotations exist in cucumber-jvm 4.8.1 (used by 4.10.0) and 7.x.
 */
public class AppSteps {

    private ActivityScenario<MainActivity> scenario;

    @Before
    public void launchApp() {
        scenario = ActivityScenario.launch(MainActivity.class);
    }

    @After
    public void closeApp() {
        if (scenario != null) scenario.close();
    }

    @Given("the app is open")
    public void theAppIsOpen() {
        onView(withId(R.id.login_button)).check(matches(withText("Log in")));
    }

    @When("I log in with username {string} and password {string}")
    public void iLogIn(String user, String password) {
        type(R.id.username, user);
        type(R.id.password, password);
        onView(withId(R.id.login_button)).perform(scrollTo(), click());
    }

    @Then("I see the login message {string}")
    public void iSeeLoginMessage(String expected) {
        onView(withId(R.id.login_status)).perform(scrollTo()).check(matches(withText(expected)));
    }

    // Regex (not a cucumber expression) so it matches "1 item" and "2 items" in both versions.
    @When("^I add (\\d+) items? to the cart$")
    public void iAddItems(int count) {
        for (int i = 0; i < count; i++) {
            onView(withId(R.id.add_item)).perform(scrollTo(), click());
        }
    }

    @And("I check out")
    public void iCheckOut() {
        onView(withId(R.id.checkout)).perform(scrollTo(), click());
    }

    @Then("I see the checkout message {string}")
    public void iSeeCheckoutMessage(String expected) {
        onView(withId(R.id.checkout_status)).perform(scrollTo()).check(matches(withText(expected)));
    }

    @Then("the cart shows {string}")
    public void theCartShows(String expected) {
        onView(withId(R.id.cart_count)).perform(scrollTo()).check(matches(withText(expected)));
    }

    @When("I add the numbers {int} and {int}")
    public void iAddNumbers(int a, int b) {
        type(R.id.num_a, String.valueOf(a));
        type(R.id.num_b, String.valueOf(b));
        onView(withId(R.id.add_button)).perform(scrollTo(), click());
    }

    @Then("the sum is {string}")
    public void theSumIs(String expected) {
        onView(withId(R.id.sum_result)).perform(scrollTo()).check(matches(withText(expected)));
    }

    private static void type(int viewId, String text) {
        onView(withId(viewId)).perform(scrollTo(), clearText(), typeText(text));
        closeSoftKeyboard();
    }
}
