# Visual proof: PROOF=1 records a slowed-down video of each e2e_variations scenario, like features/support/visual_proof.rb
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

  RSpec.configure do |config|
    # js: true switches the database cleaner to truncation, so the browser's server thread sees the test data
    config.define_derived_metadata(file_path: %r{spec/features/e2e_variations}) { |metadata| metadata[:js] = true }

    config.before(:each, file_path: %r{spec/features/e2e_variations}) do |example|
      Capybara.current_driver = :playwright_proof
      name = "#{File.basename(example.file_path, '_spec.rb')}-#{example.metadata[:line_number]}-" \
             "#{example.full_description.parameterize.last(80)}"
      page.driver.on_save_screenrecord do |video_path|
        FileUtils.cp(video_path, proof_dir.join("#{name}.webm"))
      end
      # The recorder starts late in a new browser context; warm it up so the first steps are captured.
      visit 'about:blank'
      sleep 1
    end

    # Keep the last page (the letter) on screen before the video ends.
    config.after(:each, file_path: %r{spec/features/e2e_variations}) do
      page.execute_script("document.querySelector('.confirmation-letter, .evidence-confirmation-letter')?.scrollIntoView()")
      sleep 2
      Capybara.use_default_driver
    end
  end
end
