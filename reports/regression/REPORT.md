# Regression report: Espresso Cucumber on TestMu AI

Made from `results.csv` by `scripts/make-report.py`. Raw proof is in `evidence/regression/` (local only, not in Git).

## Verdict

**Go with known issues.** No A, B, E or report-count check failed. Product bugs with a workaround: F06; Known issues: L12, L16, F08-4x, F09-4x; Blocked: D12, D14, F02, F10. Emulators are not verified.

## Summary counts

| Group | Pass | Fail | Known issue | Info | Blocked | Not tested | Total |
|---|---|---|---|---|---|---|---|
| L. Local runs (emulator, phone, extra suites, README test) | 17 | 0 | 2 | 0 | 0 | 1 | 20 |
| S. Smoke on TestMu AI | 6 | 0 | 0 | 0 | 0 | 0 | 6 |
| A. Filters, REST API | 34 | 0 | 0 | 0 | 0 | 2 | 36 |
| B. HyperExecute | 10 | 0 | 0 | 1 | 0 | 0 | 11 |
| C. Reports | 11 | 0 | 0 | 0 | 0 | 0 | 11 |
| D. Wrong input | 13 | 0 | 0 | 0 | 2 | 0 | 15 |
| E. Old features | 5 | 0 | 0 | 2 | 0 | 0 | 7 |
| F. Known risks | 6 | 1 | 2 | 0 | 2 | 2 | 13 |
| **All** | **102** | **1** | **4** | **3** | **4** | **5** | **119** |

## Scope

| Item | Value |
|---|---|
| Date | 2026-12-07 |
| cucumber-android | 4.10.0 and 7.18.1 (CucumberAndroidJUnitRunner) |
| Espresso | espresso-core 3.7.0, androidx.test runner 1.7.0 |
| TestMu AI real devices | Pixel 8, Android 14 (default); Galaxy S23, Android 13 (A17, S5) |
| Local | Android emulator, Android 17 (API 37), arm64; no physical phone |
| HyperExecute CLI | 0.2.373 (macOS) |
| Ways tested | 1 local emulator, 3 REST API, 4 HyperExecute. Way 2 (phone) not tested |
| TestMu AI emulators | Not run: the requested devices were not in the emulator list (A18) |

## Bugs

