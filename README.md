# cucumber-android Espresso regression on TestMu AI

## 1. What this project does

TestMu AI (formerly LambdaTest) can run **Cucumber tests written for Android Espresso** on real devices.
This project checks that this feature still works after changes. That kind of re-check is called a **regression**.

It contains:

- a tiny demo Android app (login, cart checkout, add two numbers)
- the same 8 Cucumber tests, built into two test APKs: one with **cucumber-android 4.x** and one with **7.x**
- one plain Espresso test APK without Cucumber, to check that the old flow still works
- scripts that upload the APKs, start a run and download the Cucumber reports
- `results.csv`, where every check and its result is written down

## 2. Project flow

```mermaid
flowchart TD
    A[Build APKs] --> B[Run on local emulator]
    B --> C{Counts match?}
    C -- No --> D[Fix the suite] --> A
    C -- Yes --> E[Upload to TestMu AI]
    E --> F[Smoke tests]
    F --> G{Smoke passed?}
    G -- No --> H[Stop and inform the dev team]
    G -- Yes --> I[Full regression: REST API and HyperExecute]
    I --> J[Download Cucumber reports]
    J --> K[Compare expected vs actual]
    K --> L[Update results.csv]
    L --> M[Final report]
```

## 3. Folder structure

```
ProdRegression/
├── app/                                  demo app under test
│   ├── build.gradle
│   └── src/main/
│       ├── AndroidManifest.xml
│       ├── java/com/example/regdemo/MainActivity.java
│       └── res/layout/activity_main.xml, res/values/strings.xml
├── shared/                               used by BOTH Cucumber suites
│   ├── assets/features/                  the 4 feature files (packed into the test APK as assets/features/)
│   │   ├── login.feature
│   │   ├── checkout.feature
│   │   ├── outline.feature
│   │   └── fail.feature
│   └── steps/java/com/example/regdemo/steps/AppSteps.java   step definitions
├── suites/
│   ├── cucumber4/                        test APK with cucumber-android 4.10.0
│   │   ├── build.gradle
│   │   └── src/main/java/.../cucumber4/CucumberTestOptions.java
│   ├── cucumber7/                        test APK with cucumber-android 7.18.1
│   │   ├── build.gradle
│   │   └── src/main/java/.../cucumber7/CucumberTestOptions.java
│   └── espresso/                         plain Espresso test APK (no Cucumber)
│       ├── build.gradle
│       └── src/main/java/.../espresso/LoginEspressoTest.java, CheckoutEspressoTest.java
├── scripts/
│   ├── _lib.sh          shared helpers (credential check, safe curl)
│   ├── build.sh         builds all APKs and copies them to dist/
│   ├── run-local.sh     runs one suite on a local emulator
│   ├── upload.sh        uploads an APK to TestMu AI
│   ├── run.sh           starts a build on TestMu AI
│   └── report.sh        downloads Cucumber reports
├── hyperexecute/
│   └── hyperexecute.yaml  HyperExecute smoke job (the CLI and APKs are copied here, not in git)
├── evidence/            proof: raw outputs and API responses (local only, not in git)
│   ├── local/           raw output of local emulator runs and build proof
│   ├── smoke/           TestMu AI smoke runs: uploads, requests, reports, CLI output
│   └── ids/             lt://APP... ids saved by upload.sh
├── dist/                built APKs (created by build.sh, not in git)
├── results.csv          every check: input, expected, actual, status, proof
├── build.gradle, settings.gradle, gradle.properties, gradlew, gradlew.bat, gradle/wrapper/
├── local.properties.example   copy to local.properties and set your SDK path
├── CLAUDE.md            rules for keeping this project tidy (local only, not in git)
└── README.md
```

## 4. What you need

