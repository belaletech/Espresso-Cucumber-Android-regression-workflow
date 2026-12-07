package com.example.regdemo.f2c4;

import io.cucumber.junit.CucumberOptions;

/** Feature files and step definitions for this extra test APK (F2, cucumber-android 4.10.0, duplicate scenario names, tag @dup). */
@CucumberOptions(
        features = "features",
        glue = "com.example.regdemo.steps"
)
public class CucumberTestOptions {
}