- **A tag filter set inside a custom runner is ignored on TestMu AI (F06).** A cucumber-android 4.x runner that adds "~@Ignore" itself gives 3 tests locally but 4 on TestMu AI ("Ignored item" also runs), on the REST API (builds 32827679, 32827945) and on HyperExecute (job f12a985c). The device log shows that TestMu AI starts each scenario by name (cucumberAndroidTestClass=Checkout#Ignored item), so the runner's tags=@smoke--~@Ignore has no effect. Workaround: put "not @Ignore" in the request tags (F07 = 3).
- **Build errors give no reason through the API.** REST builds that end with status error (D12, D14, F10) show no remark in the builds, sessions or report APIs. The report API only says "no tests found for this build". The documented messages ("No tests found", "Cucumber could not start", the comma/hash message) cannot be read without the dashboard.
- **HyperExecute hides the real cause for cucumber-android 4.x.** F09-4x: the CLI says "Cucumber could not start ... Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception:" with an empty cause. The real cause is "Duplicate scenario name 'Same name' in feature 'Duplicate names'" (seen locally). The 4.x message starts with a line break, so it is cut off, and the hint points to the wrong thing.
- **HyperExecute job error with an empty remark.** B07-7x: a 4.x-style shard value ("@smoke--@HH--@FI") on a 7.x suite ends with "Job error!", Status ERROR and an empty Remark, so the user gets no reason.

## Known issues

- **cucumber-android 4.x does not allow duplicate scenario names (F08-4x, F09-4x, L16).** 4.x stops before any test runs. 7.x runs both scenarios ("Same name 1", "Same name 2").
- **cucumber-android 4.x on local adb runs: no spaces in tags (L12).** "@smoke and not @Ignore" fails locally with "Not a file or directory: /Ignore". Use "@smoke--~@Ignore". Not a TestMu AI problem: the same tags work there (S1, A03-4x).

## Docs gaps

Checked on 2026-12-07 against https://www.testmuai.com/support/docs/espresso-cucumber/

- **Which value is the shard ID.** The page says --verbose prints "the job ID and the shard IDs". It does not say that the shard ID is the "Task id: HYPL-..." value. The shard name from the YAML gives 404.
- **app_id or app_url.** The page says each upload returns an app_url. The real response has app_id (and no app_url).
- **The "--" separator.** Not mentioned. On 4.x "@smoke--@HH--@FI" works as AND (B07-4x = 1 test). On 7.x the job errors (B07-7x).
- **Duplicate scenario names.** Not mentioned. 4.x refuses them, 7.x runs them as "Same name 1" and "Same name 2".
- **Runner-level @Ignore.** Not mentioned. The page says custom runners are supported, but a tag filter added by the runner is not applied (F06).
- **How to select an emulator.** The Espresso Cucumber page lists "Virtual devices (Android emulators) | Yes" but shows no request. Add a working emulator request, explain where to find the available emulator names and the format ("Name-Version.0"), and replace the Getting Started example "Pixel 6-12.0", which returned "no device found". Say that "no device found with these capabilities" means the requested device is not available (A18).
- **One build per device.** Not mentioned. A REST request with 2 devices returns 2 build IDs, one per device (A17).
- **HTTP 200 for some rejected requests.** Some rejected build requests return HTTP 200 with status "Failed" and an empty buildId: a wrong test suite type (D04) and a device that is not available (A18). Other input errors return HTTP 400 (D05). Tell users to check status and buildId, not only the HTTP code.

## Not tested and blocked

| ID | Status | Why |
|---|---|---|
| L09 | Not tested | Script checked without a phone: it says no phone is connected and refuses emulator serials |
| A18-4x | Not tested | Requested devices were not in the emulator list. No run on an available emulator yet. Earlier request with "Pixel 8-14.0": HTTP 200, status Failed, "no device found with these capabilities. Please Try again" (correct response for a device that is not available). |
| A18-7x | Not tested | Requested devices were not in the emulator list. No run on an available emulator yet. Earlier requests with "Pixel 8-14.0" and "Pixel 6-12.0" (2026-12-07 20:39 and 20:40 IST, and 21:38 IST): HTTP 200, status Failed, "no device found with these capabilities. Please Try again" (correct response for a device that is not available). |
| D12 | Blocked | The remark text is not returned by the builds, sessions or report APIs; report API says: no tests found for this build. Message needs a dashboard check |
| D14 | Blocked | The remark text is not returned by the builds, sessions or report APIs; report API says: no tests found for this build. Message needs a dashboard check |
| F01 | Not tested | Needs a test APK with espresso-core older than 3.7.0 on Android 17 |
| F02 | Blocked | Same run as F10 (F3 APK, comma in name). Build error confirmed; the remark text is not returned by any API, so the message needs a dashboard check |
| F05 | Not tested | Needs a manual look at the dashboard |
| F10 | Blocked | The remark text is not returned by the builds, sessions or report APIs; report API says: no tests found for this build. Message needs a dashboard check. F11 (singleRunnerInvocation true) passes, which fits the documented reason |

## Notes about this run

- Batch A1 was run twice. In the first try, 12 builds started in the same second and our run.sh wrote their request files to the same name, so some builds got another check's options. Those results were thrown away (kept in evidence/regression/invalid-batch-A1/). run.sh now uses unique file names, and every result was checked against the build name on TestMu AI.
- D02 first used the input "0000000" and got HTTP 400 "build_id must be a positive number" (correct, because 0 is not a valid ID). The input was corrected to an unknown positive build ID (99999999): HTTP 404, as expected.
- Jira drafts with logs for 3 bugs and 1 docs task are kept locally in evidence/jira/ (not in Git).
- With 2 devices the REST API makes one build per device (A17). run.sh --wait now waits for all of them.

## Local runs

| ID | Check | Expected | Actual | Status |
|---|---|---|---|---|
| L01 | scripts/build.sh | 4 APKs built: app, cucumber4, cucumber7, espresso-plain; features in assets/features/ | 4 APKs built; 4 feature files in both Cucumber APKs; runners correct | Pass |
| L02 | scripts/run-local.sh cucumber4 (emulator-5554, Android 17) | 8 tests: 7 pass, 1 fail (Intentional failure) | 8 tests: 7 pass, 1 fail (Intentional failure) | Pass |
| L03 | scripts/run-local.sh cucumber7 (emulator-5554, Android 17) | 8 tests: 7 pass, 1 fail (Intentional failure) | 8 tests: 7 pass, 1 fail (Intentional failure) | Pass |
| L04 | scripts/run-local.sh espresso (emulator-5554, Android 17) | 4 tests, all pass | 4 tests, all pass | Pass |
| L05 | Check failure reason of Intentional failure (4.x and 7.x) | Own assertion fails; no crash; no undefined step | AssertionFailedWithCauseError: expected "This text never appears" got "Welcome, demo"; 0 crash/undefined markers | Pass |
| L06 | local-emulator/run.sh --test dist/cucumber4-tests.apk (new structure, emulator-5554, Android 17 (API 37)) | 8 tests: 7 pass, 1 fail (Intentional failure); exit code 1 | 8 tests: 7 passed, 1 failed (Intentional failure, assertion); exit code 1 | Pass |
| L07 | local-emulator/run.sh --test dist/cucumber7-tests.apk (new structure, emulator-5554, Android 17 (API 37)) | 8 tests: 7 pass, 1 fail (Intentional failure); exit code 1 | 8 tests: 7 passed, 1 failed (Intentional failure, assertion); exit code 1 | Pass |
| L08 | local-emulator/run.sh --test dist/espresso-plain-tests.apk (new structure, emulator-5554, Android 17 (API 37)) | 4 tests, 4 pass; exit code 0 | 4 tests, 4 passed; exit code 0 | Pass |
| L09 | local-device/run.sh, all 3 suites on a physical phone | Same counts as L06-L08 | No physical phone connected (adb devices shows only emulator-5554) | Not tested |
| L10 | local-emulator/run.sh cucumber7 --tags "@smoke and not @Ignore" | 3 tests, 3 pass | 3 tests, 3 passed (Checkout item, Login valid, Login invalid) | Pass |
| L11 | local-emulator/run.sh espresso --class com.example.regdemo.espresso.LoginEspressoTest | 2 tests (LoginEspressoTest only), 2 pass | 2 tests, 2 passed, both LoginEspressoTest | Pass |
| L12 | local-emulator/run.sh cucumber4 --tags "@smoke and not @Ignore" | 3 tests, 3 pass | 0 tests ran; initializationError: java.lang.IllegalArgumentException: Not a file or directory: /Ignore | Known issue |
| L13 | local-emulator/run.sh cucumber4 --tags "@smoke--~@Ignore" | 3 tests, 3 pass | 3 tests, 3 passed | Pass |
| L14 | Local scripts with wrong input: --serial of a missing device; local-device/run.sh with no phone; app APK as --test; --tags with a plain Espresso APK; --class with a Cucumber APK | Clear error each time, nothing run | Clear error each time. First try: --tags with the Espresso APK was ignored (4 tests ran), because the type came from config. Fixed: the script now reads the type from the APK; rerun gives a clear error | Pass |
| L15 | local-emulator/run.sh --test dist/extra-f1-cucumber4-runner.apk --tags "@smoke" (F1 local) | 3 tests (runner adds ~@Ignore): Login valid, Login invalid, Checkout item; all pass | 3 tests, 3 passed: Checkout item, Login valid, Login invalid. Also "@smoke--@HH" = 2 (Login valid, Login invalid) | Pass |
| L16 | local-emulator/run.sh --test dist/extra-f2-dup-cucumber4.apk --tags "@dup" (F2 4.x local) | 2 tests, 2 pass | 0 tests ran; initializationError: java.lang.Exception: Duplicate scenario name 'Same name' in feature 'Duplicate names' (CucumberJUnitRunner.throwErrorIfDuplicateScenarios) | Known issue |
| L17 | local-emulator/run.sh --test dist/extra-f2-dup-cucumber7.apk --tags "@dup" (F2 7.x local) | 2 tests, 2 pass | 2 tests, 2 passed: "Same name 1", "Same name 2" | Pass |
| L18 | local-emulator/run.sh --test dist/extra-f3-comma-cucumber7.apk --tags "@comma" (F3 local) | 1 test, 1 pass | 1 test, 1 passed: "Login valid, with comma" | Pass |
| L19 | README test: fresh git clone in a temp folder; follow sections 5, 6 and 8 for the demo, and section 7 with a separate Android project built with assembleDebug + assembleDebugAndroidTest | Every step works as written; demo 8 tests (7 pass, 1 fail, exit 1); "not @fail" 7 pass (exit 0); own APKs run with package and runner read from the APK; APKs and config.env not shown by git status | All steps worked. Demo: 8/7/1, exit 1; "not @fail": 7 pass, exit 0; 4.x "@smoke--~@Ignore": 3; class filter: 2. Own APKs (com.example.regdemo.test, AndroidJUnitRunner): 4 pass. Way 3 and 4 dry-runs OK. git status clean | Pass |
| L20 | hyperexecute/run.sh: CLI runs in a temp folder outside the repo (no Git) | Job runs; no git.diff uploaded; no Git error | Temp folder /var/folders/.../hyperexecute-run.XXXX (outside the repo); CLI uploaded only the YAML and a mask YAML, no git.diff; no Git error | Pass |

## Results by group

### S. Smoke on TestMu AI

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| S1 | REST build, cucumber4 suite, tags="@smoke and not @Ignore", plugins json,junit,html, Pixel 8-14 | 3 tests, 3 pass | 3 tests, 3 passed: Login valid, Login invalid, Checkout item | Pass | 32823187 |
| S2 | REST build, cucumber7 suite, tags="@smoke and not @Ignore", plugins json,junit,html, Pixel 8-14 | 3 tests, 3 pass | 3 tests, 3 passed: Login valid, Login invalid, Checkout item | Pass | 32823241 |
| S3 | REST build, espresso-plain suite, --no-cucumber, Pixel 8-14 | 4 tests, 4 pass | 4 tests, 4 passed | Pass | 32824131 |
| S4 | For S1 and S2: build JUnit XML, build ZIP, one-test report | HTTP 200; build XML has 3 testcases with correct names; ZIP has json, xml, html | All HTTP 200; both build XMLs: 3 testcases (Checkout item, Login invalid, Login valid), all pass; both ZIPs: json, xml, html for 3 tests; one-test XML: 1 testcase | Pass | 32823187; 32823241 |
| S5 | HyperExecute job, cucumber7 suite, YAML tags "not @Ignore", shard smoke-hh-fi = "@smoke and @HH and @FI", devices Pixel 8-14 / Galaxy S23-13 (any) | 1 test: Login valid, pass | 1 test: Login valid, passed. Job PASSED | Pass | 8acf0ff6-a0c8-48da-b1c8-2dd201af11de; shard HYPL-2425799-1796653181534484543FXL |
| S6 | Job report and shard report (XML and ZIP) for S5 | HTTP 200; 1 testcase in each XML | Job XML: HTTP 200, 1 testcase. Shard XML (shard=task ID): HTTP 200, 1 testcase. Both ZIPs: HTTP 200 with json, xml, html | Pass | 8acf0ff6-a0c8-48da-b1c8-2dd201af11de; shard HYPL-2425799-1796653181534484543FXL |

### A. Filters, REST API

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| A01-4x | REST build, cucumber4 suite, no cucumber filter (plugins only) | 8 tests: 7 pass, 1 fail (Intentional failure) | 8 tests: Add numbers passed x3; Checkout item passed; Ignored item passed; Intentional failure failed; Login invalid passed; Login valid passed ({'Pixel 8 14': 8}); build status failed | Pass | 32827243 |
| A02-4x | REST build, cucumber4 suite, tags="@smoke" | 4 tests: Login valid, Login invalid, Checkout item, Ignored item; all pass | 4 tests: Checkout item passed; Ignored item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 4}); build status passed | Pass | 32827255 |
| A03-4x | REST build, cucumber4 suite, tags="@smoke and not @Ignore" | 3 tests: Login valid, Login invalid, Checkout item; all pass | 3 tests: Login valid, Login invalid, Checkout item; all passed (Pixel 8, Android 14) | Pass | 32823187 |
| A04-4x | REST build, cucumber4 suite, tags="@HH and @FI" | 2 tests: Login valid, Ignored item; all pass | 2 tests: Ignored item passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827257 |
| A05-4x | REST build, cucumber4 suite, tags="@SE" | 1 test: Login invalid; pass | 1 tests: Login invalid passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827259 |
| A06-4x | REST build, cucumber4 suite, tags="@outline" | 3 tests (one per Examples row); all pass | 3 tests: Add numbers passed x3 ({'Pixel 8 14': 3}); build status passed | Pass | 32827241 |
| A07-4x | REST build, cucumber4 suite, tags="@fail" | 1 test: Intentional failure; fails | 1 tests: Intentional failure failed ({'Pixel 8 14': 1}); build status failed | Pass | 32827247 |
| A08-4x | REST build, cucumber4 suite, features=["features/login.feature"] | 2 tests: Login valid, Login invalid; all pass | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827403 |
| A09-4x | REST build, cucumber4 suite, features=["features/checkout.feature:4"] | 1 test: Checkout item; pass | 1 tests: Checkout item passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827411 |
| A10-4x | REST build, cucumber4 suite, name="^Login" | 2 tests: Login valid, Login invalid; all pass | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827413 |
| A11-4x | REST build, cucumber4 suite, tags="@smoke" + features=["features/login.feature"] | 2 tests (filters are AND-ed): Login valid, Login invalid | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827409 |
| A12-4x | REST build, cucumber4 suite, singleRunnerInvocation=true, no filter | 8 tests: 7 pass, 1 fail; still one test per scenario | 8 tests: Add numbers passed x3; Checkout item passed; Ignored item passed; Intentional failure failed; Login invalid passed; Login valid passed ({'Pixel 8 14': 8}); build status failed | Pass | 32827405 |
| A01-7x | REST build, cucumber7 suite, no cucumber filter (plugins only) | 8 tests: 7 pass, 1 fail (Intentional failure) | 8 tests: Add numbers passed x3; Checkout item passed; Ignored item passed; Intentional failure failed; Login invalid passed; Login valid passed ({'Pixel 8 14': 8}); build status failed | Pass | 32827261 |
| A02-7x | REST build, cucumber7 suite, tags="@smoke" | 4 tests: Login valid, Login invalid, Checkout item, Ignored item; all pass | 4 tests: Checkout item passed; Ignored item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 4}); build status passed | Pass | 32827251 |
| A03-7x | REST build, cucumber7 suite, tags="@smoke and not @Ignore" | 3 tests: Login valid, Login invalid, Checkout item; all pass | 3 tests: Login valid, Login invalid, Checkout item; all passed (Pixel 8, Android 14) | Pass | 32823241 |
| A04-7x | REST build, cucumber7 suite, tags="@HH and @FI" | 2 tests: Login valid, Ignored item; all pass | 2 tests: Ignored item passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827249 |
| A05-7x | REST build, cucumber7 suite, tags="@SE" | 1 test: Login invalid; pass | 1 tests: Login invalid passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827263 |
| A06-7x | REST build, cucumber7 suite, tags="@outline" | 3 tests (one per Examples row); all pass | 3 tests: Add numbers passed x3 ({'Pixel 8 14': 3}); build status passed | Pass | 32827253 |
| A07-7x | REST build, cucumber7 suite, tags="@fail" | 1 test: Intentional failure; fails | 1 tests: Intentional failure failed ({'Pixel 8 14': 1}); build status failed | Pass | 32827265 |
| A08-7x | REST build, cucumber7 suite, features=["features/login.feature"] | 2 tests: Login valid, Login invalid; all pass | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827407 |
| A09-7x | REST build, cucumber7 suite, features=["features/checkout.feature:4"] | 1 test: Checkout item; pass | 1 tests: Checkout item passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827421 |
| A10-7x | REST build, cucumber7 suite, name="^Login" | 2 tests: Login valid, Login invalid; all pass | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827419 |
| A11-7x | REST build, cucumber7 suite, tags="@smoke" + features=["features/login.feature"] | 2 tests (filters are AND-ed): Login valid, Login invalid | 2 tests: Login invalid passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827423 |
| A12-7x | REST build, cucumber7 suite, singleRunnerInvocation=true, no filter | 8 tests: 7 pass, 1 fail; still one test per scenario | 8 tests: Add numbers passed x3; Checkout item passed; Ignored item passed; Intentional failure failed; Login invalid passed; Login valid passed ({'Pixel 8 14': 8}); build status failed | Pass | 32827417 |
| A13-4x | REST build, cucumber4 suite, tags="@smoke and @HH and @FI" | 2 tests: Login valid, Ignored item; all pass | 2 tests: Ignored item passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827597 |
| A14-4x | REST build, cucumber4 suite, tags="@HH or @FI" | 4 tests: Login valid, Login invalid, Checkout item, Ignored item; all pass | 4 tests: Checkout item passed; Ignored item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 4}); build status passed | Pass | 32827599 |
| A15-4x | REST build, cucumber4 suite, name="^Login" + tags="@SE" | 1 test: Login invalid; pass | 1 tests: Login invalid passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827595 |
| A16-4x | REST build, cucumber4 suite, tags="@smoke and not @Ignore", singleRunnerInvocation=true | 3 tests: Login valid, Login invalid, Checkout item; all pass | 3 tests: Checkout item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 3}); build status passed | Pass | 32827609 |
| A17-4x | REST build, cucumber4 suite, tags="@smoke and not @Ignore", devices Pixel 8-14 + Galaxy S23-13 | 3 tests per device (6 in total); all pass | 6 tests: 3 per device (Login valid, Login invalid, Checkout item), all passed; the API made one build per device, both named reg-A17-4x | Pass | 32827605 (Pixel 8-14); 32827613 (Galaxy S23-13) |
| A18-4x | REST build, cucumber4 suite, tags="@smoke and not @Ignore", TestMu AI emulator (isVirtualDevice=true, documented method) | 3 tests: Login valid, Login invalid, Checkout item; all pass | HTTP 200, status Failed, no build: "no device found with these capabilities. Please Try again" (device "Pixel 8-14.0", isVirtualDevice true) | Not tested | none |
| A13-7x | REST build, cucumber7 suite, tags="@smoke and @HH and @FI" | 2 tests: Login valid, Ignored item; all pass | 2 tests: Ignored item passed; Login valid passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827607 |
| A14-7x | REST build, cucumber7 suite, tags="@HH or @FI" | 4 tests: Login valid, Login invalid, Checkout item, Ignored item; all pass | 4 tests: Checkout item passed; Ignored item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 4}); build status passed | Pass | 32827611 |
| A15-7x | REST build, cucumber7 suite, name="^Login" + tags="@SE" | 1 test: Login invalid; pass | 1 tests: Login invalid passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827603 |
| A16-7x | REST build, cucumber7 suite, tags="@smoke and not @Ignore", singleRunnerInvocation=true | 3 tests: Login valid, Login invalid, Checkout item; all pass | 3 tests: Checkout item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 3}); build status passed | Pass | 32827615 |
| A17-7x | REST build, cucumber7 suite, tags="@smoke and not @Ignore", devices Pixel 8-14 + Galaxy S23-13 | 3 tests per device (6 in total); all pass | 6 tests: 3 per device (Login valid, Login invalid, Checkout item), all passed; the API made one build per device, both named reg-A17-7x | Pass | 32827601 (Pixel 8-14); 32827617 (Galaxy S23-13) |
| A18-7x | REST build, cucumber7 suite, tags="@smoke and not @Ignore", TestMu AI emulator (isVirtualDevice=true, documented method) | 3 tests: Login valid, Login invalid, Checkout item; all pass | HTTP 200, status Failed, no build: "no device found with these capabilities. Please Try again" with "Pixel 8-14.0"; rerun with the docs example "Pixel 6-12.0": same | Not tested | none |

