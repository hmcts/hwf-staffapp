# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
with entries grouped by branch and date rather than release version.

## 2026-12-31 (rst-8992-security-updates)

Security audit fixes:

- The staff list activity filter only accepts its two listed values.
- Staff invitations are refused for emails that already have an active account.
- Inviting a deleted user restores their account with the newly submitted name, role and office, and their old password stops working.
- The raw data and applications by court reports only accept the id of an existing office.
- Staff names, emails and office names are escaped in page messages; messages can only contain links.
- Staff accounts are locked for 30 minutes after 10 failed sign in attempts in a row.
- Readers can't change their own office or jurisdiction.
- File uploads are switched off, including pasting files into the banner editor; the banner is text only.

## 2026-12-29 (gem-updates-v82)

- Security and routine gem/npm updates, with approved fresh releases and majors (sass 2, webpack-cli 8, webmock 6, Playwright 1.66); stylesheets divide with `math.div` as sass 2 drops `/`; devise_invitable held at 2.0.13 (2.0.14 breaks invitations sent through NotifyMailer), rubyzip at 3.9 (3.10 fails under a frozen clock), faraday and webpack 5.114 held; the simplecov advisory is ignored in bundle-audit as the fix needs 1.x, which gives SonarCloud 0% coverage.

## 2026-12-15 (gem-updates-v81)

- Security and routine gem/npm updates, including transitive npm fixes that `yarn npm audit` misses; trix, crass and debug security fixes and approved fresh releases (puma, rexml, webmock, prism) applied under 7 days old, faraday 2.16 held (options no longer Structs), httparty 0.25 (security fixes) still held by the hwf_hmrc_api/hwf-dwp-api pins; the flaky "Edit banner" JS spec signs in through the form (a queued `login_as` could be used up by another request) and Warden test logins are reset after each spec.
## 2026-12-11 (rst-8887-dwp-message)

- Evidence of benefits page title reads "WARNING: The application has failed the DWP evidence check." (no system error line) for failures the DWP monitor doesn't count as an outage (2001/1007, InvalidRequest, field validation errors, No, Undetermined); with that box the before proceeding hint asks about a passported benefit and Yes/No each carry an outcome hint.
## 2026-12-11 (rst-8953-fee-status-date-received)

- A refund with a fee paid date but no date received shows the date received error instead of a 500 (Sentry HWF-STAFF-PROD-E1).

## 2026-12-09 (jenkins-infrastructure-2.16.0)

- Jenkins Infrastructure library 2.13.6 → 2.17.0.

## 2026-12-08 (rst-8817-dwp-throttling)

- DWP status emails are throttled the same way as the HMRC ones (rst-8807), with their own schedule, and a "back online" email is sent on recovery.

## 2026-12-08 (visual-proof)

- Added a PROOF=1 Cucumber hook that records slowed-down Playwright videos per scenario, used by the hwf visual-proof skill to prove UI changes.

## 2026-11-24 (rst-8877-dwp-errors)

- DWP error code 2000 is retried up to 3 times, counts towards DWP down and shows on the "Process when DWP is back online" list; 2001 and 1007 fail straight away, don't count, aren't rerun, and with no paper evidence the application fails instead of being sent home (hwf-dwp-api mock citizens added for demo).
## 2026-12-03 (gem-updates-v80)

- Security and routine gem/npm updates; crass and cross-spawn security fixes and bug-fix patches applied under 7 days old, puma kept on 8.0.x, playwright 1.65.2 held by Yarn's release-age check, httparty 0.25 (security fixes) held by the hwf_hmrc_api/hwf-dwp-api pins.
## 2026-12-04 (rst-8933-banner)

- Online benefit applications with accepted paper evidence clear the amount to pay, so the refund banner shows the full fee instead of £0 (since rst-8571 a failed DWP check saves the full fee there); refunds granted on paper evidence now get the refund letter, not the "not eligible" one.

## 2026-11-30 (rst-8571-applycant-pays-export)

- A failed benefit check now saves the full fee as the amount to pay (it kept the column default 0) and a manager override clears it; the raw data, Power BI and applications-by-court exports take "Applicant pays" from the final decision (none pays the fee, full pays nothing, by-court departmental cost to match), so older applications export correctly without a backfill; estimate columns unchanged.
## 2026-12-02 (rst-8911-revert-letter-text)

- Benefits-not-received letters 10, 11, 12 and 22 back to their original title and wording, ready for when DWP is restored; the offline confirmation-page fix from rst-8911-letter-updates stays.

## 2026-12-01 (rst-8812-guides-update)

- Staff guides page replaces its guide tiles with one link to the HwF Knowledge Central page, so guidance changes no longer need a staff app release; in-form guidance links unchanged.
## 2026-12-01 (rst-8911-letter-updates)

- Benefits-not-received letters 10, 11, 12 and 22 retitled "(while DWP checker down)" and reworded to ask for bank statements and wage slips while DWP is unavailable; the confirmation page now also shows them when DWP was set offline and staff recorded no paper evidence (no DWP check exists then); wording is temporary, a follow-up ticket restores the current text.

## 2026-11-30 (gem-updates-v78)

- Security and routine gem/npm updates; puma security fix and bug-fix patches applied under 7 days old (puma kept on 8.0.x), other fresh releases left for the next run, rotp and httparty held by the hwf_hmrc_api/hwf-dwp-api pins.

## 2026-11-27 (rst-8829-hmrc-frequency)

- The HMRC monitor works out online, warning and offline from the last 20 HMRC checks instead of 10.

## 2026-11-26 (sentry-release-revision)

- Sentry events carry the git commit as release (`staffapp@<sha>`, from a `REVISION` file the pipeline writes before the image build), replacing the never-set `APPVERSION` that left every release "unknown"; the CI test hook now runs `bundle check` first, because its `bundle install` raced the parallel image build over `vendor/bundle/.../bundler.lock`.

## 2026-11-19 (rst-8811-hmrc-paper-label)

- Exports (by court, raw data, Power BI new, yearly raw rake): an `ni_exist` evidence check done on paper after an HMRC check now shows "ManualAfterHMRC" instead of a blank evidence check type.
## 2026-11-23 (gem-updates-v77)

