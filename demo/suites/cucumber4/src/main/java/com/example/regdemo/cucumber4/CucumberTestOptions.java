package com.example.regdemo.cucumber4;

import io.cucumber.junit.CucumberOptions;

/**
 * Tells cucumber-android 4.10.0 where the feature files are (the "features" folder in the
 * test APK assets) and where the step definitions are. No plugin path is set here:
 * TestMu AI sets report plugins itself from the build request.
 */
@CucumberOptions(
        features = "features",
        glue = "com.example.regdemo.steps"
)
public class CucumberTestOptions {
}