| Tool | Version used | Check with |
|---|---|---|
| JDK | 21 (17+ works) | `java -version` |
| Android Studio with Android SDK | SDK Platform **35** (Android 15) | Android Studio > SDK Manager |
| Android SDK Build-Tools | 36.0.0 | `ls ~/Library/Android/sdk/build-tools` |
| adb | any recent | `adb version` |
| Emulator or phone | tested on Android 17 (API 37) | `adb devices` |
| curl, jq, python3 | any recent | `jq --version` |
| Gradle | 8.11.1 (comes with `./gradlew`, no install needed) | `./gradlew --version` |
| TestMu AI account | username + access key | your TestMu AI profile |

Library versions inside the test APKs: cucumber-android **4.10.0** and **7.18.1**, espresso-core **3.7.0**,
androidx.test core/runner **1.7.0**, androidx.test.ext:junit **1.3.0**. Android Gradle Plugin 8.7.3.

## 5. How to run

**Step 1. Tell Gradle where the SDK is (one time)**

```bash
cp local.properties.example local.properties
# then edit local.properties: sdk.dir=/Users/<you>/Library/Android/sdk
```

**Step 2. Build the 4 APKs**

```bash
scripts/build.sh
```

You get: `dist/app-debug.apk`, `dist/cucumber4-tests.apk`, `dist/cucumber7-tests.apk`, `dist/espresso-plain-tests.apk`.

**Step 3. Run on the local emulator, one suite at a time**

```bash
scripts/run-local.sh cucumber4     # expect 8 tests: 7 pass, 1 fail
scripts/run-local.sh cucumber7     # expect 8 tests: 7 pass, 1 fail
scripts/run-local.sh espresso      # expect 4 tests: all pass
```

It uses `emulator-5554`. For another device: `ANDROID_SERIAL=<serial> scripts/run-local.sh cucumber7`.
Raw output goes to `evidence/local/`.

**Step 4. Set your TestMu AI credentials (never write them in a file)**

```bash
export LT_USERNAME="your_username"
export LT_ACCESS_KEY="your_access_key"
```

The scripts never print these values. They give them to curl through standard input, so they don't show up in the terminal, the logs or the process list.

**Step 5. Upload the app and a test suite**

```bash
scripts/upload.sh dist/app-debug.apk app
scripts/upload.sh dist/cucumber7-tests.apk cucumber7
```

Each prints an id like `lt://APP...` and also saves it in `evidence/ids/<label>.txt`.
(The server sends this id in the field `app_id`.)

**Step 6. Start a run**

```bash
# See the request first, without sending anything:
scripts/run.sh --app "$(cat evidence/ids/app.txt)" --suite "$(cat evidence/ids/cucumber7.txt)" \
  --device "Pixel 8-14" --build "smoke-cucumber7" --tags "@smoke" --dry-run

# Send it (remove --dry-run):
scripts/run.sh --app "$(cat evidence/ids/app.txt)" --suite "$(cat evidence/ids/cucumber7.txt)" \
  --device "Pixel 8-14" --build "smoke-cucumber7" --tags "@smoke"
```

All `run.sh` options: `--app`, `--suite` (both required), `--device` (repeat for more devices),
`--build`, `--tags`, `--feature` (repeat for more), `--name`, `--plugins` (default `json,junit,html`),
`--single true|false`, `--no-cucumber`, `--dry-run`. See `scripts/run.sh --help`.

**Step 7. Download reports (only after the build has ended)**

```bash
scripts/report.sh --build <buildId>                     # JUnit XML + pass/fail summary
scripts/report.sh --build <buildId> --assets            # ZIP with JSON, XML and HTML
scripts/report.sh --build <buildId> --list-tests        # find test IDs
scripts/report.sh --build <buildId> --test-id <testId>  # one test only
scripts/report.sh --job <jobId> [--shard <shardId>] [--assets]   # HyperExecute
```

Add `--dry-run` to see the URL without sending anything. Files are saved in `evidence/`.

To check if a build has ended: `scripts/report.sh --build <buildId> --list-tests` shows each test and its status.

**Step 8. HyperExecute smoke job (optional)**

The HyperExecute CLI uploads the folder it runs from, so run it from the clean `hyperexecute/` folder only.