- Security and routine gem/npm updates. Went in under 7 days old: the puma, rack, image_processing and addressable
  security fixes (rack and addressable advisories not yet in ruby-advisory-db), the bootsnap bug fix and the dev/test gems.
  Held: httparty 0.25 and rotp (pinned by hwf-dwp-api / hwf_hmrc_api), fresh feature releases (redis, sentry, jquery,
  webpack, azure-blob), majors (cucumber 12, devise_invitable 3, marcel 2), simplecov (SonarQube).

## 2026-11-20 (ruby-4-0-10)

- Ruby 4.0.9 → 4.0.10 for the Regexp and String case conversion security fixes.
- Jenkins: RVM falls back to compiling Ruby when no binary exists (4.0.10 had none for Ubuntu 24.04); `--autolibs=read-only` stays so it never runs `apt-get`.

## 2026-11-18 (rst-8832-hmrc-render-fix)

- HMRC additional income: a blank amount no longer crashes the page, and the amount is now validated as typed, because the integer attribute (since the Virtus migration) turned "asdas" into 0 and let it through. The error page now shows what was typed and the declared income.

## 2026-11-18 (chrome-158-capybara-reset)

- Cucumber: Chrome 158 rejects Capybara 3.40.0's reset call (origin `'*'`), so it now clears cookies with `Network.clearBrowserCookies`; remove once Capybara fixes it.

## 2026-11-12 (rst-8791-refund-banner)

- Post-UCD evidence summary: a refund with a part outcome now shows "The amount to be refunded
  should be …", like the income result page, instead of "The applicant must pay … towards the fee".
  `Views::Overview::Application#amount_to_refund` now uses the evidence check's amount to pay when
  there is one, so the figure matches too.
- A refund with a full outcome now shows "The amount to be refunded should be £<fee>" on the
  confirmation page and the evidence summary, instead of "Eligible for help with fees", so every page
  matches the processed-application view, which already showed the refund.
## 2026-11-17 (number-input-wheel)

- Fee status page: the date fields are text fields with `inputmode: numeric` instead of `type: number`,
  as the fee and income fields were in RST-8023. Staff scrolling down the page were changing dates by
  accident with the mouse wheel. Other pages still have number date fields; left for now.
## 2026-11-16 (gem-updates-v76)

- Security and routine gem updates. Puma 8.0.3 (7 advisories) went in under 7 days old; 8.1 skipped
  for now. Held: playwright 1.65 (no matching Ruby client yet), sass (exact pin), cucumber 12,
  devise_invitable 3, rotp/redis-client (pinned upstream).
## 2026-11-16 (yarn-install-hardening)

- `.yarnrc.yml`: install scripts off, 3-day age gate on, `approvedGitRepositories` removed (no git
  JS deps). Supply-chain hardening: install scripts run with full user access, and most malicious
  releases are pulled within days. The only scripts (@parcel/watcher, unrs-resolver) are build-from-
  source fallbacks; both use prebuilt binaries. For an urgent fix under 3 days old, add it to
  `npmPreapprovedPackages`.

## 2026-11-10 (rst-8805-hmrc-switch)

- Admin "HMRC message" switch (`HmrcWarning`), a copy of the DWP one: online, offline or use the
  monitor. It drives the HMRC banner and the HMRC/paper choice for new evidence checks, so an admin
  can keep HMRC API checks going while the monitor is red. The "HMRC is down" email still follows
  the real monitor, as the DWP one does. Unlike `DwpWarning`, the one-record guard really aborts.
## 2026-11-11 (rst-8807-notification-throttling)

- HMRC status emails are throttled: the down email goes out at the first offline check, twice more
  5 minutes apart, then every 30 minutes; the first online check after that sends a new "back
  online" email and resets the cycle. The monitor is still checked every 5 minutes. Amber
  (warning) sends nothing and leaves an outage open. It uses the real HmrcMonitor state, never
  the admin HMRC message switch. The gaps are 4 and 29 minutes, so a slightly early cron run
  doesn't push an email back a whole check.
- `status_notifications` keeps one row per service. It's in the database, not the cache, so a
  restart or Redis flush can't resend notification 1. The schedule is ready for DWP too (one row
  plus `dwp_is_up_notifier`), but DwpReportStatusJob isn't switched over yet. There's no flapping
  protection: a monitor bouncing around 50% sends a down and up pair each time. Prod needs its
  own `NOTIFY_HMRC_UP_TEMPLATE_ID` / `NOTIFY_DWP_UP_TEMPLATE_ID` set outside this repo.

## 2026-11-09 (rst-8786-mi-rounding)

- Exports (raw data, applications by court, Power BI new) show take home pay in whole pounds
  instead of pence: the pence are dropped, not rounded (449528 → 4495). Stored value stays in pence.
## 2026-11-09 (gem-updates-v4)

- Routine gem/npm and Yarn updates, no advisories open. rspec, minitest, irb, hashdiff and sass went in
  under 7 days old. Held: playwright (wait for playwright-ruby-client 1.65), cucumber 12 (blocked
  by cucumber-rails), devise_invitable 3 (major), rotp/redis-client (pinned by hwf_hmrc_api/redis).

## 2026-11-06 (rst-8790-claims-update)

- Universal Credit: the newest live award (sorted by end date, no end date = newest) decides,
  without checking its dates against our window, as DWP already filters awards by the window we
  send. It must pay over £0 with take home pay under £500, and that award's take home pay is
  stored. This replaces the total from dwp-fix. Claim dates and other benefits' awards are still
  checked against the window.
- `benefit_checks.award_within_window` records whether that Universal Credit award overlaps our
  window, as a sanity check on DWP's filtering. Empty for other benefits; not in the MI exports.
- `claim_not_active_within_range` is split into `claim_not_active` (status not on-benefits) and
  `claim_outside_range` (dates miss our window), so staff see the real reason. Older checks keep
  the old value. DWP filters claims by our window but returns each claim's full award history.

## 2026-11-05 (dwp-fix)

- Universal Credit take home pay is now the total of every live award in the date window (paid
  or not) and must be under £500, per the spec. Before, one award under £500 was enough, so a
  check could pass with £501.69 in the window. The export's take home pay shows that total.

## 2026-11-04 (gem-updates-v3)

