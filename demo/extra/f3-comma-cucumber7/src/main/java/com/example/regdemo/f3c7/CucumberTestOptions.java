package com.example.regdemo.f3c7;

import io.cucumber.junit.CucumberOptions;

/** Feature files and step definitions for this extra test APK (F3, cucumber-android 7.18.1, comma in scenario name, tag @comma). */
@CucumberOptions(
        features = "features",
        glue = "com.example.regdemo.steps"
)
public class CucumberTestOptions {
}
