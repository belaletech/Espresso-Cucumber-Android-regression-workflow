package com.example.regdemo.f1;

import android.os.Bundle;

import io.cucumber.android.runner.CucumberAndroidJUnitRunner;

/**
 * F1: a custom runner that adds the tag filter "~@Ignore" by itself (old 4.x style).
 * In cucumber-android 4.x, "--" separates tag filters, and all of them must match.
 * So "@smoke" from the caller becomes "@smoke--~@Ignore".
 */
public class IgnoreFilterRunner extends CucumberAndroidJUnitRunner {
    @Override
    public void onCreate(Bundle bundle) {
        String tags = bundle.getString("tags");
        bundle.putString("tags", (tags == null || tags.isEmpty()) ? "~@Ignore" : tags + "--~@Ignore");
        super.onCreate(bundle);
    }
}