- Security and routine gem/npm updates. Rails 8.1.4.1 (2 High advisories), Sentry, selenium,
  rotp and mime-types-data went in under 7 days old. Held: other fresh releases, sass (exact pin),
  rotp 6.4 (hwf_hmrc_api pins ~> 6.3.0), redis-client (redis pins it), devise_invitable 3, cucumber 12.

## 2026-11-04

### Changed

- Updated README.md with status shields including SonarCloud
- Removed old shields (package.json)
- Removed redundant saucelabs and azure-pipelines.yml environment variables (.env.test, .dockerignore)
- Removed redundant saucelabs config (config/cucumber.yml)
- Removed redundant codeclimate block (spec/rails_helper.rb)
- Removed redundant cucumber execution scripts and tasks (script/cucumber, lib/tasks/cucumber.rake)
- Removed outdated polyfill (vendor/assets/javascripts/details.polyfill.js)
- Removed redundant CodeClimate configuration (.codeclimate.yml)
- Removed outdated ESLint configurations (.eslintignore, .eslintrc)
- Removed redundant RuboCop TODO list (.rubocop_todo.yml)
- Updated RuboCop ruby version and removed redundant excludes (.rubocop.yml)

## 2026-11-03 (rst-8782-timout)

- Power BI exports are built in a background job and emailed as a download link, like the
  raw data extract, as export 2 timed out the request.
- The export query runs once through a cursor instead of once per 5,000-row page (~66s down
  to ~11s), ordered by id within a date so rows are no longer skipped or repeated.
## 2026-11-03 (rst-8633-income-rejected-template)

- After an evidence check fails on income, the "Not eligible" page now shows the income
  rejection letter when the original income was £0 too (it needed an original income above £0).
- That letter uses the applicant wording when the applicant signed the statement of truth;
  legal representative and litigation friend keep the representation wording. Income rejections
  without an evidence check are unchanged, as the ticket asks.
- Power BI export file names get a random suffix. Parallel RSpec runs exporting in the same
  second used one tmp file, and one run deleted it before the other zipped it (CI flake).

## 2026-11-02 (gem-updates-v2)

