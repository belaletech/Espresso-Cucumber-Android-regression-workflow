package com.example.regdemo.f1;

import io.cucumber.junit.CucumberOptions;

/** Feature files and step definitions for this extra test APK (F1, cucumber-android 4.10.0, custom runner adds ~@Ignore). */
@CucumberOptions(
        features = "features",
        glue = "com.example.regdemo.steps"
)
public class CucumberTestOptions {
}
