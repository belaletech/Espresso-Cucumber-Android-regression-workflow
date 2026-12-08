#!/usr/bin/env python3
"""Builds reports/regression/REPORT.md and REPORT.html from results.csv.

Usage: python3 scripts/make-report.py
The numbers, tables and verdict come from results.csv. The short texts about bugs,
known issues and docs gaps are written below in NOTES: update them after a new run.
"""
import csv
import html
import os
import re
from collections import Counter, OrderedDict

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "reports", "regression")
STATUSES = ["Pass", "Fail", "Known issue", "Info", "Blocked", "Not tested"]
GROUPS = OrderedDict([
    ("L", "L. Local runs (emulator, phone, extra suites, README test)"),
    ("S", "S. Smoke on TestMu AI"),
    ("A", "A. Filters, REST API"),
    ("B", "B. HyperExecute"),
    ("C", "C. Reports"),
    ("D", "D. Wrong input"),
    ("E", "E. Old features"),
    ("F", "F. Known risks"),
])

SCOPE = [
    ("Date", "2026-12-07 (emulator check A18: 2026-12-08)"),
    ("cucumber-android", "4.10.0 and 7.18.1 (CucumberAndroidJUnitRunner)"),
    ("Espresso", "espresso-core 3.7.0, androidx.test runner 1.7.0"),
    ("TestMu AI real devices", "Pixel 8, Android 14 (default); Galaxy S23, Android 13 (A17, S5)"),
    ("Local", "Android emulator, Android 17 (API 37), arm64; no physical phone"),
    ("HyperExecute CLI", "0.2.373 (macOS)"),
    ("Ways tested", "1 local emulator, 3 REST API, 4 HyperExecute. Way 2 (phone) not tested"),
    ("TestMu AI emulators", "Pixel 10, Android 16 (device \"Pixel 10-16.0\", isVirtualDevice true): A18 passed on 4.x and 7.x"),
]