- Security and routine gem/npm updates. The HTML sanitizer fixes (nokogiri, loofah,
  rails-html-sanitizer) went in under 7 days old. Held: devise_invitable 3 (needs a
  data migration), cucumber 12 (cucumber-rails doesn't support it yet).
- CI now logs how long rubocop, RSpec, Jest and Cucumber take, the 25 slowest
  specs and the slowest scenarios/features, to find what makes the 26-minute run slow.
- CI runs RSpec in 4 parallel processes (RSpec was 11-18 of the ~20-26 minutes). The
  CNP library's junit step reads only `tmp/test/rspec.xml`, so the per-process reports
  are merged into it; the `fr-staffapp_test8` database stays for the Cucumber stage.
## 2026-11-02 (rst-7173-savings-mapping)

### Fixed

- Online applications now get a savings `choice` (less / between / more), like paper ones.
  The public app sends only the threshold flags, so `ApplicationBuilder` works the choice out
  from them, matching `Views::Overview::OnlineSaving`. Existing records are not backfilled.

## 2026-11-02 (gem-updates-v1)

### Security

- Updated addressable 2.9.0 → 2.9.2 (7 advisories) and rack 3.2.7 → 3.2.8
  (4 advisories). Both releases were under 7 days old; applied early as fixes.

## 2026-10-29 (rst-8657-hmrc-notify)

### Added

- HMRC checker offline email, a copy of the DWP one: `HmrcReportStatusJob` runs
  every 5 minutes and emails the DWP alert list when `HmrcMonitor` says offline.
  The "HMRC Checker" wording lives in a new Notify template
  (`NOTIFY_HMRC_DOWN_TEMPLATE_ID`); the cron is set up by hand, see README.

## 2026-10-26 (dwo-citizen-fix)

### Fixed

- A citizen record without the identity fields no longer fails the DWP check.
  Only a field DWP sends (date of birth, last name, NI number) can disagree; the
  check then carries on to the claims. The `verify_citizen` outcome now lists
  the fields in `checked`, replacing `ni_number_checked`. Why: production
  `GET /citizens/{guid}` returned only the guid and links, so every exact match
  was recorded as `no_match_found` on the date of birth.

## 2026-10-26 (infra-update)

### Changed

- Updated Jenkins-Infrastructure library 2.12.2 → 2.13.1 and Ruby 4.0.7 → 4.0.9
  (security release; Regexp CVE fixes).
- Jenkins `installRuby` now uses `rvm install --binary --autolibs=read-only`.
  Why: the new ubuntu-preview agents cannot run `apt-get update`, and the
  Travis binary mirror only carries 4.0.9 for Ubuntu 24.04.

### Security

- Updated crass 1.0.7 → 1.0.8 — fixes GHSA-pq4g-8rxf-4g29 (CSS sanitizer bypass).

### Changed

- Routine gem and npm bumps, including json 2 → 3 (app only uses `JSON.parse`/`to_json`)
  and the azure-blob pin to `~> 0.9.0`; versions are in the lockfile diff. Fresh
  releases applied on explicit approval.
- rubocop-capybara 3.1.0 added `Capybara/VisibilityOption`: `visible: false` in
  features and specs became the equivalent `visible: :all`.

### Known issues

- devise_invitable 2.0.14 reverted to 2.0.13: it no longer adds
  `invitation_instructions` to custom mailers, so `User#invite!` raises with
  `NotifyMailer`. Define that method on `NotifyMailer` before retrying.
- Held: faraday 2.15.1 (released today), govuk-frontend 6.6.0 (visual check after
  the DWP freeze), cucumber 12 / marcel 2 / diff-lcs 2 / prism 2 (majors, no
  advisories), redis-client 0.31.0 (blocked by redis 6.0.0), simplecov (SonarCloud).
## 2026-10-22 (rst-8592-evidence-checking)

### Changed

- Removed the 1 in 2 (refund) and 1 in 10 random evidence check fallback;
  random selection now comes only from the CCMCC fee-band frequencies.
- Every income application that no other rule picks now gets an evidence check
  (`flagExtended`), except offices NB243 and TI122. CamelCase so the
  'DB evidence check type' export column needs no mapping. The derived 'Evidence check type'
  column in Raw data, Applications by court, Power BI and the yearly raw data
  task maps it as Manual/HMRC FlagExtended.
- Power BI export 2 shows 'N/A' for a blank 'DB evidence check type', as exports
  1 and 3 already did; it wrote an empty cell.

## 2026-10-15 (dwp-middle-name-matching)

### Changed

- The Evidence Received (appeal) section now follows `DWP_API_ENABLED`; the
  separate `APPEAL_ENABLED` switch is removed. Why: the appeal flow only makes
  sense alongside the DWP checks, so one switch is enough. Remove
  `APPEAL_ENABLED` from the environment configs when deploying.
- DWP match: when the name as entered finds nobody, the same person is tried
  with the words split differently between first and last name (at most five
  requests, stopping at the first guid). Taken from the production rerun
  script, where these splits found citizens the plain request missed. Every
  try is stored as a `DwpApiCall`; the name that matched is kept in
  `benefit_checks.name_variant` and purged with its other personal data.
- The citizen record fetched after a match is checked against the person sent
  (date of birth, last name, NI number when both sides have one). A mismatch
  is a no match, recorded as a `verify_citizen` call. Why: DWP also returns
  non-exact matches and nothing confirmed who the guid belonged to.

## 2026-10-08 (rst-7882-dwp-mi-report)

### Changed

- Raw data, applications-by-court and Power BI exports: six DWP benefit check
  columns (response, errors, date of death, benefit type, benefit status, take
  home pay) as the last columns, from the latest check per application; 'LAA' for checks made
  through the old checker, 'N/A' otherwise. Shared in `BenefitCheckColumns`.
  The columns only appear once `DWP_API_ENABLED` is on, so staff do not see
  them before the DWP check goes live.
- The check now stores what the decision used (`checker`, `benefit_types`,
  `claim_status`, `take_home_pay`) so the export reads columns, not the stored
  DWP JSON. Older checks are not backfilled.
- `DwpApiCallsPurgeJob` removes the stored DWP response and the personal
  details in the request once a call is older than
  `dwp_api_calls_purge.months_ago` (6; env `DWP_API_CALLS_PURGE_MONTHS`),
  keeping the endpoint, status, dates and the claims request (guid and date
  window). Scheduled like the other purges, see README.

## 2026-10-07 (rst-8412-date-of-death)

### Changed

- The DWP check now fetches the citizen record after every match, applicant
  or partner, before the claims (match -> citizen -> claims), and carries on
  with the guid DWP hands back with it. A missing citizen record is not a
  failure; any other error on that call is, like the claims call.
- Date of death: a date on the citizen record that is on or before the
  application date (submitted, received or fee paid) is stored in
  `benefit_checks.date_of_death` and makes the check No with
  `date_of_death_flagged`, whatever the claims say; the claims are still
  fetched and stored. Otherwise the RST-8365 rules decide as before.
- `DwpApiClient` split for readability: token handling in `DwpApiConnection`,
  call storage in `DwpApiCallRecorder`, one `call_dwp` helper for every DWP
  call. No behaviour change.

## 2026-10-05 (rst-8365-benefit-types)

### Changed

- RST-8365: a DWP claim now counts only for a listed benefit (UC, Pension
  Credit, Income Support, income-based ESA/JSA), with a `live` award in the
  date window paying over £0; UC also needs take home pay under £500.
  Superseded awards are ignored as replaced versions of a period.
- `benefit_checks.claim_decision_reasoning` stores the reason that decided
  the DWP check (see `ClaimsDecision`), so staff can see why it passed or failed.

## 2026-10-05 (rst-8363-date-in-query)

### Changed

- With `DWP_API_ENABLED` on, a married applicant no longer needs an NI number
  for the partner details page (`Applicant#partner_details_allowed?`). The
  RST-7092 limit still applies when the flag is off.
- Summary pages show partner rows whenever partner data exists, regardless of
  the applicant's NI number or the flag.
- The paper Personal details postcode still accepts a space ("AB12 5AJ") but
  is now stored without it ("AB125AJ").
- `BenefitCheckers::ClaimsDecision` now counts a claim with no status of its
  own when one of its awards is `live`: DWP returned an ESA claim in that shape
  and it was wrongly assessed as No. A claim's own status still wins when present.

## 2026-09-30 (dwp-phase-2)

### Changed

- Renamed `BenefitCheckers::RealApiClient` to `LaaProxyApiClient`: it calls the
  LAA benefit-check proxy, and "real" wrongly suggested the direct DWP client.
- DWP claims calls now send an effective date window, applicant and partner
  alike: `BenefitCheckers::EffectiveDates` ends it at the fee-paid date (refund),
  submission date (online) or date received (paper), starting five weeks
  earlier on the Monday. No window when the application has no date.
- `BenefitCheckers::ClaimsDecision` checks every returned claim, not just the
  first, and counts one when its status is on-benefits and it was live inside
  the date window.
## 2026-10-14 (rcov-revert)

- simplecov re-pinned to `~> 0.22.0` (from 1.3.2): SonarCloud reported 0% coverage on every PR since the 1.x bump in gem-updates-v74, so CI failed the coverage gate.

## 2026-10-13 (gem-updates-v75)

### Changed

- Updated sentry 7.0.0 → 7.1.0 (Rails structured logging now off by default,
  never enabled here; redirects no longer excluded from tracing), pg 1.6.3 →
  1.7.0, rubocop 1.91.0 → 1.92.0 and rubocop-rspec_rails 2.32.0 → 2.33.0.
  Its new `RSpecRails/ReceivePerformLater` cop is disabled in .rubocop.yml:
  the suite runs ActiveJob inline, so the report controller specs stub
  `perform_later`.
- Routine bumps: brakeman, image_processing, listen, bullet, selenium-webdriver,
  capybara-playwright-driver, playwright (gem and npm), test-prof, uri, webmock,
  simplecov, sass and ten transitive gems.

### Known issues

- No open advisories.
- devise_invitable 2.0.14 reverted: its `invitation_instructions` now comes via
  `Devise::Mailers::Helpers`, which NotifyMailer lacks, so a bare `User#invite!`
  raises. Add that method to NotifyMailer before retrying.
- Held: azure-blob 0.9.0 (pin edit, two days old), cucumber 12 and json 3 (majors).

## 2026-09-28 (rst-8603-guides)

- Added "Income check guidance" tile on the staff guides page.
## 2026-09-29 (rst-8614-display-banner)

### Changed

- The HMRC checker banner now shows on the sign-in page alongside the DWP one,
  so staff see both service states before logging in.
## 2026-09-29 (gem-updates-v74)

### Changed

- Updated Rails 8.1.3.1 → 8.1.4 (bug-fix release; adds json 3.0 compatibility)
- Updated @rails/actiontext 8.1.301 → 8.1.400 (paired with the Rails bump)
- Updated devise_invitable 2.0.12 → 2.0.13
- Updated capybara-playwright-driver 0.5.10 → 0.5.12
- Updated rdoc 8.0.0 → 8.1.0 (transitive)
- Updated mime-types-data 3.2026.0921 → 3.2026.0922 (transitive)
- Updated accessible-autocomplete 3.0.1 → 3.0.2 (visually-hidden iOS suffix
  fix when CSP blocks inline styles; the class ships in the imported dist CSS)
- Updated sass 1.104.1 → 1.105.0
- Updated simplecov 0.22.0 → 1.3.1; pin dropped now that SonarCloud's Ruby
  sensor accepts the 1.x coverage.json (sonar-ruby 1.25, RUBY-188)

### Known issues

- No open advisories in bundle-audit or yarn npm audit.
- regexp_parser 2.12.0 → 2.13.1 held: released the day before this run and
  2.13.0 is a large performance rewrite; revisit next run.
- json 2.21.2 → 3.0.2 held: major bump, needs its own review now that Rails
  8.1.4 supports it.
- cucumber-*, diff-lcs, marcel, multi_test majors are constrained by their
  parent gems and were not proposed.

## 2026-09-28 (rst-8603-guides)

### Changed

- Updated redis 5.4.1 → 6.0.0. It now speaks RESP3 by default and falls back
  to RESP2 on older servers; `PathStorage` only uses GET/SET, whose return
  values are unchanged, so no `protocol: 2` override was needed.
- Removed mock_redis: its latest release (0.55.0) still pins redis `~> 5` and
  blocked the update. Replaced by a small in-memory `FakeRedis` in
  `spec/support`, shared with the Cucumber suite.
## 2026-09-23 (rst-7881-postcode)

- Optional UK postcode on the paper Personal details page (only when `DWP_API_ENABLED` is on), shown when present on check details, summary and processed pages for paper and online applications; paper DWP checks and the raw data export use it.
- NI/HO/postcode normalisation extracted to `PersonalDetailsFormatter`, shared by the applicant form, partner form and `Applicant` model.
- DWP client no longer hands an expired cached token to the gem, and on a 401 drops the cached token and retries once; previously either state failed every check on that process until restart. Failed connections and rejected calls are now recorded on the benefit check and in `dwp_api_calls`.

## 2026-09-22 (rst-8579-benefit-result-copy)

### Changed

- Benefits section on all summary pages, both schemes: new "DWP check
  passed" row (Yes/No, no Change link) above "Correct evidence provided",
  which now shows the staff paper evidence answer only when the DWP check
  did not pass. A staff answer with no DWP check counts as "No".
- Pre-UCD evidence, part payment, processed and deleted pages now use
  `Views::Overview::Benefits` like the post-UCD pages; the unused
  `paper_evidence` presenter method is removed.
- The "Benefits declared in application" Change link had a missing
  translation in its hidden label; the Cucumber summary feature now uses it
  to reach the benefits page instead of the evidence row link.

## 2026-09-21 (gem-updates-v73)

### Changed

- Updated Ruby 4.0.6 → 4.0.7 (.ruby-version, Gemfile, Dockerfile base image, Jenkinsfile_CNP, Jenkinsfile_nightly, README)
- Updated axe-core-api 4.12.0 → 4.13.0
- Updated pg_search 2.3.8 → 2.4.0 (now requires activerecord >= 8.0; we are on 8.1)
- Updated rubocop 1.90.0 → 1.91.0 (no new offences)
- Updated rubocop-rails 2.37.0 → 2.38.0 (no new offences)
- Updated selenium-webdriver 4.48.0 → 4.49.0
- Updated parallel_tests 5.7.0 → 5.8.0
- Updated faraday 2.14.3 → 2.14.4
- Updated rubyzip 3.6.0 → 3.7.0
- Updated slim-rails 4.0.0 → 4.0.1
- Updated net-imap 0.6.6 → 0.6.7 (transitive)
- Updated jwt 3.2.0 → 3.3.0 (transitive)
- Updated msgpack 1.8.4 → 1.8.5 (transitive)
- Updated playwright-ruby-client 1.62.0 → 1.63.0 (transitive)
- Updated bigdecimal 4.1.2 → 4.1.3 (transitive)
- Updated fugit 1.13.0 → 1.14.0 (transitive)
- Updated notifications-ruby-client 6.4.0 → 6.5.1 (transitive)
- Updated io-console 0.9.2 → 0.9.4 (transitive)
- Updated net-protocol 0.3.0 → 0.4.0 (transitive)
- Updated unicode-display_width 3.2.0 → 3.3.0 and unicode-emoji 4.2.0 → 4.3.0 (transitive)
- Updated mime-types-data 3.2026.0701 → 3.2026.0921 (transitive)
- Updated govuk-frontend 6.5.0 → 6.5.1
- Updated sass 1.104.0 → 1.104.1
- Updated webpack 5.110.3 → 5.111.1
- Updated jest and jest-environment-jsdom 30.5.1 → 30.5.2

### Known issues

- redis 5.4.1 → 6.0.0 held: major bump, needs its own review.
- simplecov stays at ~> 0.22.0 (1.x breaks the SonarQube coverage report).
- cucumber-*, diff-lcs, json, marcel, multi_test majors are constrained by
  their parent gems and were not proposed.
## 2026-09-16 (rst-8578-benefit-summary)

### Fixed

- Benefits showed "Failed" when a DWP check passed after an earlier "no paper
  evidence" answer. Both result views now use one precedence: manager's
  decision, DWP "Yes", paper evidence answer, failed check.
- A paper benefit application with no NI number failed outright because no
  check could run. `allow_benefit_check_override?` now offers the paper
  evidence page when there is no check, and only for benefits applications.

## 2026-09-15 (rst-8574-appeal-flag)

### Added

- `APPEAL_ENABLED` env switch (`Settings.appeal_enabled`, `appeal_available?`
  helper) hides the Evidence Received (appeal) section on the processed
  application page unless set to 1/true. View only: the controller action and
  `appeal_allowed?` are untouched, so a direct POST still records the appeal.

## 2026-09-14 (rst-8282-hmrc-banner)

### Added

- HMRC checker banner on the home page, next to the DWP one. `HmrcMonitor`
  mirrors `DwpMonitor` (last 10 `HmrcCheck` rows, 25% / 50% thresholds).
  Only service-side failures count (`HmrcCheck.service_failure?`); applicant
  data problems and the local tax credit entitlement message are excluded so
  bad applicant details never trip the banner.
- No admin override and no email. Wording follows the RST-8282 wireframe; the
  amber/red box sits inside the state partial to match the DWP banner on the
  RST-8347 branch.
- RST-8289: while the HMRC banner is red, `EvidenceCheckSelector` gives new
  evidence checks `income_check_type` 'paper' instead of 'hmrc', the same path
  as an applicant without the data needed for an HMRC check. Amber does not
  change the route. Existing evidence checks already marked 'hmrc' are not
  touched, and nothing else in the HMRC flow is gated on the state.


## 2026-09-09 (rst-8264-benefit-evidence-after-failed)

### Added

- "Evidence Received" review on the processed application page for benefit
  applications that failed, recorded once per application as an `Appeal`
  (`has_one`, unique index). "Yes" sets the decision to `full`; "No" only
  records the appeal. Either answer is final.
- "Passed on re-opening benefits" column (`true`/`false`/`N/A` from the
  appeal) next to "Benefits granted?" in the raw data, applications
  by court and Power BI exports.

### Why

- `outcome` is left as the original decision and only `decision` changes, so
  the change stays visible; views read `decision` when an appeal exists.
- The original `BenefitOverride` is not touched so the processing-time
  record is preserved.
- The `benefit_overrides.reprocessed` migration from this branch's first
  commit was rolled back and deleted (never deployed) in favour of `Appeal`.

## 2026-09-08 (rst-8415-paid-date)

### Changed

- Online application refunds: the FREG fee search now picks the fee version
  in force on the date the fee was paid, read live from the new date fee paid
  fields on the edit page (e.g. paid 1/8/2026 with the current version valid
  from 2/8/2026 selects the previous version). `getDateFeePaid` in
  app/javascript/freg.js reads the on-screen `online_application_*` fields —
  the value stamped on the search field at render time goes stale once staff
  edit them; editing the date resets any selected fee and re-runs the search
  (the existing change handler already matched the new field ids). Refunds
  only: non-refund applications keep using the date received, and the
  existing refund rules (no fallback to the current version, rateable fees
  kept) apply unchanged.

## 2026-09-07

### Changed

- Updated sentry-ruby and sentry-rails 6.7.0 → 7.0.0 (major; initializer
  options in config/initializers/sentry.rb all still supported)
- Updated rubyzip 3.5.0 → 3.6.0
- Updated image_processing 2.0.3 → 2.1.0
- Updated bootsnap 1.25.0 → 1.26.0
- Updated parallel 2.1.0 → 2.2.0 (transitive)
- Updated jest 30.4.2 → 30.5.1 and jest-environment-jsdom 30.4.1 → 30.5.1
  (deferred from the 2026-09-01 run for soak time)
- Updated webpack 5.110.2 → 5.110.3
- Updated sass 1.103.1 → 1.104.0
- Updated playwright 1.62.1 → 1.63.0

### Known issues

- No open vulnerabilities: bundle-audit and yarn npm audit both clean before
  and after this run.
- redis 6.0.0 approved but still blocked: mock_redis latest (0.55.0) requires
  `redis ~> 5`; retry when mock_redis supports redis 6.
- json 2.21.2 → 3.0.0 deferred — transitive major released the day of this
  run, and confirmed breaking: it slipped into the lockfile via a dependency
  unlock during this run and activesupport 8.1's `ActiveSupport::JSON.decode`
  then failed with `ArgumentError: wrong number of arguments (given 2,
  expected 1)` on `JSON.parse` (session cookie decoding — feature specs
  caught it). Reverted to 2.21.2; do not take json 3.x until Rails supports
  its new `JSON.parse` signature.
- diff-lcs held at 1.6.2 — blocked by rspec-expectations (`< 2.0`) and
  cucumber (`~> 1.5`).
- simplecov held at `~> 0.22.0` — deliberate pin; 1.x breaks the SonarQube
  coverage report.
- cucumber-* family, marcel, multi_test newer majors remain pinned by their
  parents (cucumber, activestorage).

## 2026-09-03 (rst-8387-purge-update)

### Changed

- The personal data purge now selects applications (and standalone online
  applications) by `updated_at` instead of `created_at`
  (PersonalDataPurgeJob): any touch to a record restarts its 7-year purge
  clock, so the purge keys off last activity rather than creation.
- Purging a pending application now also closes it, so purged applications no
  longer sit forever in the staff queues. New `PendingApplicationCloser`
  (app/lib), called by `PersonalDataPurge` after purging, acts as the purge
  user (new `PURGE_USER_ID` env var → `Settings.personal_data_purge.user_id`;
  set in charts values and .env.development) and replicates the journey staff
  would have taken:
  - Waiting for evidence: the "evidence not arrived or too late" return
    journey (as in Evidence::AccuracyFailedReasonController) — the evidence
    check records `correct: false` / `incorrect_reason: 'not_arrived_or_late'`
    and resolves with outcome `return`; the application moves to processed
    with decision `none` (decision_type `evidence_check`).
  - Waiting for part payment: the "Is the part-payment ready to process?" →
    "No" flow (as in PartPaymentsController accuracy_save + summary_save) —
    the part payment records `correct: false` with the closure reason
    "Not processed in time at the time of data purge." and completes with
    outcome `none`; the application moves to processed with decision `none`
    (decision_type `part_payment`).
  Closing happens as part of `purge!`; applications in any other state, or
  pending ones without an evidence check / part payment record, are left
  untouched.
## 2026-09-02 (CI ruby version fix)

### Fixed

- .ruby-version now reads `ruby-4.0.6` (explicit rvm interpreter string)
  instead of the bare `4.0.6`. The Jenkins smoke test stage runs in a fresh
  shell where the agent's old rvm resolves the ruby from .ruby-version; it
  cannot map a bare 4.x number to an interpreter ("Unknown ruby interpreter
  version"), so no gemset was selected and bundler then failed to find the
  azure_env_secrets git checkout ("is not yet checked out") — a symptom, not
  a missing bundle install. The install step already used the explicit string
  (Jenkinsfile_CNP), which is why only later stages failed. Gemfile's
  `ruby '4.0.6'` is unaffected (it does not read the file).

## 2026-09-02 (FREG FEE0001 filter)

### Changed

- The FREG fee search no longer returns FEE0001. It is FREG's test fee
  ("Test flat fee for development"), so it must never be offered to staff,
  yet it matched searches by code, amount, service or jurisdiction like any
  real fee. `findMatches` in app/javascript/freg.js now drops codes listed in
  `EXCLUDED_FEE_CODES` before any matching; add future codes there.

## 2026-09-01

### Changed

- Updated rubocop 1.89.0 → 1.90.0. Its tightened `Layout/ExtraSpacing` cop
  led to whitespace fixes in 4 spec files; its new `Style/DirectiveScope` cop
  is disabled in .rubocop.yml (we keep disable/enable pairs).
- Updated rubyzip 3.4.1 → 3.5.0
- Updated bullet 8.1.3 → 8.2.0
- Updated webmock 3.26.2 → 3.26.4
- Updated selenium-webdriver 4.47.0 → 4.48.0
- Updated responders 3.2.0 → 3.2.1 (transitive)
- Updated net-protocol 0.2.2 → 0.3.0 (transitive)
- Updated et-orbi 1.4.1 → 1.4.2 (transitive)
- Updated rbs 4.1.3 → 4.2.0 (transitive)
- Updated govuk-frontend 6.4.0 → 6.5.0
- Updated sass 1.102.0 → 1.103.1
- Updated webpack 5.109.2 → 5.110.2
- Updated webpack-cli 7.2.2 → 7.2.3
- Header menu spacing (app/assets/stylesheets/local/navigation.scss): the nav
  items' and service name's 15px vertical padding moved onto the container
  from tablet up, with a 10px row-gap on the list — the menu block keeps its
  outer spacing while the wrapped menu rows sit closer together. Side effect:
  the active-page underline now sits snug under the link text instead of at
  the bar's bottom edge (it hung off the item padding).

### Fixed

- Header layout regression from govuk-frontend 6.5.0: it added
  `align-items: center` to `.govuk-service-navigation__container` (for its new
  inline "end slot" feature), which vertically centered the "Help with fees"
  service name between the two rows our long nav wraps into. Restored the
  pre-6.5.0 alignment (`align-items: stretch` from tablet up) in
  app/assets/stylesheets/local/navigation.scss, next to the existing wrapper
  flex override that keeps the name and links on one line.

### Known issues

- No open vulnerabilities: bundle-audit and yarn npm audit both clean before
  and after this run.
- redis 5.4.1 → 6.0.0 deferred — major version bump, to be done as its own change.
- jest / jest-environment-jsdom 30.5.1 deferred — released the same day as this
  run (supply-chain caution); pick up next run.
- diff-lcs held at 1.6.2 — 2.0.0 approved but blocked by rspec-expectations
  (`< 2.0`) and cucumber (`~> 1.5`) constraints.
- simplecov held at `~> 0.22.0` — deliberate pin; 1.x breaks the SonarQube
  coverage report.
- cucumber-* family, marcel, multi_test newer majors exist but are transitive
  and pinned by their parents (cucumber, activestorage).

## 2026-08-25 (rst-8497-benefit-override)

### Changed

- The online flow no longer skips the benefit check when the `DwpMonitor`
  computes offline (≥ 50% of the last 10 checks failed) while the admin
  `DwpWarning` is on Auto/default. `display_paper_evidence_page?` previously
  consulted the monitor directly and went straight to the Evidence of
  benefits page, letting online applications be processed without evidence
  during an auto-detected outage with no admin decision — and diverging from
  the paper flow, which never consults the monitor. Both flows now behave
  identically: only the admin-set DWP offline state skips the check
  (`display_paper_evidence_page?` now mirrors the paper flow's
  `disable_benefit_calls?` via `DwpWarning.offline?`); the monitor only
  drives the warning banner. See docs/benefit_checker_flow.md.

### Fixed

- The online benefits page was missing the rst-8513 InvalidRequest guard that
  the paper flow already had: answering "No evidence" for an InvalidRequest
  ("surname is invalid") check sent staff to the homepage with "cannot process
  application" instead of proceeding to the summary like Undetermined.

### Changed

- Replaced the duplicated per-controller blocking logic
  (`dwp_blocks_processing?` in `BenefitOverridesController` and
  `OnlineApplicationBenefitsController`) with a shared
  `BenefitOverrideRedirection` concern (app/controllers/concerns) providing
  `benefit_override_allowed?(record, evidence_provided:)` and `take_user_home`.
  Positive semantics: true means the staff answer can be recorded and the
  application processed — DWP offline (admin warning), InvalidRequest, or
  evidence provided all allow; only an outage-type error with no evidence
  blocks. The duplication had already let the two flows drift once (the online
  controller missed the InvalidRequest guard).

## 2026-08-20 (rst-8513-bad-request)

### Changed

- DWP BadRequest responses whose message is "surname is invalid" are now stored
  as `dwp_result: 'InvalidRequest'` and treated like Undetermined: DWP answered,
  the applicant's data is the problem, so it is not an outage (no monitor count,
  no rerun) and staff are not blocked. On the paper-evidence page, answering
  "No evidence" for an InvalidRequest check now processes the application with
  outcome "none" (continuing to summary/declaration) instead of redirecting to
  the homepage with "cannot process application" — that redirect is meant for
  outages, where retrying later could still succeed. Guard lives in
  `BenefitOverridesController#allow_benefit_override?` via new
  `BenefitCheck#invalid_request?`.

## 2026-08-18

### Changed

- Updated Ruby 4.0.5 → 4.0.6 (.ruby-version, Gemfile, Dockerfile base image, Jenkinsfile_CNP, Jenkinsfile_nightly, README)
- Updated @rails/actiontext 8.1.300 → 8.1.301 (npm; matches actiontext gem 8.1.3.1)
- Updated bootsnap 1.24.6 → 1.25.0
- Updated brakeman 8.0.5 → 8.0.6
- Updated io-console 0.8.2 → 0.9.2
- Updated pg_search 2.3.7 → 2.3.8
- Updated rack 3.2.6 → 3.2.7
- Updated rbs 4.1.2 → 4.1.3
- Updated rubocop-performance 1.26.1 → 1.27.0
- Updated rubocop-rails 2.36.0 → 2.37.0
- Updated selenium-webdriver 4.46.0 → 4.47.0
- Updated temple 0.10.6 → 0.10.7
- Updated tilt 2.8.0 → 2.9.0
- Updated Yarn 4.17.1 → 4.18.0 (`packageManager` in package.json; Corepack picks it up)

### Known issues

- redis 6.0.0 not applied: `mock_redis` (latest 0.55.0) still requires `redis ~> 5`.
- cucumber-* / diff-lcs / multi_test majors not applied: pinned by cucumber 11.1.1 (latest).
- simplecov held at ~> 0.22.0 deliberately (1.x breaks SonarQube coverage report).

## [Unreleased]
## rst-8317-export-update — 2026-08-13

### Changed

- Exports: pre-UCD evidence checks predate the `income_check_type` field, so it is
  blank on those rows even though every pre-UCD income check was done on paper. The
  "DB income check type" column in the raw data, applications-by-court and Power BI
  exports now reports `paper` when the application is pre-UCD (calculation scheme
  blank or `prior_q4_23`) and the evidence check's `income_check_type` is NULL.
  Rows without an evidence check, and post-UCD blanks, are unchanged.

## rst-8490-frontend-updates — 2026-08-10

### Added

- Re-introduced the DWP offline override, as used during the May–Nov 2025 DWP outage
  (originally ebf92a09/574d8480/4e88da81, reversed by 6e758f19). When the admin-set
  `DwpWarning` state is `offline`: no benefit checks are sent to DWP (paper flow
  already skipped them; `OnlineBenefitCheckRunner` — including the rerun job — now
  skips too), and staff are no longer blocked from processing: the paper-evidence
  page processes even when the answer is "no evidence" (previously kicked back to
  the homepage with "cannot process application"), and the online-application
  benefits page proceeds to the summary instead of redirecting home. Staff decisions
  are recorded via the existing `benefits_override`/`dwp_manual_decision` fields.
  New `DwpWarning.offline?` replaces the duplicated
  `DwpWarning.order(id: :desc).first&.check_state == …` checks.
- The online "Evidence of benefits" page's outage banner ("Due to the benefits
  checker being down…") now keys off `dwp_checker_state` (admin `DwpWarning`
  override with `DwpMonitor` fallback) instead of raw `DwpMonitor`. Under the
  offline override no checks are sent, so the monitor never trips and the banner
  would not have shown; the paper benefits page already used `dwp_checker_state`.
  `dwp_checker_state` is now exposed as a view helper. The banner is now a single
  block — bold "DWP evidence check is disabled" heading plus the supporting-evidence
  sentence — and suppresses the "DWP evidence check has failed" block while offline.
  The "BEFORE PROCEEDING FURTHER…" evidence hint still renders below the banner.
