# BUG-1: Tag filter set by a custom Cucumber runner is ignored on TestMu AI ("@Ignore" scenario runs)

**Priority:** High

## 1. Title
Espresso Cucumber (cucumber-android 4.x): scenarios excluded by a custom runner's tag filter still run on TestMu AI. The same APK runs 3 tests locally and 4 tests on TestMu AI.

## 2. What is broken?
Our test APK has a custom runner (`com.example.regdemo.f1.IgnoreFilterRunner`, extends `CucumberAndroidJUnitRunner`). In `onCreate` it adds `~@Ignore` to the `tags` argument.
- Locally, with tag `@smoke`, the runner gets `tags=@smoke--~@Ignore` and runs **3 tests**. The `@Ignore` scenario "Ignored item" does not run.
- On TestMu AI (REST API and HyperExecute), with the same APK and the same tag `@smoke`, **4 tests** run. "Ignored item" also runs and passes.

The docs say custom runners that extend `CucumberAndroidJUnitRunner` are supported.

## 3. Where is it happening?
- Environment: Prod
- Product: App Automation, Espresso Cucumber. Both the REST API (`/framework/v1/espresso/build`) and HyperExecute (CLI 0.2.373).
- Device: Pixel 8, Android 14 (real device)
- Versions: cucumber-android 4.10.0, espresso-core 3.7.0, androidx.test runner 1.7.0
- Local comparison: Android emulator, Android 17 (API 37), same APKs

## 4. When did it start?
First observed: **2026-12-07 20:41:01 IST** (build 32827679, session create time 15:11:01 UTC). Not checked before this date.

## 5. How to reproduce?
APKs are in `apks/` (`app-debug.apk`, `extra-f1-cucumber4-runner.apk`).
1. Upload the app and the test suite:
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" -X POST "https://manual-api.lambdatest.com/app/uploadFramework" -F "appFile=@apks/app-debug.apk" -F "type=espresso-android"
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" -X POST "https://manual-api.lambdatest.com/app/uploadFramework" -F "appFile=@apks/extra-f1-cucumber4-runner.apk" -F "type=espresso-android"
```
2. Put the 2 returned `lt://APP...` values into `logs/testmu-rest/F06_request.json` (fields `app` and `testSuite`) and start the build:
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" -X POST "https://mobile-api.lambdatest.com/framework/v1/espresso/build" -H "Content-Type: application/json" --data-binary @logs/testmu-rest/F06_request.json
```
3. When the build ends, list the tests:
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" "https://mobile-api.lambdatest.com/mobile-automation/api/v1/sessions?build_id=<buildId>"
```
4. HyperExecute: put `app-debug.apk` as `app.apk` and `extra-f1-cucumber4-runner.apk` as `tests.apk` next to `hyperexecute.yaml` and run:
```
./hyperexecute --user "$LT_USERNAME" --key "$LT_ACCESS_KEY" --config hyperexecute.yaml --verbose --download-artifacts --download-report
```
5. Local comparison (any emulator):
```
adb install -r -t apks/app-debug.apk && adb install -r -t apks/extra-f1-cucumber4-runner.apk
adb shell am instrument -w -r -e tags '@smoke' com.example.regdemo.f1/com.example.regdemo.f1.IgnoreFilterRunner
```

## 6. Expected vs Actual
| | Local emulator | TestMu AI |
|---|---|---|
| Expected | 3 tests (Login valid, Login invalid, Checkout item) | 3 tests, same as local |
| Actual | 3 tests | **4 tests**: "Ignored item" (tagged `@smoke @Ignore`) also runs |

Workaround: put the filter in the request instead of the runner. `"tags": "@smoke and not @Ignore"` gives 3 tests (build 32827689).

## 7. Proof & Artefacts

### Local emulator: 3 tests

**Finding:** Local command passes only `tags '@smoke'`, and 3 tests run
File: logs/local-emulator/run-console.txt, lines 5-6
```
# command: adb shell am instrument -w -r -e tags '@smoke' com.example.regdemo.f1/com.example.regdemo.f1.IgnoreFilterRunner
total: 3  passed: 3  failed: 0  ignored: 0
```

**Finding:** Locally, the runner receives `tags=@smoke--~@Ignore` and no other test selection
File: logs/local-emulator/logcat.txt, line 1041
```
12-07 21:37:11.141 17376 17376 I AndroidJUnitRunner: onCreate Bundle[{runnerBuilder=io.cucumber.junit.CucumberJUnitRunnerBuilder, tags=@smoke--~@Ignore, class=io.cucumber.junit.CucumberJUnitRunnerBuilder}]
```

