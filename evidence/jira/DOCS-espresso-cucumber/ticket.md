# Update Espresso Cucumber docs: 5 missing or incorrect points

**Type:** Task
**Priority:** Medium

## Summary
During the Prod regression on 7 Dec 2026, we found 5 points where the Espresso Cucumber docs are missing information or do not match what the product does. Each point below has the current text, the real behaviour, ready text for the page, and evidence.

## Pages to update
- https://www.testmuai.com/support/docs/espresso-cucumber/

## Environment
- Prod
- cucumber-android 4.10.0 and 7.18.1
- Pixel 8, Android 14
- HyperExecute CLI 0.2.373

## Org ID
2425799

The current docs text for every point is in `docs-now.txt` (read on 8 Dec 2026). All evidence files are in `attachments.zip`, one folder per point.

---

### 1. Shard ID
**Docs say now:** "Run the HyperExecute CLI with the `--verbose` flag to print the job ID and the shard IDs in the logs." (Download Cucumber Reports > Reports of a HyperExecute job). It does not say which value is the shard ID.

**Real behaviour:** The shard ID is the `Task id: HYPL-...` value in the `--verbose` output. The shard name from the YAML returns HTTP 404.

**Please add or change:**
> The shard ID is the value after `Task id:` in the `--verbose` output, for example `HYPL-1234567-...`. Use it as `shard={shardId}`. The shard `name` from your YAML is not a shard ID; the API returns 404 for it.

**Evidence:**
File: 1-shard-id/S5_hyperexecute_cli_output.txt, line 71
```
Task id: HYPL-2425799-1796653181534484543FXL
```
File: 1-shard-id/request-shard-name/meta.txt, lines 1-6
```
request: GET https://mobile-api.lambdatest.com/mobile-automation/api/v1/framework/jobs/8acf0ff6-a0c8-48da-b1c8-2dd201af11de/report/cucumber?shard=smoke-hh-fi
auth: HTTP Basic, $LT_USERNAME:$LT_ACCESS_KEY (not saved)
sent_utc: 2026-12-08T09:04:18Z
sent_ist: 2026-12-08 14:34:18 IST
http_code=404
time_total_s=0.437888
```
File: 1-shard-id/request-shard-name/response_body.json, line 1
```
{"message":"shard id passed does not belong to passed build id","status":"failed"}
```
File: 1-shard-id/request-task-id/meta.txt, lines 5-6
```
http_code=200
time_total_s=0.582358
```
File: 1-shard-id/request-task-id/response_body.json, lines 1-3
```
<?xml version="1.0" encoding="UTF-8"?>
<testsuite failures="0" name="cucumber.runtime.formatter.JUnitFormatter" skipped="0" tests="1" time="2.465433">
  <testcase classname="Login" name="Login valid" time="2.465433">
```

**IDs:** job 8acf0ff6-a0c8-48da-b1c8-2dd201af11de, shard (task) HYPL-2425799-1796653181534484543FXL

### 2. The "--" tag separator
**Docs say now:** Not mentioned. The page only says: "You can combine tags with `and`, `or`, `not` and parentheses."

**Real behaviour:** In cucumber-android 4.x, `--` works as AND (`@smoke--@HH--@FI` ran 1 test). In 7.x, the same value is not handled as AND, and the HyperExecute job ends with an error.

**Please add or change:**
> cucumber-android 4.x also accepts `--` between tags to mean AND, for example `@smoke--@HH`. cucumber-android 7.x does not support `--`. In 7.x, use `and`, for example `@smoke and @HH`.

Related bug: <Jira link of BUG-4>

**Evidence:**
File: 2-dash-separator/B07-4x-summary.txt, lines 1-6
```
job_id: 7a22d059-d63e-4597-9724-e93a6a174602
shard_ids (task ids): HYPL-2425799-1796656420283512362NJV
job_status: PASSED  cli_exit_code: 
tests in HyperExecute report: 1  passed: 1  not passed: 0
  shard HYPL-2425799-1796656420283512362NJV: 1 tests
    passed	Login > Login valid	pixel 8 14
```
File: 2-dash-separator/B07-7x-rerun-console.log, lines 65-69
```
2026-12-07T21:38:44+05:30    error    ERR::JOB::STS     Job error!
Job status
 ID: e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88
 Status:  ERROR 
 Remark: 
```

**IDs:** 4.x job 7a22d059-d63e-4597-9724-e93a6a174602; 7.x jobs 98a96990-7025-4040-be45-cd5130d9a14b and e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88

### 3. Duplicate scenario names
**Docs say now:** Not mentioned.

**Real behaviour:** cucumber-android 4.x does not allow two scenarios with the same name in one feature, and no test runs. cucumber-android 7.x runs both and names them "Same name 1" and "Same name 2".

**Please add or change:**
> With cucumber-android 4.x, every scenario in a feature file must have a unique name. If two scenarios have the same name, Cucumber stops before any test runs ("Duplicate scenario name"). cucumber-android 7.x allows duplicate names and adds a number to each one.