### B. HyperExecute

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| B01 | HyperExecute job, cucumber7 suite, cucumberOptions tags="not @fail" | 7 tests, all pass | Job PASSED, 2 autosplit shards, 7 tests (Login valid, Login invalid, Checkout item, Ignored item, Add numbers 1-3), all passed | Pass | 9f6d9a43-0a02-43f9-b62b-9e3098d7b8ab |
| B02 | HyperExecute job, shards strategy=tags: smoke ["@smoke"], fail ["@fail"] | shard smoke: 4 pass; shard fail: 1 fail | shard smoke (HYPL-...235647BPO): 4 passed (Login valid, Login invalid, Checkout item, Ignored item); shard fail (HYPL-...983452LYO): 1 failed (Intentional failure). Job failed: "Failed tasks found", as expected | Pass | 7900af49-0f2a-473d-9bb0-e1d33d5a9926 |
| B03 | HyperExecute job, cucumber4 suite, no filter | 8 tests: 7 pass, 1 fail | 8 tests over 2 autosplit shards: 7 passed, Intentional failure failed. Job failed: "Failed tasks found", as expected | Pass | 2444da81-d22f-4576-b1ed-7f4899ddf168 |
| B04-4x | HyperExecute job, cucumber4, autosplit true, concurrency 2, tags "not @Ignore and not @fail" | 6 tests, all pass, none missing or repeated | Job PASSED, 2 shards x 3 tests = 6: Login valid, Login invalid, Checkout item, Add numbers 1, 2, 3; each once, all passed | Pass | a274d073-a72a-4381-afb6-2e100e1964a8 |
| B05-4x | HyperExecute job, cucumber4, autosplit false, concurrency 2, job tags "not @Ignore", shard one ["@HH", "@SE"], shard two ["@outline"] | shard one: 2 tests (Login valid, Login invalid); shard two: 3 tests (outline rows); total 5, all pass | Job PASSED. shard one (HYPL-...971132VHP): 2 tests, Login valid + Login invalid; shard two (HYPL-...092547YAT): 3 tests, Add numbers 1-3; total 5, all passed (Pixel 8, Android 14) | Pass | dc5e7f64-50da-439b-800a-d4347a623dee |
| B06-4x | HyperExecute job, cucumber4, job tags "not @Ignore", shard ["@smoke and @HH and @FI"] | 1 test: Login valid, pass | Job PASSED, 1 shard, 1 test: Login valid, passed | Pass | 24854bca-3f4f-41a7-8f8f-a8c46ace5d5d |
| B07-4x | HyperExecute job, cucumber4, job tags "not @Ignore", shard ["@smoke--@HH--@FI"] | 1 test: Login valid, pass | Job PASSED, 1 shard, 1 test: Login valid, passed | Pass | 7a22d059-d63e-4597-9724-e93a6a174602 |
| B04-7x | HyperExecute job, cucumber7, autosplit true, concurrency 2, tags "not @Ignore and not @fail" | 6 tests, all pass, none missing or repeated | Job PASSED, 2 shards x 3 tests = 6: Login valid, Login invalid, Checkout item, Add numbers 1, 2, 3; each once, all passed | Pass | 3e07aabb-2012-4e7e-9be2-14765eb8c8c2 |
| B05-7x | HyperExecute job, cucumber7, autosplit false, concurrency 2, job tags "not @Ignore", shard one ["@HH", "@SE"], shard two ["@outline"] | shard one: 2 tests (Login valid, Login invalid); shard two: 3 tests (outline rows); total 5, all pass | Job PASSED. shard one (HYPL-...503413XRD): 2 tests, Login valid + Login invalid; shard two (HYPL-...227424LPD): 3 tests, Add numbers 1-3; total 5, all passed (Pixel 8, Android 14) | Pass | 3f1c012e-a5a0-4f32-84fc-d8823fe3bf07 |
| B06-7x | HyperExecute job, cucumber7, job tags "not @Ignore", shard ["@smoke and @HH and @FI"] | 1 test: Login valid, pass | 1 test: Login valid, passed (smoke S5; same version and options) | Pass | 8acf0ff6-a0c8-48da-b1c8-2dd201af11de |
| B07-7x | HyperExecute job, cucumber7, job tags "not @Ignore", shard ["@smoke--@HH--@FI"] | Info: record what happens | Job ERROR: "ERR::JOB::STS Job error!", Status: ERROR, Remark empty, 0 tasks; job report API 404 "no tests found for this build" | Info | 98a96990-7025-4040-be45-cd5130d9a14b; shard HYPL-2425799-1796656424554735093DBA |