NOTES = {
    # Write technical values (tags, keys, paths, IDs with special characters) in `backticks`.
    # The Markdown output escapes all other text, and the HTML output shows backtick text as <code>.
    "bugs": [
        ("A tag filter set inside a custom runner is ignored on TestMu AI (F06)",
         "A cucumber-android 4.x runner that adds `~@Ignore` to the tags itself runs 3 tests locally but 4 tests on TestMu AI: "
         "the `@Ignore` scenario \"Ignored item\" also runs. Seen on the REST API (builds 32827679 and 32827945) and on "
         "HyperExecute (job `f12a985c-53a8-49ff-81de-0b834cb9a135`). The device log shows that TestMu AI starts each scenario by name "
         "(`cucumberAndroidTestClass=Checkout#Ignored item`), so the runner's filter (`tags=@smoke--~@Ignore`) has no effect. "
         "Workaround: put `not @Ignore` in the request tags. That gives the expected 3 tests (F07, build 32827689)."),
        ("Build errors give no reason, in the API or the dashboard (D12, D14, F10)",
         "REST builds that end with status `error` show no message or remark anywhere. The builds, sessions and report APIs give "
         "none, and the report API only says `no tests found for this build`. The TestMu AI dashboard also shows only "
         "`error` (checked on 2026-12-08). So the documented messages (\"No tests found\", \"Cucumber could not start\", "
         "the comma/hash message) are never shown, and users cannot tell what to fix. Builds 32827675, 32827691, 32827695."),
        ("HyperExecute hides the real cause for cucumber-android 4.x (F09-4x)",
         "The CLI says `Cucumber could not start ... Please check the tags expression, the feature paths and the name regular "
         "expression. Cause: java.lang.Exception:` with an empty cause. The real cause is `Duplicate scenario name 'Same name' "
         "in feature 'Duplicate names'` (seen locally). The 4.x message starts with a line break, which is the likely reason "
         "the cause is cut off, and the hint points to the wrong thing. Jobs `d3d04368-007e-404d-aa18-b127505462ed` and "
         "`604eec3f-b1ea-4076-86de-63549ef46391`."),
        ("HyperExecute job error with an empty remark (B07-7x)",
         "A 4.x-style shard value (`@smoke--@HH--@FI`) on a 7.x suite ends with `Job error!`, `Status: ERROR` and an empty "
         "`Remark:`, so the user gets no reason. cucumber-android 7.x does not handle `--` as AND. Jobs "
         "`98a96990-7025-4040-be45-cd5130d9a14b` and `e9f3a1fb-1a2b-48b8-9e7f-e39a3f0f7a88`."),
    ],
    "known": [
        ("cucumber-android 4.x does not allow duplicate scenario names (F08-4x, F09-4x, L16)",
         "4.x stops before any test runs. 7.x runs both scenarios (\"Same name 1\", \"Same name 2\")."),
        ("cucumber-android 4.x on local adb runs: no spaces in tags (L12)",
         "`@smoke and not @Ignore` fails locally with `Not a file or directory: /Ignore`. Use `@smoke--~@Ignore`. "
         "Not a TestMu AI problem: the same tags work there (S1, A03-4x)."),
    ],
    "gaps": [
        ("Which value is the shard ID",
         "The page says `--verbose` prints \"the job ID and the shard IDs\". It does not say that the shard ID is the "
         "`Task id: HYPL-...` value. The shard name from the YAML gives 404."),
        ("`app_id` or `app_url`",
         "The page says each upload returns an `app_url`. The real response has `app_id` (and no `app_url`)."),
        ("The `--` separator",
         "Not mentioned. On 4.x `@smoke--@HH--@FI` works as AND (B07-4x = 1 test). On 7.x the job errors (B07-7x)."),
        ("Duplicate scenario names",
         "Not mentioned. 4.x refuses them, 7.x runs them as \"Same name 1\" and \"Same name 2\"."),
        ("Runner-level `@Ignore`",
         "Not mentioned. The page says custom runners are supported, but a tag filter added by the runner is not applied (F06)."),
        ("How to select an emulator",
         "The Espresso Cucumber page lists \"Virtual devices (Android emulators) | Yes\" but shows no request. "
         "`\"isVirtualDevice\": true` with `Pixel 10-16.0` works (A18 passed on 4.x and 7.x). The Getting Started example "
         "`Pixel 6-12.0` returned `no device found` because that device is not in the emulator list. Add a working "
         "example, where to find the available emulator names, and what `no device found with these capabilities` means."),
        ("One build per device",
         "Not mentioned. A REST request with 2 devices returns 2 build IDs, one per device (A17)."),
        ("HTTP 200 for some rejected requests",
         "Some rejected build requests return HTTP 200 with status `Failed` and an empty `buildId`: a wrong test suite type (D04) "
         "and a device that is not available (A18). Other input errors return HTTP 400 (D05). Tell users to check `status` and "
         "`buildId`, not only the HTTP code."),
    ],
    "project": [
        "Batch A1 was run twice. In the first try, 12 builds started in the same second and our `run.sh` wrote their "
        "request files to the same name, so some builds got another check's options. Those results were thrown away "
        "(kept in `evidence/regression/invalid-batch-A1/`). `run.sh` now uses unique file names, and every result was "
        "checked against the build name on TestMu AI.",
        "D02 first used the input `0000000` and got HTTP 400 `build_id must be a positive number` (correct, because 0 is "
        "not a valid ID). The input was corrected to an unknown positive build ID (`99999999`): HTTP 404, as expected.",
        "Jira drafts with logs for 3 bugs and 1 docs task are in `evidence/jira/`.",
        "With 2 devices the REST API makes one build per device (A17). `run.sh --wait` now waits for all of them.",
    ],
}


def load():
    with open(os.path.join(ROOT, "results.csv"), newline="") as f:
        return list(csv.DictReader(f))


def group_of(rid):
    return rid[0] if rid[0] in GROUPS else "?"


