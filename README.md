# Espresso + Cucumber Android tests: run them 4 ways

## 1. What this project does

This project runs **Android Espresso tests**, written in plain **Cucumber** sentences or as plain Espresso,
in 4 ways: on a local emulator, on your own phone, on TestMu AI real devices (REST API),
and on TestMu AI **HyperExecute**.

You can use it with:

- **the demo suite** in `demo/`: a tiny app and 8 Cucumber tests, built for cucumber-android **4.x** and **7.x**, plus 4 plain Espresso tests
- **your own app and test APK**: no code changes needed, only `config.env`

It is also a **regression** project. It checks that TestMu AI's Cucumber support still works after changes.
Every check and its result is in `results.csv`, and the latest report is in [reports/regression/REPORT.md](reports/regression/REPORT.md).

> Android only. Espresso does not run on iOS or on iOS simulators.
> Written for **macOS and Linux**. It is tested on macOS. **Linux is not tested.**

## 2. Which way should I use?

| Way | Where tests run | What you need | Use it when |
|---|---|---|---|
| 1. Local emulator | a virtual phone on your computer | Android SDK (adb), an emulator | you write or fix tests, or want fast, free runs |
| 2. Physical phone | your own Android phone, by USB | adb, a USB cable, USB debugging on | you need a real phone and have one |
| 3. TestMu AI real device (API) | TestMu AI real phones in the cloud | TestMu AI account, curl, jq | you need many real devices, or Cucumber reports from the cloud |
| 4. HyperExecute | TestMu AI, split into parallel parts | TestMu AI account, the HyperExecute CLI | you have many tests and want them split (autosplit or shards) |

## 3. How it works

```mermaid
flowchart LR
    A[Clone the repo] --> B[scripts/check-setup.sh]
    B --> C{Which APKs?}
    C -- Demo --> D[scripts/build.sh]
    C -- Your own --> E[Put APKs in my-apks/ and edit config.env]
    D --> F{Choose a way}
    E --> F
    F --> W1[1. local-emulator/run.sh]
    F --> W2[2. local-device/run.sh]
    F --> W3[3. testmu-api/upload.sh + run.sh]
    F --> W4[4. hyperexecute/run.sh]
    W1 --> R[Report in reports/]
    W2 --> R
    W3 --> R
    W4 --> R
```

Regression flow (how this project checks TestMu AI):

```mermaid
flowchart LR
    A[Build APKs] --> B[Run on local emulator]
    B --> C{Counts as expected?}
    C -- No --> A
    C -- Yes --> D[Smoke on TestMu AI]
    D --> E[Full regression: groups A to F]
    E --> F[results.csv]
    F --> G[REPORT.md + REPORT.html]
```

## 4. Folder structure

```
.
├── local-emulator/run.sh     Way 1: run on a local emulator
├── local-device/run.sh       Way 2: run on a phone connected by USB
├── testmu-api/               Way 3: TestMu AI real devices by REST API
│   ├── upload.sh             upload the app and the test APK
│   ├── run.sh                start a build (add --wait to wait for the result)
│   ├── wait.sh               wait for builds that are already running and list their tests
│   └── report.sh             download Cucumber reports (XML or ZIP)
├── hyperexecute/             Way 4: HyperExecute
│   ├── run.sh
│   ├── templates/            autosplit.yaml, tag-shards.yaml, class-shards.yaml
│   └── regression/           the extra YAML files used by the regression
├── demo/                     demo app and test suites (a Gradle project)
│   ├── app/                  the app under test
│   ├── shared/               8 Cucumber scenarios (assets/features) and step code
│   ├── suites/               cucumber4, cucumber7, espresso (plain)
│   └── extra/                extra test APKs only for regression checks F1-F3
├── scripts/
│   ├── build.sh              builds the demo APKs into dist/
│   ├── check-setup.sh        shows what is installed or missing
│   ├── make-report.py        builds reports/regression/REPORT.md and REPORT.html from results.csv
│   └── _lib.sh, _local.sh, apkinfo.py   shared helpers
├── config.example.env        copy to config.env (your settings, not in Git)
├── dist/                     the built demo APKs (from scripts/build.sh)
├── reports/                  output of every run; reports/regression/ has the final report
├── evidence/                 raw proof of the regression (API responses, logs) and Jira drafts;
│                             credentials, signed download links and cookies are replaced by <redacted>
├── results.csv               every regression check: input, expected, actual, status, proof
└── README.md
```