### C. Reports

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| C01 | scripts/report.sh --build <id> (after A01) | JUnit XML: tests=8 failures=1 | HTTP 200; JUnit XML tests=8 passed=7 failed=1 (4.x and 7.x) | Pass | 32827243; 32827261 |
| C02 | scripts/report.sh --build <id> --assets | ZIP with reports/json, reports/xml, reports/html per test | HTTP 200; ZIP has reports/json, reports/xml, reports/html for each of the 3 tests (both builds) | Pass | 32823187; 32823241 |
| C03 | scripts/report.sh --build <id> --test-id <id> | JUnit XML for one test only | HTTP 200; XML has 1 testcase: Login valid (both builds) | Pass | 32823187; 32823241 |
| C04 | scripts/report.sh --job <id> [--assets] | Job-level XML / ZIP | HTTP 200; job XML tests=1 (Login valid, pass); job ZIP has json, xml, html | Pass | 8acf0ff6-a0c8-48da-b1c8-2dd201af11de |
| C05 | scripts/report.sh --job <id> --shard <id> | Report for one shard only | HTTP 200 with shard=HYPL-2425799-1796653181534484543FXL: XML 1 testcase, ZIP has json, xml, html. HTTP 404 with shard=smoke-hh-fi | Pass | 8acf0ff6-a0c8-48da-b1c8-2dd201af11de; shard HYPL-2425799-1796653181534484543FXL |
| C06 | Report for a build started with --plugins "" (no plugins) | HTTP 404 | HTTP 404: No Cucumber report found. Check that cucumberOptions.plugins is set and the run ended normally | Pass | 32827079 |
| C07 | Report while the build is still running | HTTP 403 | HTTP 403 right after the build started | Pass | 32827079 |
| C08 | Job XML and per-shard XML of B04, B05 (testmu-api/report.sh --job / --shard) | Counts match B: B04 6; B05 job 5, shard one 2, shard two 3 | All HTTP 200. B04-4x: job 6, shards 3 + 3. B04-7x: job 6, shards 3 + 3. B05-4x: job 5, shard one 2, shard two 3. B05-7x: the same | Pass | a274d073-a72a-4381-afb6-2e100e1964a8; 3e07aabb-2012-4e7e-9be2-14765eb8c8c2; dc5e7f64-50da-439b-800a-d4347a623dee; 3f1c012e-a5a0-4f32-84fc-d8823fe3bf07 |
| C09 | HyperExecute report and artifacts of the two-shard job (report: true, artifacts: true, --download-report --download-artifacts) | Files download and open. If the report shows counts: total 5. No counts = Info | Downloaded and opened: reports/<jobId>/report.xml (HyperExecute report: 2 testsuites with shard_id, device, 5 testcases, all passed) and artifacts/<testId>/instrumentation.log + device.log for all 5 tests. Report shows counts: total 5 | Pass | 3f1c012e-a5a0-4f32-84fc-d8823fe3bf07; dc5e7f64-50da-439b-800a-d4347a623dee |
| C10 | Build XML of A06 ("@outline"), 4.x and 7.x | XML has 3 testcases | HTTP 200; XML has 3 testcases (Add numbers 1, 2, 3), all pass, on 4.x and 7.x | Pass | 32827241; 32827253 |
| C11 | A07 ("@fail"), 4.x and 7.x: build result and reports | 1 test, failed; XML has a <failure> element; HTML report in the ZIP opens | 1 test, failed; XML has <failure message="... is "This text never appears" doesn't match the selected view">; ZIP has json, xml, html; html/index.html (title Cucumber Features) parses and its report.js has the scenario. 4.x and 7.x | Pass | 32827247; 32827265 |

