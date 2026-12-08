# Visual proof: PROOF=1 records a slowed-down video of each scenario into tmp/proof/<branch>/; see CHANGELOG.md
if ENV['PROOF'].present?
  proof_dir = Pathname(ENV.fetch('PROOF_DIR') { Rails.root.join('tmp', 'proof', `git rev-parse --abbrev-ref HEAD`.strip.tr('/', '-')) })
  FileUtils.mkdir_p(proof_dir)

  Capybara.register_driver(:playwright_proof) do |app|
    Capybara::Playwright::Driver.new(app, browser_type: :chromium, channel: 'chrome', headless: true,
                                          playwright_cli_executable_path: './node_modules/.bin/playwright',
                                          slowMo: ENV.fetch('PROOF_SLOWMO', 300).to_i,
                                          viewport: { width: 1280, height: 900 },
                                          record_video_size: { width: 1280, height: 900 })
  end
  Capybara.default_driver = :playwright_proof
  Capybara.javascript_driver = :playwright_proof

  Before do |scenario|
    name = "#{File.basename(scenario.location.file, '.feature')}-#{scenario.location.line}-#{scenario.name.parameterize}"
    page.driver.on_save_screenrecord do |video_path|
      FileUtils.cp(video_path, proof_dir.join("#{name}.webm"))
    end
    # The recorder starts late in a new browser context; warm it up so the first steps are captured.
    visit 'about:blank'
    sleep 1
  end

  # Pauses so each step's result is visible and the last frames are not cut off.
  AfterStep { sleep ENV.fetch('PROOF_PAUSE', 0.8).to_f }
  After { sleep 1.5 }
end