- The online application check-details page now shows "Correct evidence provided"
  under "Benefits declared in application" (paper summaries already had it):
  the staff member's manual answer when one was recorded (`dwp_manual_decision`
  set — DWP offline or errored), otherwise the DWP check result; hidden when
  neither exists. A "Change" link back to the Evidence of benefits page appears
  only for manual answers. Logic lives in `Views::Overview::OnlineBenefitEvidence`.
- `ProcessApplication` now persists the manual evidence decision when completing
  an online application: previously a `BenefitOverride` was only created for
  "Yes" answers, so a "No" recorded while DWP was offline left no trace on the
  processed application. A manual "No" (`dwp_manual_decision: false`) now stores
  `BenefitOverride(correct: false)`, matching the paper flow; outcome handling
  is unchanged ("Yes" → full, "No" → none via the existing runner fallback).
  `BenefitCheckRunner#checks_allowed?` now uses the shared `DwpWarning.offline?`.

### Fixed

- Dockerfile: moved `assets:precompile` and `static_pages:generate` from the container
  CMD into the image build. Demo pods now run as a non-root user and `/home/app` is
  root-owned, so the startup-time precompile crashed with
  `Error reading app/assets/builds/application.css: permission denied` (the preceding
  `` `/home/app` is not writable. `` line is only a Bundler warning with a /tmp
  fallback). Master fails identically, confirming the environment, not a code change,
  triggered it. Also pre-created world-writable `tmp/` and `log/` (puma mkdirs
  `tmp/pids` at boot). Verified locally: the image, run as uid 1000 with no special
  permissions, boots puma to `Listening on 0.0.0.0:3000`. Side benefits: startup no
  longer runs yarn at all (the SKIP_YARN_INSTALL guard remains as defence in depth)
  and pods start faster without per-boot precompilation.