### D. Wrong input

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| D01 | Any script with wrong LT_ACCESS_KEY | HTTP 401; key not printed anywhere | HTTP 401 (one request with a fake key); key not printed or saved | Pass | 32823187 |
| D02 | testmu-api/report.sh --build 99999999 (unknown positive build ID; corrected input) | HTTP 404 | HTTP 404 {"message":"Either resource not found or already deleted","status":"failed"} | Pass | 99999999 |
| D03 | scripts/report.sh --build <id> --test-id NOT_IN_BUILD | HTTP 404 | HTTP 404 | Pass | 32823187 |
| D04 | run.sh with espresso-plain APK as --suite + --tags | Build rejected: [INVALID_TEST_SUITE_APP_ID] | HTTP 200 with status Failed, buildId empty: [INVALID_TEST_SUITE_APP_ID] cucumberOptions needs a test suite built with cucumber-android, but the test suite lt://APP1016044391796652342751674 has no cucumber-android runner. Please remove cucumberOptions or upload a cucumber-android test suite | Pass | none (no build) |
| D05 | run.sh --plugins pdf | HTTP 400 validation error | HTTP 400: invalid cucumberOptions plugin "pdf". Allowed values are json, junit, html | Pass | none |
| D06 | run.sh --tags containing both ' and " | HTTP 400 validation error | HTTP 400: cucumberOptions tags, features and name cannot have both ' and " in one value. Please provide a valid input | Pass | none |
| D07 | run.sh --feature "features/a,b.feature" | HTTP 400 validation error | HTTP 400: cucumberOptions features cannot have a comma in one value. Please provide a valid input | Pass | none |
| D08 | run.sh --plugins pdf (cucumber7) | HTTP 400, "invalid cucumberOptions plugin" | HTTP 400: invalid cucumberOptions plugin "pdf". Allowed values are json, junit, html | Pass | none |
| D09 | run.sh with cucumberOptions + class filter (raw body) | HTTP 400, no build created | HTTP 400: cannot use cucumberOptions with class, package, annotation or size filters. Please provide a valid input. No build | Pass | none |
| D10 | run.sh with cucumberOptions as a string (raw body) | HTTP 400, "must be an object" | HTTP 400: cucumberOptions must be an object. Please provide a valid input | Pass | none |
| D11 | run.sh with singleRunnerInvocation=true + clearPackageData=true + cucumberOptions (raw body) | HTTP 400 | HTTP 400: cannot use cucumberOptions with clearPackageData when singleRunnerInvocation is true. Please provide a valid input | Pass | none |
| D12 | REST build, cucumber7, tags="@doesnotexist" | Build error, "No tests found" | Build status error after 10 s, 0 tests; report API HTTP 404 "no tests found for this build". Expected message "No tests found" could not be read | Blocked | 32827675 |
| D13 | HyperExecute job, cucumber7, tags "@doesnotexist" | "No tests matched your filters" | CLI error: No tests matched your filters. Please verify that your filters are correctly configured and that the test suite contains the expected tests. (jobId: a9614a4e-7082-411a-81b2-defadb4824cd) | Pass | a9614a4e-7082-411a-81b2-defadb4824cd |
| D14 | REST build, cucumber7, tags="@smoke and and" | Build error, "Cucumber could not start" | Build status error after 24 s, 0 tests; report API HTTP 404 "no tests found for this build". Expected message "Cucumber could not start" could not be read | Blocked | 32827691 |
| D15 | HyperExecute job, cucumber7, shard strategy class | CLI error: only tags allowed for Cucumber shards | CLI error before upload: ERR::YML::VAL Invalid yaml content: shards of a Cucumber suite support only the tags strategy (exit 1) | Pass | none |