def verdict(rows):
    fails = [r for r in rows if r["Status"] == "Fail"]
    hard = [r for r in fails if group_of(r["ID"]) in "ABE"
            or (group_of(r["ID"]) == "C" and re.search(r"count|testcase|XML", r["Expected"], re.I))]
    if hard:
        return "No-Go", f"{len(hard)} check(s) in A, B, E or report counts failed: " + ", ".join(r["ID"] for r in hard)
    if fails or any(r["Status"] in ("Known issue", "Blocked") for r in rows):
        why = []
        if fails:
            why.append("Failures outside A, B, E and report counts (see Bugs): " + ", ".join(r["ID"] for r in fails))
        ki = [r["ID"] for r in rows if r["Status"] == "Known issue"]
        bl = [r["ID"] for r in rows if r["Status"] == "Blocked"]
        if ki:
            why.append("Known issues: " + ", ".join(ki))
        if bl:
            why.append("Blocked: " + ", ".join(bl))
        return "Go with known issues", "No A, B, E or report-count check failed. " + "; ".join(why) + "."
    return "Go", "Every check passed."


def counts(rows):
    table = OrderedDict((g, Counter()) for g in GROUPS)
    for r in rows:
        table.setdefault(group_of(r["ID"]), Counter())[r["Status"]] += 1
    return table


MD_SPECIAL = re.compile(r"([\\`*_~<>|\[\]])")


def md_escape(s):
    """Escape characters that GitHub Markdown would read as formatting or HTML (strikethrough, tags, tables)."""
    return MD_SPECIAL.sub(r"\\\1", (s or "").replace("\n", " "))


def md_cell(s):
    """Text from results.csv in a Markdown table cell: everything escaped, shown as plain text."""
    return md_escape(s)


def md_text(s):
    """Text from NOTES: `backtick` parts become code spans, everything else is escaped."""
    parts = (s or "").split("`")
    return "".join(f"`{p}`" if k % 2 else md_escape(p) for k, p in enumerate(parts))


def html_text(s):
    """Text from NOTES for HTML: `backtick` parts become <code>, everything is HTML-escaped."""
    parts = (s or "").split("`")
    return "".join(f"<code>{html.escape(p)}</code>" if k % 2 else html.escape(p) for k, p in enumerate(parts))


def make_md(rows):
    v, why = verdict(rows)
    c = counts(rows)
    total = Counter(r["Status"] for r in rows)
    L = ["# Regression report: Espresso Cucumber on TestMu AI", "",
         "Made from `results.csv` by `scripts/make-report.py`. Raw proof is in `evidence/regression/` (local only, not in Git).", "",
         "## Verdict", "", f"**{v}.** {why}", "",
         "## Summary counts", "",
         "| Group | " + " | ".join(STATUSES) + " | Total |", "|---|" + "---|" * (len(STATUSES) + 1)]
    for g, cnt in c.items():
        L.append(f"| {GROUPS.get(g, g)} | " + " | ".join(str(cnt[s]) for s in STATUSES) + f" | {sum(cnt.values())} |")
    L.append("| **All** | " + " | ".join(f"**{total[s]}**" for s in STATUSES) + f" | **{len(rows)}** |")
    L += ["", "## Scope", "", "| Item | Value |", "|---|---|"] + [f"| {k} | {md_cell(x)} |" for k, x in SCOPE]
    L += ["", "## Bugs", ""] + [f"- **{md_text(t)}.** {md_text(d)}" for t, d in NOTES["bugs"]]
    L += ["", "## Known issues", ""] + [f"- **{md_text(t)}.** {md_text(d)}" for t, d in NOTES["known"]]
    L += ["", "## Docs gaps", "",
          "Checked on 2026-12-07 against https://www.testmuai.com/support/docs/espresso-cucumber/", ""]
    L += [f"- **{md_text(t)}.** {md_text(d)}" for t, d in NOTES["gaps"]]
    L += ["", "## Not tested and blocked", "", "| ID | Status | Why |", "|---|---|---|"]
    for r in rows:
        if r["Status"] in ("Not tested", "Blocked"):
            L.append(f"| {r['ID']} | {r['Status']} | {md_cell(r['Notes'] or r['Actual'])} |")
    L += ["", "## Notes about this run", ""] + [f"- {md_text(n)}" for n in NOTES["project"]]
    L += ["", "## Local runs", "",
          "| ID | Check | Expected | Actual | Status |", "|---|---|---|---|---|"]
    for r in rows:
        if group_of(r["ID"]) == "L":
            L.append(f"| {r['ID']} | {md_cell(r['Input'])} | {md_cell(r['Expected'])} | {md_cell(r['Actual'])} | {r['Status']} |")
    L += ["", "## Results by group", ""]
    for g, title in GROUPS.items():
        if g == "L":
            continue
        L += [f"### {title}", "", "| ID | Check | Expected | Actual | Status | Build / Job ID |", "|---|---|---|---|---|---|"]
        for r in rows:
            if group_of(r["ID"]) == g:
                L.append(f"| {r['ID']} | {md_cell(r['Input'])} | {md_cell(r['Expected'])} | {md_cell(r['Actual'])} | "
                         f"{r['Status']} | {md_cell(r['Build/Job ID'])} |")
        L.append("")
    return "\n".join(L) + "\n"