Not in Git: `config.env`, `dist/` (built APKs), `reports/` (except the regression report), `evidence/` (raw proof),
`demo/local.properties`, and the HyperExecute CLI file.

## 5. Setup (one time)

**1. Clone**

```bash
git clone https://github.com/belaletech/Espresso-Cucumber-Android-regression-workflow.git
cd Espresso-Cucumber-Android-regression-workflow
```

**2. Install the tools you need**

| Tool | Needed for | Check with |
|---|---|---|
| bash, curl, jq, python3 | all ways | `jq --version` |
| Android SDK platform-tools (adb) | Way 1 and 2 | `adb version` |
| An emulator (Android Studio > Device Manager) | Way 1 | `adb devices` |
| TestMu AI username and access key | Way 3 and 4 | your TestMu AI profile |
| HyperExecute CLI | Way 4 | see Way 4 |
| JDK 17+ and Android SDK Platform 35 + Build-Tools 36.0.0 | building the demo only | `java -version` |

**If you bring your own APKs, you do not need** Java, Gradle, Android Studio or the SDK Platform.
For Way 3 and 4 you do not even need adb.

**3. Check your setup**

```bash
scripts/check-setup.sh
```

It shows `[OK]` or `[MISSING]` for each way. It never installs anything.

**4. Your settings**

```bash
cp config.example.env config.env
```

`config.env` has: `APP_APK`, `TEST_APK`, `SUITE_TYPE` (cucumber or espresso), `TAGS`, `DEVICES`, `CONCURRENCY`.
Without `config.env` the demo values are used. **Never put your username or access key in this file.**

**5. Your TestMu AI login (Way 3 and 4 only)**

Type the access key with `read -s`, so it is not shown on screen and not saved in a file or in shell history:

```bash
export LT_USERNAME="your_username"
read -s LT_ACCESS_KEY && export LT_ACCESS_KEY     # paste the key, press Enter
```

The scripts never print these values and remove them from every saved file.

## 6. Quick start with the demo suite

```bash
cp demo/local.properties.example demo/local.properties    # then set sdk.dir (check-setup.sh shows your SDK folder)
scripts/build.sh                                         # builds 4 APKs into dist/
local-emulator/run.sh                                    # runs the demo Cucumber 7.x suite on your emulator
```

Expected output (the end):

```
total: 8  passed: 7  failed: 1  ignored: 0
FAILED (assertion): Intentional failure > Intentional failure
```

The exit code is **1**, because one test fails **on purpose** (see section 13).
To see an all-green run: `local-emulator/run.sh --tags "not @fail"` (7 tests, exit code 0).

## 7. Use your own app and test suite

You need **2 APKs**:

| APK | What it is | How to build it (in your Android project) | Usual output path |
|---|---|---|---|
| app APK | your app | `./gradlew assembleDebug` | `app/build/outputs/apk/debug/app-debug.apk` |
| test APK | your Espresso tests (`src/androidTest`) | `./gradlew assembleDebugAndroidTest` | `app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk` |

1. Copy both into a folder `my-apks/` in this repo (APK files are never added to Git).
2. Edit `config.env`:
   ```bash
   APP_APK=my-apks/app-debug.apk
   TEST_APK=my-apks/app-debug-androidTest.apk
   SUITE_TYPE=cucumber        # or espresso for plain Espresso tests
   TAGS=                      # Cucumber only, e.g. "@smoke and not @Ignore"
   ```