### E. Old features

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| E01 | run.sh --no-cucumber with espresso-plain APK | 4 tests, all pass | 4 tests, all passed (Pixel 8, Android 14) | Pass | 32824131 |
| E02 | run.sh --no-cucumber with cucumber7 APK | Suite runs as before (all 8 scenarios) | 8 scenarios ran (7 passed, Intentional failure failed), as before | Pass | 32827699 |
| E03 | scripts/upload.sh app + suites | HTTP 200 with app_url lt://... | HTTP 200 for app, cucumber4, cucumber7, espresso-plain; id is in field app_id (not app_url) | Pass | upload |
| E04 | REST build, espresso-plain, class=["com.example.regdemo.espresso.LoginEspressoTest"] | Only that class runs: 2 tests (validLoginShowsWelcome, invalidLoginShowsError), pass | 2 tests: invalidLoginShowsError passed; validLoginShowsWelcome passed ({'Pixel 8 14': 2}); build status passed | Pass | 32827697 |
| E05 | HyperExecute job, espresso-plain, 2 class shards (LoginEspressoTest, CheckoutEspressoTest) | 4 tests in total, all pass | Job PASSED, 2 class shards: LoginEspressoTest 2 tests, CheckoutEspressoTest 2 tests; 4 in total, all passed | Pass | 8bb4d333-ece9-42cf-8050-8fd68f84affd |
| E06-4x | REST build, cucumber4 suite, no cucumberOptions (--no-cucumber) | Info: record the result | No cucumberOptions: all 8 scenarios ran as tests; 7 passed, Intentional failure failed (Pixel 8, Android 14) | Info | 32827677 |
| E06-7x | REST build, cucumber7 suite, no cucumberOptions (--no-cucumber) | Info: record the result | No cucumberOptions: all 8 scenarios ran as tests; 7 passed, Intentional failure failed (Pixel 8, Android 14) | Info | 32827699 |