CSS = """
:root{--bg:#ffffff;--fg:#1d1d1f;--muted:#5f6368;--line:#e3e3e6;--card:#f7f7f8;
--pass:#1a7f37;--passbg:#dafbe1;--fail:#b42318;--failbg:#fee4e2;--ki:#9a6700;--kibg:#fff4ce;
--info:#0b5cad;--infobg:#ddeeff;--bl:#6e40c9;--blbg:#efe6ff;--nt:#57606a;--ntbg:#eaeef2}
@media (prefers-color-scheme: dark){:root:not([data-theme="light"]){--bg:#111214;--fg:#e8e8ea;--muted:#a0a3a8;
--line:#2c2e33;--card:#1a1b1e;--pass:#4ac26b;--passbg:#12301b;--fail:#ff7b72;--failbg:#3d1512;--ki:#e3b341;--kibg:#33270b;
--info:#79b8ff;--infobg:#0f2740;--bl:#c297ff;--blbg:#291a45;--nt:#b1bac4;--ntbg:#262a30}}
:root[data-theme="dark"]{--bg:#111214;--fg:#e8e8ea;--muted:#a0a3a8;--line:#2c2e33;--card:#1a1b1e;--pass:#4ac26b;
--passbg:#12301b;--fail:#ff7b72;--failbg:#3d1512;--ki:#e3b341;--kibg:#33270b;--info:#79b8ff;--infobg:#0f2740;--bl:#c297ff;
--blbg:#291a45;--nt:#b1bac4;--ntbg:#262a30}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);
font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif}
main{max-width:1180px;margin:0 auto;padding:24px 16px 64px}h1{font-size:26px;margin:0 0 4px}
h2{font-size:20px;margin:36px 0 12px;padding-top:8px;border-top:1px solid var(--line)}h3{font-size:16px;margin:24px 0 8px}
.muted{color:var(--muted)}.verdict{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:16px;margin:16px 0}
.verdict b{font-size:20px}.wrap{overflow-x:auto;border:1px solid var(--line);border-radius:8px}
table{border-collapse:collapse;width:100%;font-size:13px}th,td{text-align:left;vertical-align:top;padding:6px 8px;
border-bottom:1px solid var(--line)}th{background:var(--card);position:sticky;top:0}td.id{white-space:nowrap;font-weight:600}
td.num{text-align:right;font-variant-numeric:tabular-nums}td.small{max-width:360px;word-break:break-word}
.b{display:inline-block;padding:1px 8px;border-radius:999px;font-size:12px;font-weight:600;white-space:nowrap}
.Pass{color:var(--pass);background:var(--passbg)}.Fail{color:var(--fail);background:var(--failbg)}
.Known-issue{color:var(--ki);background:var(--kibg)}.Info{color:var(--info);background:var(--infobg)}
.Blocked{color:var(--bl);background:var(--blbg)}.Not-tested{color:var(--nt);background:var(--ntbg)}
li{margin:6px 0}code{font-family:ui-monospace,SFMono-Regular,Menlo,monospace;font-size:12.5px}
"""


def badge(s):
    return f'<span class="b {html.escape(s.replace(" ", "-"))}">{html.escape(s)}</span>'


