# BUG-3: REST API gives no reason when an Espresso Cucumber build ends in "error"

**Priority:** Medium

## 1. Title
Espresso Cucumber REST builds with status "error" have no remark in any API. The report API says "no tests found for this build" for 3 different causes.

## 2. What is broken?
We started 3 builds with 3 different problems:
- 32827675: the tag matches no scenario (`"tags": "@doesnotexist"`)
- 32827691: the tag expression is invalid (`"tags": "@smoke and and"`)
- 32827695: a scenario name has a comma, with `singleRunnerInvocation: false`

All 3 builds end with `status_ind: error` after 10-24 seconds.
- The builds API has no remark or reason field.
- The sessions API returns `data: null` (0 sessions), so there are no session logs.
- The report API returns HTTP 404 with the same text, "no tests found for this build", for all 3 causes.

The docs list clear messages for these cases ("No tests found", "Cucumber could not start", the comma or hash message). A user of the API cannot see any of them.

Dashboard shows the reason: **No.** The TestMu AI dashboard shows only the status "error" for these builds, with no message or remark (checked on 2026-12-08).

## 3. Where is it happening?
- Environment: Prod
- Product: App Automation, Espresso Cucumber REST API
- APIs: `GET /mobile-automation/api/v1/builds/{id}`, `GET /mobile-automation/api/v1/sessions?build_id={id}`, `GET /mobile-automation/api/v1/framework/builds/{id}/report/cucumber`
- Device: Pixel 8, Android 14
- Versions: cucumber-android 7.18.1, espresso-core 3.7.0

## 4. When did it start?
First observed: **2026-12-07 20:40:45 IST** (build 32827675 created 15:10:45 UTC). Responses saved again at 21:38 IST.

## 5. How to reproduce?
APKs are in `apks/`.
1. Upload `apks/app-debug.apk` and `apks/cucumber7-tests.apk` (for 32827675 and 32827691) or `apks/extra-f3-comma-cucumber7.apk` (for 32827695):
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" -X POST "https://manual-api.lambdatest.com/app/uploadFramework" -F "appFile=@apks/cucumber7-tests.apk" -F "type=espresso-android"
```
2. Put the `lt://APP...` values into the request file and start the build (one request file per build is in `logs/build-*/`):
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" -X POST "https://mobile-api.lambdatest.com/framework/v1/espresso/build" -H "Content-Type: application/json" --data-binary @logs/build-32827675-D12/D12_request.json
```
3. After the build ends, read the 3 APIs:
```
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" "https://mobile-api.lambdatest.com/mobile-automation/api/v1/builds/<buildId>"
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" "https://mobile-api.lambdatest.com/mobile-automation/api/v1/sessions?build_id=<buildId>"
curl -u "$LT_USERNAME:$LT_ACCESS_KEY" "https://mobile-api.lambdatest.com/mobile-automation/api/v1/framework/builds/<buildId>/report/cucumber"
```

## 6. Expected vs Actual
| Build | Cause | Expected (docs) | Actual (all APIs) |
|---|---|---|---|
| 32827675 | tag matches nothing | "No tests found" | status error, no remark, report: "no tests found for this build" |
| 32827691 | invalid tag expression | "Cucumber could not start" | status error, no remark, report: "no tests found for this build" |
| 32827695 | comma in scenario name | message about comma or hash | status error, no remark, report: "no tests found for this build" |

Expected: the builds API (or another documented API) and the dashboard show the reason text.

## 7. Proof & Artefacts

**Finding:** Each build uses a different cause
File: logs/build-32827675-D12/D12_request.json, line 15
```
    "tags": "@doesnotexist"
```
File: logs/build-32827691-D14/D14_request.json, line 15
```
    "tags": "@smoke and and"
```
File: logs/build-32827695-F10/F10_request.json, lines 8-15
```
  "singleRunnerInvocation": false,
  "cucumberOptions": {
    "plugins": [
      "json",
      "junit",
      "html"
    ],
    "tags": "@comma"
```

**Finding:** Builds API: status "error", no remark or reason field (full one-line response, build 32827675)
File: build-32827675-D12/builds/response_body.json, line 1
```
{"data":{"build_id":32827675,"name":"reg-D12","user_id":3296790,"username":"<redacted>","status_ind":"error","create_timestamp":"2026-12-07T15:10:45Z","end_timestamp":"2026-12-07T15:10:55Z","project_id":"01JZ04VMTPP1EQJFQK1R2VRP9Y","project_name":"LambdaTest Default Project","duration":10},"message":"Retrieve build list was successful","status":"success"}
```

**Finding:** Sessions API: 0 sessions, so no session logs exist
File: build-32827691-D14/sessions/response_body.json, line 1
```
{"Meta":{"attributes":{"org_id":2425799},"result_set":{"count":0,"limit":10,"offset":0,"total":0}},"data":null,"message":"Retrieve build list was successful","status":"success"}
```

**Finding:** Report API: HTTP 404 and the same text for all 3 causes
File: build-32827675-D12/report/meta.txt, lines 1-6
```
request: GET https://mobile-api.lambdatest.com/mobile-automation/api/v1/framework/builds/32827675/report/cucumber
auth: HTTP Basic, $LT_USERNAME:$LT_ACCESS_KEY (not saved)
sent_utc: 2026-12-07T16:08:27Z
sent_ist: 2026-12-07 21:38:27 IST
http_code=404
time_total_s=0.266528
```
File: build-32827675-D12/report/response_body.json, line 1
```
{"message":"no tests found for this build","status":"failed"}
```
File: build-32827691-D14/report/response_body.json, line 1
```
{"message":"no tests found for this build","status":"failed"}
```
File: build-32827695-F10/report/response_body.json, line 1
```
{"message":"no tests found for this build","status":"failed"}
```

**Finding:** Our run log only sees "error", with 0 tests
File: logs/build-32827675-D12/D12.log, lines 10-13
```
build_id: 32827675
build_name: reg-D12
status: error
tests: 0  passed: 0  failed: 0  other: 0
```

**Finding:** Comparison: the same comma APK passes with `singleRunnerInvocation: true` (build 32827683), so the comma is the cause of 32827695
File: logs/compare-F11-passes/build_32827683_summary.txt, lines 1-4
```
build_id: 32827683
build_name: reg-F11
status: passed
tests: 1  passed: 1  failed: 0  other: 0
```

Note: some run logs contain `testmu-api/run.sh: line 100: syntax error`. That line comes from our own script while it waited for the build. It is not a TestMu AI message.

## 8. Mandatory Jira fields
- **Org ID:** 2425799 (from `"org_id":2425799` in the sessions API response)
- **Test IDs:** builds 32827675, 32827691, 32827695 (no sessions were created). Comparison build: 32827683
- **Reproducibility:** 3 of 3 builds show no reason. All 3 APIs were read 2 times (20:4x IST and 21:38 IST) with the same result.