### F. Known risks

| ID | Check | Expected | Actual | Status | Build / Job ID |
|---|---|---|---|---|---|
| F01 | Android 17 + espresso-core < 3.7.0 | Crash: NoSuchMethodException InputManager.getInstance | Not run: we only use espresso-core 3.7.0 | Not tested |  |
| F02 | singleRunnerInvocation=false + scenario name with comma or # | Scenario cannot run | Same run as F10: build error, 0 tests; message not readable by API | Blocked | 32827695 |
| F03 | Retries of Intentional failure | Report shows last attempt = fail | retries 1: 2 attempts of Intentional failure, both failed (sessions ...982065UIM at 15:10:54, ...018932GQE at 15:11:04); report XML has 1 testcase, failed | Pass | 32827673 |
| F04 | Feature path format differs: 4.x 'features/x.feature', 7.x '/features/x.feature' | features filter works for both versions | features=["features/login.feature"] gives 2 tests and ["features/checkout.feature:4"] gives 1 test on both 4.x and 7.x | Pass | 32827403; 32827407; 32827411; 32827421 |
| F05 | Reports in dashboard | Not shown yet; API only | Dashboard not checked in this run (API only). Docs say: Cucumber reports are available through the API; the dashboard does not show them yet | Not tested |  |
| F06 | F1 APK (custom runner adds ~@Ignore), REST, tags="@smoke" | 3 tests = the runner filter works (Pass); 4 = @Ignore scenarios also run (Known issue) | 4 tests: Login valid, Login invalid, Checkout item, Ignored item; all passed. Same on rerun (32827945) and on HyperExecute (job f12a985c-53a8-49ff-81de-0b834cb9a135, 4 tests). The runner's own ~@Ignore filter is not applied on TestMu AI (locally the same APK gives 3, see L15) | Fail | 32827679; rerun 32827945; HyperExecute job f12a985c-53a8-49ff-81de-0b834cb9a135 |
| F07 | F1 APK, REST, tags="@smoke and not @Ignore" | 3 tests, all pass | 3 tests: Checkout item passed; Login invalid passed; Login valid passed ({'Pixel 8 14': 3}); build status passed | Pass | 32827689 |
| F08-4x | F2 APK 4.x (two scenarios named "Same name"), REST, tags="@dup" | 2 tests, both pass (else save the exact error; Known issue) | Build status error, 0 tests; same on rerun (32827947). Local run of the same APK: initializationError java.lang.Exception: Duplicate scenario name 'Same name' in feature 'Duplicate names' | Known issue | 32827681; rerun 32827947 |
| F08-7x | F2 APK 7.x, REST, tags="@dup" | 2 tests, both pass (else save the exact error; Known issue) | 2 tests: Same name passed x2 ({'Pixel 8 14': 2}); build status passed | Pass | 32827687 |
| F09-4x | F2 APK 4.x, HyperExecute, tags "@dup" | 2 tests, both pass (else save the exact error; Known issue) | CLI error before tests: "Cucumber could not start with the given cucumberOptions. Please check the tags expression, the feature paths and the name regular expression. Cause: java.lang.Exception: (jobId: d3d04368-007e-404d-aa18-b127505462ed) - Error doing test discovery." Same on rerun (jobId 604eec3f-b1ea-4076-86de-63549ef46391) | Known issue | d3d04368-007e-404d-aa18-b127505462ed; rerun 604eec3f-b1ea-4076-86de-63549ef46391 |
| F09-7x | F2 APK 7.x, HyperExecute, tags "@dup" | 2 tests, both pass (else save the exact error; Known issue) | Job PASSED, 2 tests: Same name 1, Same name 2; both passed | Pass | b05b1b66-7ebb-409c-a06d-7bcf15787777 |
| F10 | F3 APK (comma in scenario name), REST, tags="@comma", singleRunnerInvocation=false | Build error about comma or hash | Build status error after 24 s, 0 tests; report API HTTP 404 "no tests found for this build". The comma/hash message could not be read | Blocked | 32827695 |
| F11 | F3 APK, REST, tags="@comma", singleRunnerInvocation=true | 1 test, pass | 1 tests: Login valid, with comma passed ({'Pixel 8 14': 1}); build status passed | Pass | 32827683 |