def make_html(rows):
    e = html.escape
    v, why = verdict(rows)
    c = counts(rows)
    total = Counter(r["Status"] for r in rows)
    H = ['<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">',
         '<meta name="viewport" content="width=device-width, initial-scale=1">',
         "<title>Regression Report</title>", f"<style>{CSS}</style></head><body><main>",
         "<h1>Regression report: Espresso Cucumber on TestMu AI</h1>",
         '<p class="muted">Made from results.csv by scripts/make-report.py. Raw proof is kept locally in evidence/regression/.</p>',
         f'<div class="verdict"><b>{e(v)}</b><br>{e(why)}</div>',
         "<h2>Summary counts</h2><div class=\"wrap\"><table><tr><th>Group</th>"
         + "".join(f"<th>{badge(s)}</th>" for s in STATUSES) + "<th>Total</th></tr>"]
    for g, cnt in c.items():
        H.append(f"<tr><td>{e(GROUPS.get(g, g))}</td>" + "".join(f'<td class="num">{cnt[s]}</td>' for s in STATUSES)
                 + f'<td class="num">{sum(cnt.values())}</td></tr>')
    H.append("<tr><td><b>All</b></td>" + "".join(f'<td class="num"><b>{total[s]}</b></td>' for s in STATUSES)
             + f'<td class="num"><b>{len(rows)}</b></td></tr></table></div>')
    H.append("<h2>Scope</h2><div class=\"wrap\"><table>" + "".join(f"<tr><th>{e(k)}</th><td>{e(x)}</td></tr>" for k, x in SCOPE)
             + "</table></div>")
    for key, title in (("bugs", "Bugs"), ("known", "Known issues"), ("gaps", "Docs gaps")):
        H.append(f"<h2>{title}</h2>")
        if key == "gaps":
            H.append('<p class="muted">Checked on 2026-12-07 against https://www.testmuai.com/support/docs/espresso-cucumber/</p>')
        H.append("<ul>" + "".join(f"<li><b>{html_text(t)}.</b> {html_text(d)}</li>" for t, d in NOTES[key]) + "</ul>")
    H.append("<h2>Not tested and blocked</h2><div class=\"wrap\"><table><tr><th>ID</th><th>Status</th><th>Why</th></tr>")
    for r in rows:
        if r["Status"] in ("Not tested", "Blocked"):
            H.append(f'<tr><td class="id">{e(r["ID"])}</td><td>{badge(r["Status"])}</td><td>{e(r["Notes"] or r["Actual"])}</td></tr>')
    H.append("</table></div><h2>Notes about this run</h2><ul>" + "".join(f"<li>{html_text(n)}</li>" for n in NOTES["project"]) + "</ul>")

    def table(g):
        out = ['<div class="wrap"><table><tr><th>ID</th><th>Check</th><th>Expected</th><th>Actual</th><th>Status</th><th>Build / Job ID</th></tr>']
        for r in rows:
            if group_of(r["ID"]) == g:
                out.append(f'<tr><td class="id">{e(r["ID"])}</td><td class="small">{e(r["Input"])}</td><td class="small">{e(r["Expected"])}</td>'
                           f'<td class="small">{e(r["Actual"])}</td><td>{badge(r["Status"])}</td><td class="small"><code>{e(r["Build/Job ID"])}</code></td></tr>')
        out.append("</table></div>")
        return "".join(out)
    H.append("<h2>Local runs</h2>" + table("L"))
    H.append("<h2>Results by group</h2>")
    for g, title in GROUPS.items():
        if g != "L":
            H.append(f"<h3>{e(title)}</h3>" + table(g))
    H.append("</main></body></html>")
    return "\n".join(H) + "\n"


def main():
    rows = load()
    bad = [r["ID"] for r in rows if r["Status"] not in STATUSES]
    if bad:
        raise SystemExit("Rows with an unknown status (run them first): " + ", ".join(bad))
    os.makedirs(OUT, exist_ok=True)
    md, page = make_md(rows), make_html(rows)
    for secret in (os.environ.get("LT_ACCESS_KEY", ""), os.environ.get("LT_USERNAME", "")):
        if len(secret) >= 3 and (secret in md or secret in page):
            raise SystemExit("A credential would end up in the report. Nothing written.")
    open(os.path.join(OUT, "REPORT.md"), "w").write(md)
    open(os.path.join(OUT, "REPORT.html"), "w").write(page)
    v, why = verdict(rows)
    print(f"Verdict: {v}. {why}")
    print("Written: reports/regression/REPORT.md, reports/regression/REPORT.html")


if __name__ == "__main__":
    main()