```bash
curl -L -o hyperexecute/hyperexecute https://downloads.lambdatest.com/hyperexecute/darwin/hyperexecute
chmod +x hyperexecute/hyperexecute
cp dist/app-debug.apk dist/cucumber7-tests.apk hyperexecute/
cd hyperexecute
./hyperexecute --config hyperexecute.yaml --verbose    # reads LT_USERNAME and LT_ACCESS_KEY from the environment
```

The output shows the job ID (`Job ID: ...`) and a task ID (`Task id: HYPL-...`).
**The task ID is the shard ID** for reports: `scripts/report.sh --job <jobId> --shard <taskId>`.
The shard *name* from the YAML (`smoke-hh-fi`) gives 404.
Note: the CLI also sends a small `git.diff` of uncommitted changes in this repo. Commit first if you don't want that.

## 6. Test scenarios (8 tests)

| # | Feature file | Scenario | Tags | Expected |
|---|---|---|---|---|
| 1 | login.feature | Login valid | @smoke @HH @FI | Pass |
| 2 | login.feature | Login invalid | @smoke @HH @SE | Pass |
| 3 | checkout.feature | Checkout item | @smoke @FI | Pass |
| 4 | checkout.feature | Ignored item | @smoke @HH @FI @Ignore | Pass (tag only; it still runs) |
| 5 | outline.feature | Add numbers, row 1 (1 + 2 = 3) | @outline | Pass |
| 6 | outline.feature | Add numbers, row 2 (5 + 7 = 12) | @outline | Pass |
| 7 | outline.feature | Add numbers, row 3 (10 + -4 = 6) | @outline | Pass |
| 8 | fail.feature | Intentional failure | @fail | **Fail** |

Total: 8 tests, 7 pass, 1 fail. A Scenario Outline counts as one test per Examples row.

**Why "Intentional failure" must fail:** it proves that TestMu AI really reports failures.
If all 8 tests came back green, we couldn't tell "everything works" apart from "failures are hidden".
It logs in correctly, then checks for the text "This text never appears", which the app never shows.
So it fails on its own assertion (`fail.feature:8`), not because of a crash or a missing step.
If it ever passes, or fails for another reason, something is wrong.

## 7. Test groups

All checks are listed in `results.csv` with their IDs.

- **A. Filters (REST API)**: `tags`, `features`, `features` with a line number, `name`, filters combined, `singleRunnerInvocation`. Every check runs on both 4.x and 7.x (IDs `A01-4x` … `A12-7x`).
- **B. HyperExecute**: the same suites as a HyperExecute job, including `tags` shards. A smoke YAML is in `hyperexecute/`; the CLI is downloaded locally (step 8).
- **C. Reports**: build and job reports, `/assets` ZIP, `?test_id=`, `?shard=`, 404 when there are no `plugins`, 403 while the build is still running.
- **D. Wrong input**: wrong access key (401), unknown build id or test id (404), plain Espresso APK used with Cucumber options, bad `plugins` value, quotes or commas where they're not allowed.
- **E. Old features still work**: plain Espresso without `cucumberOptions`, and uploads.
- **F. Known risks**: Android 17 with old Espresso, names with `,` or `#`, retries, a different feature path format in 4.x and 7.x, reports available only through the API.

## 8. How to read results

| Status | Meaning |
|---|---|
| **Pass** | Actual result is the same as Expected, and there is proof in `evidence/`. |
| **Fail** | Actual result is different from Expected. Write what happened in Notes. |
| **Blocked** | The check could not run (for example the API is down or a step before it failed). |
| **Not run** | Not started yet. |

**The test count matters more than a green build.** A build can be "green" while it silently ran
0 tests, or only 3 of 8. Always check the numbers: for no filter we expect exactly **8 tests, 7 pass, 1 fail**.
Too few tests means a filter or the feature path is wrong. Zero failures means failures are hidden.
Both are bugs, even if the dashboard looks green.