**Finding:** Local run plans 3 tests and finishes 3 tests
File: logs/local-emulator/logcat.txt, lines 1068-1069
```
12-07 21:37:11.470 17376 17394 I TestRunner: run started: 3 tests
12-07 21:37:11.471 17376 17394 I TestRunner: started: Checkout item(Checkout)
```
File: logs/local-emulator/logcat.txt, line 3414
```
12-07 21:37:24.870 17376 17394 I TestRunner: run finished: 3 tests, 0 failed, 0 ignored
```

**Finding:** Raw local instrumentation output ends with 3 tests
File: logs/local-emulator/instrumentation-output.txt, line 52
```
OK (3 tests)
```

### TestMu AI HyperExecute job f12a985c-53a8-49ff-81de-0b834cb9a135: 4 tests

**Finding:** "Ignored item" ran on TestMu AI (4 tests, all passed)
File: logs/testmu-hyperexecute-job-f12a985c/summary.txt, lines 1-9
```
job_id: f12a985c-53a8-49ff-81de-0b834cb9a135
shard_ids (task ids): HYPL-2425799-1796659656665595613PZT
job_status: PASSED  cli_exit_code: 0
tests in HyperExecute report: 4  passed: 4  not passed: 0
  shard HYPL-2425799-1796659656665595613PZT: 4 tests
    passed	Checkout > Checkout item	pixel 8 14
    passed	Checkout > Ignored item	pixel 8 14
    passed	Login > Login invalid	pixel 8 14
    passed	Login > Login valid	pixel 8 14
```

**Finding:** On TestMu AI, the runner also gets `tags=@smoke--~@Ignore`, but the platform adds `cucumberAndroidTestClass=Checkout#Ignored item` and `cucumberOptions=--tags '@smoke'`
File: logs/testmu-hyperexecute-job-f12a985c/artifacts/RMAA-AND-2425799-1796659666898342750RIA/device.log, line 1981
```
12-07 16:07:55.871  8737  8737 I AndroidJUnitRunner: onCreate Bundle[{plugin=json:/sdcard/Download/lt_cucumber/com.example.regdemo/RMAA-AND-2425799-1796659666898342750RIA.json, runnerBuilder=io.cucumber.junit.CucumberJUnitRunnerBuilder, tags=@smoke--~@Ignore, class=io.cucumber.junit.CucumberJUnitRunnerBuilder, cucumberAndroidTestClass=Checkout#Ignored item, cucumberOptions=--tags '@smoke' --plugin 'json:/sdcard/Download/lt_cucumber/com.example.regdemo/RMAA-AND-2425799-1796659666898342750RIA.json'}]
```

**Finding:** "Ignored item" starts and finishes on the device
File: logs/testmu-hyperexecute-job-f12a985c/artifacts/RMAA-AND-2425799-1796659666898342750RIA/device.log, lines 2751-2753
```
12-07 16:07:56.349  8737  8777 I TestRunner: run started: 1 tests
12-07 16:07:56.351  8737  8777 I TestRunner: started: Ignored item(Checkout)
12-07 16:07:56.363  8737  8777 D cucumber-android: Ignored item
```
File: logs/testmu-hyperexecute-job-f12a985c/artifacts/RMAA-AND-2425799-1796659666898342750RIA/device.log, line 4187
```
12-07 16:07:57.566  8737  8777 I TestRunner: finished: Ignored item(Checkout)
```
File: logs/testmu-hyperexecute-job-f12a985c/artifacts/RMAA-AND-2425799-1796659666898342750RIA/device.log, line 4204
```
12-07 16:07:57.661  8737  8777 I TestRunner: run finished: 1 tests, 0 failed, 0 ignored
```

**Finding:** Instrumentation result for "Ignored item" is OK
File: logs/testmu-hyperexecute-job-f12a985c/artifacts/RMAA-AND-2425799-1796659666898342750RIA/instrumentation.log, lines 14-20
```
INSTRUMENTATION_STATUS: test=Ignored item
INSTRUMENTATION_STATUS_CODE: 0
INSTRUMENTATION_RESULT: stream=

Time: 1.312

OK (1 test)
```