**Evidence:**
File: 3-duplicate-names/extra-f2-dup-cucumber4_20261207T145202Z.txt, lines 32-34
```
Error in initializationError(io.cucumber.junit.CucumberJUnitRunnerBuilder):
java.lang.Exception: 
Duplicate scenario name 'Same name' in feature 'Duplicate names'
```
File: 3-duplicate-names/F08-7x.log, lines 13-16
```
status: passed
tests: 2  passed: 2  failed: 0  other: 0
  passed	Same name 1	Pixel 8 14	RMAA-AND-2425799-1796656262980736583SHG
  passed	Same name 2	Pixel 8 14	RMAA-AND-2425799-1796656262980759895NJF
```

**IDs:** 4.x REST builds 32827681 and 32827947 (error); 7.x REST build 32827687 (2 passed)

### 4. Tag filter inside a custom runner
**Docs say now:** "A custom runner that extends `CucumberAndroidJUnitRunner` is also supported." (Prerequisites). Nothing about tag filters set inside the runner.

**Real behaviour:** A tag filter added inside a custom runner (for example `~@Ignore`) does not skip scenarios on TestMu AI. Locally it does. Each scenario is started by name, so the `@Ignore` scenario still runs.

**Please add or change:**
> If your custom runner adds a tag filter itself (for example to skip `@Ignore`), that filter does not skip scenarios on TestMu AI. Put the filter in `cucumberOptions.tags` instead, for example `"tags": "@smoke and not @Ignore"`.

Related bug: <Jira link of BUG-1>. Remove this note from the docs when the bug is fixed.

**Evidence:**
File: 4-runner-filter/local-logcat.txt, line 1041
```
12-07 21:37:11.141 17376 17376 I AndroidJUnitRunner: onCreate Bundle[{runnerBuilder=io.cucumber.junit.CucumberJUnitRunnerBuilder, tags=@smoke--~@Ignore, class=io.cucumber.junit.CucumberJUnitRunnerBuilder}]
```
File: 4-runner-filter/testmu-device-ignored-item.log, line 1981
```
12-07 16:07:55.871  8737  8737 I AndroidJUnitRunner: onCreate Bundle[{plugin=json:/sdcard/Download/lt_cucumber/com.example.regdemo/RMAA-AND-2425799-1796659666898342750RIA.json, runnerBuilder=io.cucumber.junit.CucumberJUnitRunnerBuilder, tags=@smoke--~@Ignore, class=io.cucumber.junit.CucumberJUnitRunnerBuilder, cucumberAndroidTestClass=Checkout#Ignored item, cucumberOptions=--tags '@smoke' --plugin 'json:/sdcard/Download/lt_cucumber/com.example.regdemo/RMAA-AND-2425799-1796659666898342750RIA.json'}]
```
File: 4-runner-filter/testmu-job-summary.txt, lines 4-9
```
tests in HyperExecute report: 4  passed: 4  not passed: 0
  shard HYPL-2425799-1796659656665595613PZT: 4 tests
    passed	Checkout > Checkout item	pixel 8 14
    passed	Checkout > Ignored item	pixel 8 14
    passed	Login > Login invalid	pixel 8 14
    passed	Login > Login valid	pixel 8 14
```

**IDs:** HyperExecute job f12a985c-53a8-49ff-81de-0b834cb9a135; REST builds 32827679 and 32827945 (4 tests); workaround build 32827689 (3 tests)

### 5. One build per device
**Docs say now:** The REST example sends `"device": ["Pixel 8-14", "Galaxy S23-13"]`, and the page says "The response contains the build ID." (Run Cucumber Tests with the REST API > Step 2)

**Real behaviour:** One REST request with 2 devices returns 2 build IDs, one per device. Each build has its own tests and results.

**Please add or change:**
> If you pass more than one device, TestMu AI creates one build per device. The response has one build ID per device in `buildId`. Get the status and the Cucumber report for each build ID separately.

**Evidence:**
File: 5-build-per-device/A17-4x_request.json, lines 4-7
```
  "device": [
    "Pixel 8-14",
    "Galaxy S23-13"
  ],
```
File: 5-build-per-device/A17-4x_response.json, line 1
```
{"status":["Success","Success"],"buildId":["32827605","32827613"],"message":["",""]}
```
File: 5-build-per-device/A17-both-builds.txt, lines 1-8
```
== 32827605 reg-A17-4x passed
  passed	Checkout item	Pixel 8 14
  passed	Login invalid	Pixel 8 14
  passed	Login valid	Pixel 8 14
== 32827613 reg-A17-4x passed
  passed	Checkout item	Galaxy S23 13
  passed	Login invalid	Galaxy S23 13
  passed	Login valid	Galaxy S23 13
```

**IDs:** 4.x builds 32827605 and 32827613; 7.x builds 32827601 and 32827617

---

**Done when:** all 5 points are updated on the live page, and the platform team has confirmed point 4.