3. Run any of the 4 ways. The local scripts read the package and the test runner from your test APK,
   and they find out by themselves if it is a Cucumber suite.

Rules:

- **Same signing key.** The app APK and the test APK must be signed with the same key.
  Two debug builds from the same computer are, by default. If not, Android refuses to start the tests.
- **Cucumber suites** must use cucumber-android **4.x or 7.x** with `CucumberAndroidJUnitRunner` (or a subclass),
  and the feature files must be inside the test APK, in `assets/features/`.
- **Plain Espresso** suites use `androidx.test.runner.AndroidJUnitRunner`. Filter them by class, not by tags.

## 8. Way 1: Local emulator

1. Start an emulator: Android Studio > Device Manager > press Play.
2. Check it: `adb devices` shows a line like `emulator-5554   device`.
3. Run:

```bash
local-emulator/run.sh                                                    # uses config.env
local-emulator/run.sh --test dist/cucumber4-tests.apk --tags "@smoke--~@Ignore"
local-emulator/run.sh --test dist/espresso-plain-tests.apk --class com.example.regdemo.espresso.LoginEspressoTest
```

Options: `--app`, `--test`, `--tags` (Cucumber), `--class` (plain Espresso, repeat for more), `--serial` (if more than one emulator runs).
The script only uses emulators. It never uninstalls an app or clears data. If Android refuses an update
because the installed app has another signature, it tells you the command to remove it yourself.

Expected output:

```
Device: emulator-5554 (sdk_gphone64_arm64, Android 17, API 37)
total: 4  passed: 4  failed: 0  ignored: 0
```

Report: `reports/local-emulator/<test-apk>_<time>_summary.txt` (total, passed, failed, failed names)
and the raw output next to it. Exit code: 0 = all passed, 1 = a test failed or 0 tests ran.

**cucumber-android 4.x on a local run:** 4.x cannot take spaces in `--tags`. Use the 4.x form, with `--` between filters
(all must match) and `~` for "not": `"@smoke--~@Ignore"`. 7.x accepts `"@smoke and not @Ignore"`.
On TestMu AI (Way 3 and 4) both versions accept the normal form.

## 9. Way 2: Physical phone (USB)

1. On the phone: Settings > About phone > tap **Build number** 7 times. This turns on Developer options.
2. Settings > System > Developer options > turn on **USB debugging**.
3. Connect the phone by USB. On the phone, tap **Allow** on the "Allow USB debugging?" prompt.
4. Check it: `adb devices` shows your phone with the word `device`. If it says `unauthorized`, unlock the phone and tap Allow.
5. Run:

```bash
local-device/run.sh
local-device/run.sh --serial <id-from-adb-devices>      # if more than one phone is connected
```

The script asks before it installs anything on your phone (skip the question with `--yes`). It only uses physical phones.
Expected output and report: the same as Way 1, in `reports/local-device/`.

## 10. Way 3: TestMu AI real device (REST API)

1. Set your login (section 5, step 5).
2. Upload the app and the test APK from `config.env`:

```bash
testmu-api/upload.sh
```

Expected: `HTTP 200` twice and ids like `lt://APP1016...`, saved in `reports/testmu-api/ids/app.txt` and `suite.txt`.

3. See the request first, then start it and wait for the result:

```bash
testmu-api/run.sh --tags "@smoke and not @Ignore" --dry-run      # prints the JSON, sends nothing
testmu-api/run.sh --tags "@smoke and not @Ignore" --wait
```

Expected output (the end):

```
status: passed
tests: 3  passed: 3  failed: 0  other: 0
  passed  Login valid   Pixel 8 14   RMAA-AND-...
```

If you started a build without `--wait`: `testmu-api/wait.sh <buildId>`.
With 2 devices the API makes **one build per device**; `--wait` waits for all of them.

