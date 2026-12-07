package com.example.regdemo.espresso;

import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.action.ViewActions.scrollTo;
import static androidx.test.espresso.assertion.ViewAssertions.matches;
import static androidx.test.espresso.matcher.ViewMatchers.withId;
import static androidx.test.espresso.matcher.ViewMatchers.withText;

import androidx.test.ext.junit.rules.ActivityScenarioRule;
import androidx.test.ext.junit.runners.AndroidJUnit4;

import com.example.regdemo.MainActivity;
import com.example.regdemo.R;

import org.junit.Rule;
import org.junit.Test;
import org.junit.runner.RunWith;

@RunWith(AndroidJUnit4.class)
public class CheckoutEspressoTest {

    @Rule
    public ActivityScenarioRule<MainActivity> rule = new ActivityScenarioRule<>(MainActivity.class);

    @Test
    public void checkoutWithOneItem() {
        onView(withId(R.id.add_item)).perform(scrollTo(), click());
        onView(withId(R.id.checkout)).perform(scrollTo(), click());
        onView(withId(R.id.checkout_status)).perform(scrollTo())
                .check(matches(withText("Order placed: 1 item(s)")));
    }

    @Test
    public void checkoutWithEmptyCart() {
        onView(withId(R.id.checkout)).perform(scrollTo(), click());
        onView(withId(R.id.checkout_status)).perform(scrollTo())
                .check(matches(withText("Cart is empty")));
    }
}
