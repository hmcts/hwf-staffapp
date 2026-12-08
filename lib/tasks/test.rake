# These tasks are needed by Jenkins pipeline

# Prints how long each CI step took, so slow runs can be traced - see CHANGELOG.md
def timed_step(name)
  started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  result = yield
  puts "== #{name} took #{(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at).round(1)}s"
  result
end

# RSpec runs in RSPEC_PROCESSES processes; each writes its own JUnit file (.rspec_parallel)
# and they are merged into the one tmp/test/rspec.xml that Jenkins reads - see CHANGELOG.md
RSPEC_PROCESSES = 4

def merge_rspec_junit_reports
  merged = Nokogiri::XML('<testsuites/>')
  Dir['tmp/test/rspec_parallel*.xml'].each do |file|
    merged.root.add_child(Nokogiri::XML(File.read(file)).root)
  end
  File.write('tmp/test/rspec.xml', merged.to_xml)
end

task test: :environment do
  rubocop_passed = timed_step('Rubocop') { system "bundle exec rubocop" }
  raise "Rubocop failed" unless rubocop_passed

  FileUtils.rm_f(Dir['tmp/test/rspec*.xml'])
  rspec_passed = timed_step('RSpec') do
    system("bundle exec parallel_rspec -n #{RSPEC_PROCESSES} --serialize-stdout --combine-stderr spec")
  end
  merge_rspec_junit_reports
  raise "Rspec testing failed #{$?}" unless rspec_passed

  puts "Running JS tests..."
  jest_passed = timed_step('Jest') { system("yarn test:ci") }
  raise "Jest testing failed #{$?}" unless jest_passed
end

namespace :test do
  # Smoke tests run against the deployed environment in TEST_URL. We only run
  # them against PR preview environments; they are skipped on AAT (and anything
  # that is not a preview) so they don't block the master-to-production deploy.
  task smoke: :environment do
    test_url = ENV['TEST_URL'].to_s

    unless test_url.include?('preview')
      puts "Skipping smoke tests - TEST_URL (#{test_url.empty? ? 'unset' : test_url}) is not a preview environment"
      next
    end

    ENV['RUN_SMOKE_TESTS'] = 'true'
    unless system "bundle exec cucumber -p smoke"
      raise "Smoke tests failed"
    end
  end

  task functional: :environment do
    ENV['RUN_SMOKE_TESTS'] = 'false'
    ENV['CUCUMBER_TIMING'] = 'true'
    # port 3000 can be taken on the shared Jenkins agent
    ENV['CAPYBARA_SERVER_PORT'] ||= 'random'
    passed = timed_step('Cucumber') do
      system "bundle exec cucumber features/ " \
             "--tags 'not @smoke and not @accessibility' " \
             "--format pretty " \
             "--format junit " \
             "--out tmp/test/cucumber-functional"
    end
    raise "Functional tests failed" unless passed

    puts "Functional test passed"
  end

  # Local-only deep profiling to find what makes the RSpec suite slow. Combines
  # RSpec's --profile (slowest examples/groups) with test-prof's FactoryProf
  # (which factories cost the most time - usually the biggest offender). Pass a
  # path to scope it, e.g. bundle exec rake test:profile[spec/features]
  desc 'Profile the RSpec suite locally (slowest examples + factory usage)'
  task :profile, [:path] => :environment do |_task, args|
    path = args[:path] || 'spec'
    ENV['TEST_PROF'] = '1'
    ENV['FPROF'] = '1'
    system("bundle exec rspec #{path} --profile 25")
  end

  task cross_browser_device: :environment do
    browsers = ['playwright_chrome', 'playwright_msedge', 'playwright_firefox', 'playwright_webkit',
                'playwright_mobile_chrome', 'playwright_mobile_webkit']
    results = {}

    browsers.each do |browser|
      puts "Running tests on #{browser}"
      env = {
        "DRIVER" => browser,
        "CAPYBARA_JS_DRIVER" => browser
      }
      results[browser] = system(env, "bundle exec cucumber features/ --tags '@javascript and not @accessibility'")
    end

    puts "\n\n"
    puts "=== Playwright Results ==="
    results.each do |browser, result|
      puts "#{browser}: #{result ? 'Passed' : 'Failed'}"
    end
  end

  task links: :environment do
    unless system("command -v lychee > /dev/null 2>&1")
      abort "Lychee is not installed or not found in PATH. See installation instructions in features/README.md"
    end

    unless system("lychee --config lychee.toml --root-dir #{Rails.public_path} " \
                  "'app/views/**/*' 'app/helpers/**/*.rb' " \
                  "'config/locales/**/*.yml' 'public/*.html'")
      abort "External links check failed"
    end
  end

  task accessibility: :environment do
    ENV['RUN_SMOKE_TESTS'] = 'false'
    if system "bundle exec cucumber accessibility/ -p accessibility"
      puts "Accessibility test passed"
    else
      raise "Accessibility tests failed"
    end
  end
end
