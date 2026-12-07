package com.example.regdemo.espresso;

import static androidx.test.espresso.Espresso.closeSoftKeyboard;
import static androidx.test.espresso.Espresso.onView;
import static androidx.test.espresso.action.ViewActions.click;
import static androidx.test.espresso.action.ViewActions.scrollTo;
import static androidx.test.espresso.action.ViewActions.typeText;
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
public class LoginEspressoTest {

    @Rule
    public ActivityScenarioRule<MainActivity> rule = new ActivityScenarioRule<>(MainActivity.class);

    private void login(String user, String password) {
        onView(withId(R.id.username)).perform(scrollTo(), typeText(user));
        onView(withId(R.id.password)).perform(scrollTo(), typeText(password));
        closeSoftKeyboard();
        onView(withId(R.id.login_button)).perform(scrollTo(), click());
    }

    @Test
    public void validLoginShowsWelcome() {
        login("demo", "secret123");
        onView(withId(R.id.login_status)).check(matches(withText("Welcome, demo")));
    }

    @Test
    public void invalidLoginShowsError() {
        login("demo", "wrong-password");
        onView(withId(R.id.login_status)).check(matches(withText("Invalid credentials")));
    }
}