### TestMu AI REST builds 32827679 and 32827945: 4 tests

**Finding:** Request has only `"tags": "@smoke"`
File: logs/testmu-rest/F06_request.json, lines 7-16
```
  "build": "reg-F06",
  "singleRunnerInvocation": false,
  "cucumberOptions": {
    "plugins": [
      "json",
      "junit",
      "html"
    ],
    "tags": "@smoke"
  }
```

**Finding:** Build 32827679 ran 4 tests, including "Ignored item"
File: logs/testmu-rest/build_32827679_summary.txt, lines 1-8
```
build_id: 32827679
build_name: reg-F06
status: passed
tests: 4  passed: 4  failed: 0  other: 0
  passed	Checkout item	Pixel 8 14	RMAA-AND-2425799-1796656258581368894NKG
  passed	Ignored item	Pixel 8 14	RMAA-AND-2425799-1796656258581396269DXI
  passed	Login invalid	Pixel 8 14	RMAA-AND-2425799-1796656258581442894KNY
  passed	Login valid	Pixel 8 14	RMAA-AND-2425799-1796656258581463089GTH
```

**Finding:** Rerun build 32827945 gives the same 4 tests
File: logs/testmu-rest/build_32827945_summary.txt, lines 1-8
```
build_id: 32827945
build_name: reg-F06-rerun
status: passed
tests: 4  passed: 4  failed: 0  other: 0
  passed	Checkout item	Pixel 8 14	RMAA-AND-2425799-1796656470193198615KKE
  passed	Ignored item	Pixel 8 14	RMAA-AND-2425799-1796656470193213794QQQ
  passed	Login invalid	Pixel 8 14	RMAA-AND-2425799-1796656470193251815RWS
  passed	Login valid	Pixel 8 14	RMAA-AND-2425799-1796656470193268397RHR
```

**Finding:** Workaround works: `"@smoke and not @Ignore"` in the request gives 3 tests
File: logs/testmu-rest/build_32827689_summary.txt, lines 1-7
```
build_id: 32827689
build_name: reg-F07
status: passed
tests: 3  passed: 3  failed: 0  other: 0
  passed	Login invalid	Pixel 8 14	RMAA-AND-2425799-1796656264802357861WQX
  passed	Login valid	Pixel 8 14	RMAA-AND-2425799-1796656264802378029NOJ
  passed	Checkout item	Pixel 8 14	RMAA-AND-2425799-1796656264802406993KWA
```

### Side by side: the runner arguments
| | Local emulator (`logs/local-emulator/logcat.txt:1041`) | TestMu AI (`device.log:1981`) |
|---|---|---|
| `tags` | `@smoke--~@Ignore` | `@smoke--~@Ignore` |
| `cucumberAndroidTestClass` | not set | `Checkout#Ignored item` |
| `cucumberOptions` | not set | `--tags '@smoke' --plugin 'json:...'` |
| Tests run | 3 | 4 |

**What the logs show about the cause:** the runner's own filter does reach the runner on TestMu AI (`tags=@smoke--~@Ignore`). TestMu AI also starts each scenario by name with `cucumberAndroidTestClass=Checkout#Ignored item`, and that scenario runs. The scenario list seems to come only from `cucumberOptions` (`--tags '@smoke'`), which does not include the runner's `~@Ignore`. The logs do not show how TestMu AI builds that list, so please confirm.

The full `am instrument` command that TestMu AI uses does not appear in the device log or the CLI output. Only the runner arguments (line 1981) are visible.

## 8. Mandatory Jira fields
- **Org ID:** 2425799 (from `"org_id":2425799` in the sessions API response)
- **Test IDs:**
  - HyperExecute job: f12a985c-53a8-49ff-81de-0b834cb9a135, shard (task) HYPL-2425799-1796659656665595613PZT
  - HyperExecute "Ignored item" session: RMAA-AND-2425799-1796659666898342750RIA
  - REST build 32827679, "Ignored item" session RMAA-AND-2425799-1796656258581396269DXI
  - REST build 32827945, "Ignored item" session RMAA-AND-2425799-1796656470193213794QQQ
  - Workaround build: 32827689
- **Reproducibility:** TestMu AI 3 of 3 (2 REST builds, 1 HyperExecute job). Local 3 tests in 2 of 2 runs (`logs/local-emulator/earlier-run_20261207T145146Z.txt` and `logs/local-emulator/instrumentation-output.txt`).
