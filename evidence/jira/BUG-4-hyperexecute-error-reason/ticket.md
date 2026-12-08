# BUG-4: HyperExecute hides the real error reason for Espresso Cucumber jobs

**Priority:** Medium

## 1. Title
HyperExecute (Espresso Cucumber): the error cause is cut off for cucumber-android 4.x, and a job fails with "Job error!" and an empty Remark for a 7.x shard value

## 2. What is broken?
**Case 1: cucumber-android 4.x, duplicate scenario names.** The feature has 2 scenarios with the same name. cucumber-android 4.x refuses this with the message "Duplicate scenario name 'Same name' in feature 'Duplicate names'". The 4.x exception message starts with a line break, which is the likely reason HyperExecute prints only `Cause: java.lang.Exception:`, with nothing after it. It also gives a hint about "the tags expression, the feature paths and the name regular expression", which is not the problem. We only found the real cause by running the same APK locally.

**Case 2: cucumber-android 7.x, shard value with "--".** A tag shard value `"@smoke--@HH--@FI"` (the 4.x way to write AND) is not handled as AND by cucumber-android 7.x. We do not know if 7.x reads it as an invalid expression or as one tag that matches nothing. The job ends with `ERR::JOB::STS Job error!`, `Status: ERROR` and an **empty `Remark:`**. There are 0 tasks and no report. The user gets no reason.

## 3. Where is it happening?
- Environment: Prod
- Product: HyperExecute, framework `android/espresso`, CLI 0.2.373 (macOS arm64)
- Device: Pixel 8, Android 14
- Versions: case 1 cucumber-android 4.10.0; case 2 cucumber-android 7.18.1; espresso-core 3.7.0

## 4. When did it start?
First observed: **2026-12-07 20:43:02 IST** (case 2, job 98a96990). Case 1 first seen at 2026-12-07 20:45:44 IST (job d3d04368). Case 2 last seen at 21:38:44 IST.

## 5. How to reproduce?
APKs are in `apks/`. For each case, make a folder with `app.apk` (= `apks/app-debug.apk`), `tests.apk` and the YAML named `hyperexecute.yaml`.
1. Case 1: `tests.apk` = `apks/extra-f2-dup-cucumber4.apk`, YAML = `f09-duplicate-hyperexecute.yaml`
2. Case 2: `tests.apk` = `apks/cucumber7-tests.apk`, YAML = `b07-shard-dashdash.yaml` (replace `__BUILD_NAME__` with any name and `__DEVICES__` with `["Pixel 8-14"]`)
3. Run in that folder:
```
./hyperexecute --user "$LT_USERNAME" --key "$LT_ACCESS_KEY" --config hyperexecute.yaml --verbose --download-artifacts --download-report
```
4. Case 1 local comparison:
```
adb shell am instrument -w -r -e tags '@dup' com.example.regdemo.f2c4/io.cucumber.android.runner.CucumberAndroidJUnitRunner
```

## 6. Expected vs Actual
| | Expected | Actual |
|---|---|---|
| Case 1 | The cause shows the real text: "Duplicate scenario name 'Same name' in feature 'Duplicate names'" | `Cause: java.lang.Exception:` (empty), plus a hint about tags, paths and regex |
| Case 2 | A clear reason, such as "invalid tag expression" or "no tests matched your filters" | `Job error!`, `Status: ERROR`, empty `Remark:` |

## 7. Proof & Artefacts

### Case 1: cause is cut off (cucumber-android 4.x)

**Finding:** HyperExecute shows `Cause: java.lang.Exception:` with no text (job d3d04368)
File: logs/case1-4x-duplicate/job-d3d04368/cli-output.txt, lines 27-33
```
2026-12-07T20:45:44+05:30    error    Cucumber could not start with the given cucumberOptions. Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception: (jobId: d3d04368-007e-404d-aa18-b127505462ed) - Error doing test discovery.
Quit requested from main goroutine....
Waiting for the goroutines to exit
All lifecycle goroutines exited
Exiting application due to error Cucumber could not start with the given cucumberOptions. Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception: (jobId: d3d04368-007e-404d-aa18-b127505462ed)
main: all goroutines have finished.
Error: Cucumber could not start with the given cucumberOptions. Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception: (jobId: d3d04368-007e-404d-aa18-b127505462ed)
```

