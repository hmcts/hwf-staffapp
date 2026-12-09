# Help with Fees - staff facing app
[![Build Status](https://img.shields.io/github/checks-status/hmcts/hwf-staffapp/master?label=build)](https://github.com/hmcts/hwf-staffapp/commits/master)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=hwf-staffapp&metric=alert_status)](https://sonarcloud.io/project/overview?id=hwf-staffapp)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=hwf-staffapp&metric=coverage)](https://sonarcloud.io/project/overview?id=hwf-staffapp)
[![Maintainability Rating](https://sonarcloud.io/api/project_badges/measure?project=hwf-staffapp&metric=sqale_rating)](https://sonarcloud.io/project/overview?id=hwf-staffapp)
[![Security Rating](https://sonarcloud.io/api/project_badges/measure?project=hwf-staffapp&metric=security_rating)](https://sonarcloud.io/project/overview?id=hwf-staffapp)

[![Ruby](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2Fhmcts%2Fhwf-staffapp%2Fmaster%2F.ruby-version&search=%28%3F%3Aruby-%29%3F%28%5Cd%2B%5C.%5Cd%2B%5C.%5Cd%2B%29&replace=%241&label=ruby&color=CC342D&logo=ruby&logoColor=white)](.ruby-version)
[![Rails](https://img.shields.io/badge/dynamic/regex?url=https%3A%2F%2Fraw.githubusercontent.com%2Fhmcts%2Fhwf-staffapp%2Fmaster%2FGemfile.lock&search=%5Cn%20%20%20%20rails%20%5C%28%28%5B%5Cw.-%5D%2B%29%5C%29&replace=%241&label=rails&color=CC0000&logo=rubyonrails&logoColor=white)](Gemfile.lock)
[![Renovate](https://img.shields.io/badge/renovate-enabled-brightgreen?logo=renovatebot)](renovate.json)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Overview

This app is used by staff in the courts and tribunals to enter data regarding help with fees applications,
record the decision, and collect statistics.

## Project Standards

- Authentications via Devise / CanCanCan
- Rspec features, not cucumber
- Slim templating language
- JavaScript in preference to Coffeescript
- Propshaft instead of Sprotckets = https://github.com/rails/propshaft?tab=readme-ov-file

## Data changes tracking
Ww are using paper trail for detailed data chages tracking. But when we do one off data changes we need something simpler.
That's what is the DevNote model is for. When you make changes to date via script please make a relevant record in DevNote so we can
track the changes in exports (like raw data). I.E.
```
Application.last.dev_notes.create(note: 're-generating reference numner - bug fix')
```

## Redis
We are using Redis for step back navigation link. You will need to run a redis-server in order
for the application to work correctly.
We are using mock_redis in rspec to make it work it tests.

## Feature switching
Model FeatureSwitching have following attributes:
feature_key, activation_time, office_id, enabled. When apply you can "schedule" a feature to be active from a certain date or for
specific office. Feature switching table is managed manually from a rails console for now.

## Active Feature flag for post UCD changes
Run this in your localhost to enable UCD changes:
FeatureSwitching.create(feature_key: 'band_calculation', enabled: true)


## N+1 queries debugging
There is a gem called Bullet. If you want to check N+1 queries in development mode, you can uncomment
Bullet related lines in development.rb


## Delayed CRON Jobs (delayed_cron_job)
We need to keep an eye on the results of DWP checks. When the API is down the service will disable
benefit related applications. Then we re-run failed checks in 10 minutes intervals to see if the
API is back again. We are not using standard CRON table because Kubernetes have a bug. So we are using
delayed cron job that has the schedule in DB table. These tasks are checked by

```rake jobs:work```

that needs to run on the background, currently set up in rub.sh :
```rake jobs:work &```



## Delayed jobs for BenefitChecks
To set it up (if there is no record in DB) run this in rails console:
```BenefitCheckRerunJob.delay(cron: '*/10 * * * *').perform_now```

## Delayed jobs for DWP offline notification
Runs every 5 minutes. Emails are throttled like the HMRC ones below and a "back online" email is sent on recovery - see CHANGELOG.md (rst-8817)
```DwpReportStatusJob.delay(cron: '*/5 * * * *').perform_now```

## Delayed jobs for HMRC offline notification
Runs every 5 minutes, same as the DWP one. Emails are throttled (3 at 5-minute gaps, then every 30 minutes) and a "back online" email is sent on recovery - see CHANGELOG.md (rst-8807)
```HmrcReportStatusJob.delay(cron: '*/5 * * * *').perform_now```

## Delayed jobs for HMRC data purge
Runs 10 minutes past midnight
```HmrcDataPurgeJob.delay(cron: '10 0 * * *').perform_now```

## Delayed jobs for DWP API calls purge
Runs every day at 2am; removes the stored DWP request and response JSON older than `Settings.dwp_api_calls_purge.months_ago` (6)
```DwpApiCallsPurgeJob.delay(cron: '0 2 * * *').perform_now```

## Delayed jobs for Personal data purge
Runs every day at 1am
```PersonalDataPurgeJob.delay(cron: '0 1 * * *').perform_now```

## Delayed jobs for Abandoned Application data purge
Runs every day at 1am
```AbandonedApplicationPurgeJob.delay(cron: '0 1 * * *').perform_now```

## Delayed jobs for Old export file data purge
Runs every day at 2am
```OldFileExportPurgeJob.delay(cron: '0 2 * * *').perform_now```

## Front end library
You will need to install govuk-frontend library
```
yarn install
```

## Update existing frontend libraries
```
yarn upgrade --latest
```

## CSS + JS updates
We are now using propshaft, cssbundling-rails and jsbundling-rails. You will need to run
```
yarn build:css --watch
yarn build --watch
```
to build your assets you localhost for the first time. Then everytime you are toding any changes to JS or CSS.


Mimemagic gem has a dependency so you need to install this on your machine first
```brew install shared-mime-info.```

#### Creating initial user
There is a rake task that takes email, password and role

```
rake user:create
```

If you want to add any custom options, use the below as an example:

```
rake "user:create[user@hmcts.net, 12345678900, admin, name]"
```
__Note:__ the quotes around the task are important!

#### Run an applicants report for a finacial year

There is a rake task that creates the report

```
rake "reports:applicants[2021, 2022]"
```
this will generate a zip file applicants-2021-2022-fy.csv.zip

#### Run raw data extract for longer timescale

There is a rake task that creates the report

```
rake "reports:raw_data_extract[2021-01-01, 2022-12-31]"
```
this will generate a zip file raw_data-1-1-2021-31-12-2022.csv.zip

## Docker image on local

To be able to pull the image locally you either have to log in via
```az acr login --name hmctsprod --subscription DCD-CNP-PROD```

or you can just remove the path from the image line ie:

```
FROM hmctsprod.azurecr.io/imported/library/ruby:4.0.10-alpine3.23
```
to
```
FROM ruby:4.0.10-alpine3.23
```

### Docker image on Jenkins/Azure
In theory when there is a new ruby available and the local image build works
you should be ablet to push it to with new path to ecr. Jenkins should pull the image from original and then
store/cache it.


## Testing
### Feature tests

See the [feature testing README](/features/README.md).

### Benefit Check mock call
I added mock benefit check call. It's not mocking the call itself; it's just using a different library To generate request/response.
This is for testing on demo environments, AAT, and preview. So we can test the normal benefit check flow without calling the actual benefit_checker.
For now, there are 4 responses. If you are going to match one of these three National Insurance numbers, you will get the following responses.
Yes - Full outcome - NI number: 'SN789654A'
No - None outcome - NI number: 'SN789654B'
Undetermined - None outcome - NI number: 'SN789654C'

To turn this on you need to have a FAKE_BENEFIT_CHECK='true' set up in your env.


#### Running MiniTest tests
MiniTest tests live in the `test/` directory. Run them with:
```
bundle exec rails test test/helpers/home_helper_test.rb
```

To run a single test, use `-n` with a regex. Rails converts `test 'some test name'` into a method
called `test_some_test_name` (spaces become underscores), so you can match against that:
```
bundle exec rails test test/helpers/home_helper_test.rb -n /partner_hmrc/
```

Note: the `file:line` syntax does not work with Minitest 6.

#### Run tests in parallel
Create the test databases (`fr-staffapp_test`, `fr-staffapp_test2`, ...) and load the schema. Use these
rather than `parallel:setup`, which runs `db:setup` and so loads `db/seeds.rb` into every test database.
`lib/tasks/test.rake` runs 4 processes, so pass `[4]` to match:
```
RAILS_ENV=test bundle exec rake "parallel:create[4]" "parallel:load_schema[4]"
```

After a new migration, update them with
```
RAILS_ENV=test bundle exec rake "parallel:prepare[4]"
```

See the [parallel_tests guide](https://github.com/grosser/parallel_tests#setup-environment-from-scratch-create-db-and-loads-schema-useful-for-ci) for more.

Run the specs in parallel
```
RAILS_ENV=test bundle exec rake parallel:spec
```

Run the cucumber features in parallel
```
CAPYBARA_SERVER_PORT=random bundle exec rake parallel:features
```

#### Cucumber test report
Cucumber report is enabled now. At the end of the test run you should see a link to a website.
When you run tests in parallel it will generate report per process so if you want to see one report only you should
run test directly without parallel functionality.

### Smoke test ###
Smoke tests are set up to run on CI not on local but if you want to do it on local
you can run it as
```
cucumber -p smoke
```
but before you do update this setup in capybara_driver_helper.rb

```
# Uncomment and set to your test URL to run tests against localhost
# ENV['TEST_URL'] = 'http://localhost:3000/'

if ENV['TEST_URL'] && ENV['RUN_SMOKE_TESTS'] == 'true'
  Capybara.app_host = ENV['TEST_URL']
  Capybara.run_server = false
else
```

### Fee codes loading / test
- "100" → should find FEE0001
- "250" → should find FEE0002
- "5" or "FEE0003" → should find the percentage fee
- "family" → should find FEE0004

Deployment versions trigger: 8