Note: in local runs, `INSTRUMENTATION_CODE: -1` at the end is normal. It means the run finished.

## 9. Current status

| Step | Status | Proof |
|---|---|---|
| Android SDK found, Platform 35 installed | Done | `evidence/local/build_20261207T134611Z.txt` |
| 4 APKs built, features inside the Cucumber APKs | Done | `evidence/local/build_20261207T134611Z.txt` |
| Local run cucumber 4.x: 8 tests, 7 pass, 1 fail | Done | `evidence/local/cucumber4_20261207T134403Z.txt` |
| Local run cucumber 7.x: 8 tests, 7 pass, 1 fail | Done | `evidence/local/cucumber7_20261207T134446Z.txt` |
| Local run plain Espresso: 4 tests, all pass | Done | `evidence/local/espresso_20261207T134518Z.txt` |
| "Intentional failure" fails on its own assertion | Done | both Cucumber files above |
| Upload of 4 APKs to TestMu AI (E03) | Done | `evidence/smoke/upload_*.json` |
| S1 cucumber 4.x, `@smoke and not @Ignore`: 3 tests, 3 pass | Done | build 32823187 |
| S2 cucumber 7.x, same options: 3 tests, 3 pass | Done | build 32823241 |
| S3 plain Espresso, no Cucumber: 4 tests, 4 pass | Done | build 32824131 |
| S4 reports for S1 and S2 (XML, ZIP, one test): HTTP 200 | Done | `evidence/smoke/report_build_*` |
| S5 HyperExecute shard job: 1 test, Login valid, pass | Done | job 8acf0ff6-a0c8-48da-b1c8-2dd201af11de |
| S6 job and shard reports (XML, ZIP): HTTP 200 | Done | `evidence/smoke/report_job_*` |
| Groups A–F, full regression | Partly done (A03, C02–C05, E01, E03 pass); rest not started | `results.csv` |

Local runs were on emulator-5554, Android 17 (API 37), arm64.
S1–S3 ran on Pixel 8, Android 14. S5 ran on Galaxy S23, Android 13 (HyperExecute could pick either device).
No smoke test needed a rerun.

## 10. Common problems and fixes

| Problem | Error you see | Fix |
|---|---|---|
| Android SDK not installed | `~/Library/Android/sdk` does not exist | Install Android Studio. It installs the SDK. |
| SDK Platform 35 missing | `Failed to find target with hash string 'android-35'` | Android Studio > Settings > Languages & Frameworks > Android SDK > SDK Platforms > tick **Android 15.0, API 35** > Apply. |
| Gradle can't find the SDK | `SDK location not found` | Create `local.properties` with `sdk.dir=...` (see step 1). |
| No device for local runs | `Device emulator-5554 is not connected` | Start an emulator in Android Studio (Device Manager), then check `adb devices`. |
| Shard report not found | HTTP 404 with `--shard smoke-hh-fi` | Use the task ID (`HYPL-...`) from the CLI output as the shard ID. |
| zsh splits words differently | `file not found: 'dist/app-debug app.apk'` in a loop | Run each `upload.sh` as its own command. |

Gradle is set to never download SDK parts by itself (`android.builder.sdkDownload=false` in `gradle.properties`),
so missing parts show up as clear errors instead of silent downloads.

## 11. Simple word list

- **APK**: the install file of an Android app. A *test APK* holds the tests and drives the app APK.
- **Espresso**: Google's tool that clicks and types in an Android app during a test and checks what's on screen.
- **Cucumber**: a tool for writing tests in plain sentences (Given / When / Then) inside `.feature` files.
- **Scenario**: one test case in a feature file. A *Scenario Outline* is a scenario that runs once per row of data.
- **Tag**: a label like `@smoke` on a scenario. You use tags to pick which tests run.
- **Shard**: one part of a test run when the tests are split up so the parts can run at the same time.
- **Emulator**: a virtual Android phone that runs on your computer.
- **Regression**: running the tests again after a change, to check that things that worked before still work.