**Finding:** Same on rerun (job 604eec3f)
File: logs/case1-4x-duplicate/job-604eec3f/cli-output.txt, line 33
```
Error: Cucumber could not start with the given cucumberOptions. Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception: (jobId: 604eec3f-b1ea-4076-86de-63549ef46391)
```

**Finding:** Real cause from the local run of the same APK. The message starts on a new line after `java.lang.Exception:`, which is the likely reason the cause is cut off.
File: logs/case1-4x-duplicate/local-emulator/extra-f2-dup-cucumber4_20261207T145202Z.txt, lines 16-19
```
INSTRUMENTATION_STATUS: stack=java.lang.Exception: 
Duplicate scenario name 'Same name' in feature 'Duplicate names'
	at io.cucumber.junit.CucumberJUnitRunner.throwErrorIfDuplicateScenarios(CucumberJUnitRunner.java:190)
	at io.cucumber.junit.CucumberJUnitRunner.<init>(CucumberJUnitRunner.java:164)
```
File: logs/case1-4x-duplicate/local-emulator/extra-f2-dup-cucumber4_20261207T145202Z.txt, lines 32-35
```
Error in initializationError(io.cucumber.junit.CucumberJUnitRunnerBuilder):
java.lang.Exception: 
Duplicate scenario name 'Same name' in feature 'Duplicate names'
	at io.cucumber.junit.CucumberJUnitRunner.throwErrorIfDuplicateScenarios(CucumberJUnitRunner.java:190)
```

### Case 2: "Job error!" with empty Remark (cucumber-android 7.x)

**Finding:** Shard value used
File: b07-shard-dashdash.yaml, lines 18-24
```
      tags: "not @Ignore"
      plugins: ["json", "junit", "html"]
    shards:
      mappings:
        - name: smoke-hh-fi-dashes
          strategy: tags
          values: ["@smoke--@HH--@FI"]
```

**Finding:** Job error with empty Remark (new run with --verbose, job e9f3a1fb)
File: logs/case2-7x-dashdash/job-e9f3a1fb/cli-output.txt, lines 59-68
```
Task id: HYPL-2425799-1796659750224750097ASE
Sending new task alert to stage manager for taskId: HYPL-2425799-1796659750224750097ASE
Job e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88 has  ERROR 
Build Link: https://appautomation.lambdatest.com/build?jobid=e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88
2026-12-07T21:38:44+05:30    error    ERR::JOB::STS     Job error!
Job status
 ID: e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88
 Status:  ERROR 
 Remark: 
 OrgID: 
```

**Finding:** Same in the first run (job 98a96990)
File: logs/case2-7x-dashdash/job-98a96990/cli-output.txt, lines 64-71
```
Job 98a96990-7025-4040-be45-cd5130d9a14b has  ERROR 
Build Link: https://appautomation.lambdatest.com/build?jobid=98a96990-7025-4040-be45-cd5130d9a14b
2026-12-07T20:43:02+05:30    error    ERR::JOB::STS     Job error!
Job status
 ID: 98a96990-7025-4040-be45-cd5130d9a14b
 Status:  ERROR 
 Remark: 
 OrgID: 
```

**Finding:** Comparison: the same YAML with the cucumber-android 4.x suite passes (1 test), so the shard value is the cause
File: logs/case2-compare-4x-passes/B07-4x-run-console.log, lines 112-117
```
job_id: 7a22d059-d63e-4597-9724-e93a6a174602
shard_ids (task ids): HYPL-2425799-1796656420283512362NJV
job_status: PASSED  cli_exit_code: 0
tests in HyperExecute report: 1  passed: 1  not passed: 0
  shard HYPL-2425799-1796656420283512362NJV: 1 tests
    passed	Login > Login valid	pixel 8 14
```

## 8. Mandatory Jira fields
- **Org ID:** 2425799 (from `"org_id":2425799` in the sessions API response). The CLI prints an empty `OrgID:` line.
- **Test IDs:**
  - Case 1: jobs d3d04368-007e-404d-aa18-b127505462ed and 604eec3f-b1ea-4076-86de-63549ef46391
  - Case 2: jobs 98a96990-7025-4040-be45-cd5130d9a14b (task HYPL-2425799-1796656424554735093DBA) and e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88 (task HYPL-2425799-1796659750224750097ASE)
  - Comparison: job 7a22d059-d63e-4597-9724-e93a6a174602
- **Reproducibility:** Case 1: 2 of 2. Case 2: 2 of 2.