Useful options: `--device "Pixel 8-14"` (repeat for more devices), `--feature features/login.feature`, `--name "^Login"`,
`--single true` (all scenarios in one runner call), `--class com.x.MyTest` (plain Espresso), `--no-cucumber`,
`--virtual --device "Pixel 10-16.0"` (a TestMu AI emulator in the format "Name-Version.0"; use a device from the emulator list, otherwise the API answers "no device found with these capabilities"), `--raw-body file.json` (send your own JSON). See `testmu-api/run.sh --help`.

4. Download the Cucumber reports (only after the build has ended):

```bash
testmu-api/report.sh --build <buildId>                    # JUnit XML + pass/fail list
testmu-api/report.sh --build <buildId> --assets           # ZIP with JSON, XML and HTML reports
testmu-api/report.sh --build <buildId> --list-tests       # test IDs
testmu-api/report.sh --build <buildId> --test-id <testId> # one test only
```

Reports are saved in `reports/testmu-api/`. Cucumber reports need `plugins` in the run (the default here is json, junit, html).

## 11. Way 4: HyperExecute

1. Download the CLI once (macOS; for Linux use `.../linux/hyperexecute`):

```bash
curl -L -o hyperexecute/hyperexecute https://downloads.lambdatest.com/hyperexecute/darwin/hyperexecute
chmod +x hyperexecute/hyperexecute
```

2. Set your login (section 5, step 5).
3. Run one of the templates:

```bash
hyperexecute/run.sh --template autosplit --concurrency 2 --tags "not @Ignore and not @fail"
hyperexecute/run.sh --template tag-shards --tags "not @Ignore"           # Cucumber only
hyperexecute/run.sh --template class-shards --test dist/espresso-plain-tests.apk --type espresso   # plain Espresso only
hyperexecute/run.sh --template tag-shards --dry-run                       # only print the YAML
```

- **autosplit**: HyperExecute splits all tests over `CONCURRENCY` parallel parts by itself.
- **tag shards** (Cucumber): you choose the parts. Each shard runs the scenarios that match the job `tags` **and** one of its own values.
- **class shards** (plain Espresso): each shard runs the test classes you list. A Cucumber suite allows only the `tags` strategy.

To change shards, copy a template, edit it, and run `hyperexecute/run.sh --yaml my-shards.yaml`.
Every template has `report: true` and `artifacts: true`. `run.sh` adds `--download-artifacts --download-report`.

`run.sh` copies only the YAML and the 2 APKs to a temp folder **outside** the repo and runs the CLI there,
so no other file of yours is uploaded.

Expected output (the end):

```
job_id: 8acf0ff6-...
shard_ids (task ids): HYPL-2425799-...
job_status: PASSED
```

**Where are the job ID and the shard ID?** In the CLI output, `Job ID: ...` is the job ID.
Each `Task id: HYPL-...` line is a **shard ID**. The shard *name* from the YAML (like `shard-outline`) does not work in the report API.
Both are also in `reports/hyperexecute/<time>/summary.txt`.

Cucumber reports per job or shard:

```bash
testmu-api/report.sh --job <jobId>                        # all shards, JUnit XML
testmu-api/report.sh --job <jobId> --shard <taskId>       # one shard
testmu-api/report.sh --job <jobId> --shard <taskId> --assets
```

## 12. Reports

| Report | Where | What it shows |
|---|---|---|
| Local summary (Way 1, 2) | `reports/local-*/<apk>_<time>_summary.txt` | total, passed, failed, names of failed tests |
| TestMu AI build summary (Way 3) | `reports/testmu-api/build_<id>_summary.txt` | every test with result and device |
| Cucumber report by API (Way 3, 4) | `reports/testmu-api/report_*.xml` / `.zip` | JUnit XML; the ZIP has JSON, XML and HTML per test |
| HyperExecute report and artifacts (Way 4) | `reports/hyperexecute/<time>/` | what the CLI downloads with `report: true` and `--download-report` / `--download-artifacts` |