### Changed

- Updated erb 6.0.6 → 6.0.7
- Updated image_processing 2.0.2 → 2.0.3
- Updated reline 0.6.3 → 0.7.0
- Updated rubocop 1.88.2 → 1.89.0 (removed a newly redundant `rubocop:disable Style/ArrayIntersect` in `app/models/benefit_check.rb`)
- Updated sentry-rails 6.6.2 → 6.7.0
- Updated sentry-ruby 6.6.2 → 6.7.0
- Updated temple 0.10.4 → 0.10.6
- Updated govuk-frontend 6.3.0 → 6.4.0
- Updated playwright 1.61.1 → 1.62.1
- Updated sass 1.101.0 → 1.102.0
- Updated webpack 5.108.4 → 5.109.2
- Updated webpack-cli 7.2.1 → 7.2.2

### Known issues

- redis held at 5.4.1 — 6.0.0 is a major bump of a runtime dependency; needs its own ticket with a review of the 6.0 breaking changes.
- simplecov deliberately pinned at ~> 0.22.0 — 1.x breaks the SonarQube coverage report.
- cucumber-* subcomponents (cucumber-core, cucumber-gherkin, etc.), diff-lcs and multi_test show newer standalone releases but are constrained by their parent gems (cucumber 11.1.1 and rspec, both current) — no action possible or needed.