Cucumber reports are made only when the run has `plugins` (json, junit, html). They are available
**through the API only** (`report.sh`). The TestMu AI dashboard does not show them yet.

## 13. Regression

### The 8 demo scenarios

| # | Feature file | Scenario | Tags | Expected |
|---|---|---|---|---|
| 1 | login.feature | Login valid | @smoke @HH @FI | Pass |
| 2 | login.feature | Login invalid | @smoke @HH @SE | Pass |
| 3 | checkout.feature | Checkout item | @smoke @FI | Pass |
| 4 | checkout.feature | Ignored item | @smoke @HH @FI @Ignore | Pass (only a tag; it still runs) |
| 5 | outline.feature | Add numbers, row 1 (1 + 2 = 3) | @outline | Pass |
| 6 | outline.feature | Add numbers, row 2 (5 + 7 = 12) | @outline | Pass |
| 7 | outline.feature | Add numbers, row 3 (10 + -4 = 6) | @outline | Pass |
| 8 | fail.feature | Intentional failure | @fail | **Fail** |

Total: 8 tests, 7 pass, 1 fail. A Scenario Outline counts as one test per Examples row.

**Why "Intentional failure" must fail:** it proves that failures are really reported. If all 8 came back green,
we could not tell "everything works" from "failures are hidden". It logs in correctly, then looks for the text
"This text never appears". So it fails on its own check (`fail.feature:8`), not because of a crash.
If it ever passes, or fails for another reason, something is wrong.

**The test count matters more than a green build.** A build can be green while it ran 0 tests, or 3 of 8.
Always compare the number of tests, their names and their results.

### Groups of checks (all in `results.csv`)

- **L. Local**: the 4 ways' local part (emulator, phone) and the extra suites.
- **S. Smoke**: a short first run on TestMu AI.
- **A. Filters (REST API)**: tags, name, features, singleRunnerInvocation, two devices, emulator. On 4.x and 7.x.
- **B. HyperExecute**: autosplit, tag shards, the `--` tag separator. On 4.x and 7.x.
- **C. Reports**: XML counts, ZIP, per test, per shard, 401 / 403 / 404.
- **D. Wrong input**: bad plugins, bad tags, wrong suite type. These must fail with a clear error.
- **E. Old features**: plain Espresso without Cucumber, class filters, class shards.
- **F. Known risks**: custom runner with its own tag filter, duplicate scenario names, commas in names.

Status values: **Pass** (matches, with proof), **Fail** (does not match, also after 1 rerun), **Known issue**
(a known limit, not a new bug), **Info** (result recorded, no fixed expectation), **Blocked** (could not run),
**Not tested** (not done). Blocked and Not tested are never a Pass.

### Run it again

1. `scripts/build.sh --extra` (also builds the extra APKs for F1-F3).
2. Run the local checks: rows `L..` in `results.csv` show the exact commands.
3. Upload: `testmu-api/upload.sh dist/<apk> <label>` for each APK you need.
4. For each row in `results.csv`, run the command in the `Input` column (and `Notes`, which has the exact
   command for HyperExecute rows), compare with `Expected`, and write `Actual`, `Status`, the build or job ID
   and the proof file. The HyperExecute YAML files used are in `hyperexecute/regression/`.
   Compare the number of tests, their names and results, not only the build status.
5. Make the report: `python3 scripts/make-report.py`.

Latest report: [reports/regression/REPORT.md](reports/regression/REPORT.md) (also as `REPORT.html`, opens in any browser).

## 14. Common problems we really faced

| Problem | What you see | Fix |
|---|---|---|
| SDK Platform 35 missing | `Failed to find target with hash string 'android-35'` | Android Studio > Settings > Android SDK > SDK Platforms > tick Android 15.0 (API 35) > Apply |
| Gradle can't find the SDK | `SDK location not found` | `cp demo/local.properties.example demo/local.properties` and set `sdk.dir` |
| No emulator running | `No emulator connected` | Android Studio > Device Manager > start one; check `adb devices` |
| cucumber-android 4.x and spaces in tags (local only) | `Not a file or directory: /Ignore` | use `"@smoke--~@Ignore"` on local 4.x runs |
| cucumber-android 4.x and two scenarios with the same name | `Duplicate scenario name 'Same name' in feature ...` | give each scenario its own name |
| A loop in zsh passes 2 words as one file name | `file not found: 'dist/app-debug app.apk'` | run each command on its own line |
| Upload answer has no `app_url` | the id is in `app_id` | `upload.sh` reads both |
| Waiting for a build shows `unknown` | a typo in the build ID | copy the build ID from the `run.sh` output |
| Shard report gives 404 | shard name like `smoke-hh-fi` used | use the `Task id: HYPL-...` value as the shard ID |
| Many builds started at once got mixed options | request files had the same name (same second) | fixed: `run.sh` uses unique file names |
| Only one device's tests are shown | 2 devices = 2 builds | fixed: `--wait` waits for every build ID |
| A build ends with `error` and 0 tests, no reason | neither the API nor the dashboard shows the reason (known bug) | check that the tags match a scenario, the tag expression is valid, and no scenario name has a comma or # (or use `--single`) |
| A cucumber-android 4.x suite on HyperExecute: `Cause: java.lang.Exception:` with no text | the 4.x message starts with a line break | run it locally to see the real cause (for us: duplicate scenario names) |
| Custom runner adds `~@Ignore`, but @Ignore tests still run on TestMu AI | the runner's own filter is not applied there | put `not @Ignore` in `tags` instead |
| The CLI uploads a `git.diff` | when run inside a Git folder | `hyperexecute/run.sh` runs it in a temp folder outside the repo |
| Exit code 1 on the demo | 1 test failed | normal: "Intentional failure" fails on purpose |

### Simple word list

- **APK**: the install file of an Android app. A *test APK* holds the tests and drives the app APK.
- **Espresso**: Google's tool that taps and types in an Android app during a test and checks the screen.
- **Cucumber**: a tool to write tests as plain sentences (Given / When / Then) in `.feature` files.
- **Scenario**: one test in a feature file. A *Scenario Outline* runs once per row of example data.
- **Tag**: a label like `@smoke` on a scenario, used to choose which tests run.
- **Runner**: the class that starts the tests on the phone (for example `CucumberAndroidJUnitRunner`).
- **Emulator**: a virtual Android phone on your computer.
- **Shard**: one part of a test run, when the tests are split so the parts run at the same time.
- **Build / Job**: one run on TestMu AI. A HyperExecute run is called a job.
- **Regression**: running the tests again after a change, to check that what worked before still works.

## Current status

Full regression on 2026-12-07: **Go with known issues**. See [reports/regression/REPORT.md](reports/regression/REPORT.md)
(or `REPORT.html`) and `results.csv`.

| Part | Status |
|---|---|
| Way 1, local emulator | Tested: demo cucumber 4.x and 7.x 8 tests (7 pass, 1 fail on purpose), plain Espresso 4 pass; README tested from a fresh clone |
| Way 2, physical phone | Not tested (no phone connected) |
| Way 3, TestMu AI REST API | Tested: all filter checks pass on 4.x and 7.x on real devices; emulator Pixel 10, Android 16 ("Pixel 10-16.0") passes on 4.x and 7.x |
| Way 4, HyperExecute | Tested: autosplit, tag shards, class shards and reports pass |
| Counts (119 checks) | 105 Pass, 4 Fail, 4 Known issue, 3 Info, 0 Blocked, 3 Not tested |
| The 4 Fails | F06: a tag filter added inside a custom runner is ignored on TestMu AI (workaround: put `not @Ignore` in the tags). D12, D14, F10: a build that ends in `error` shows no reason in the API or the dashboard |
