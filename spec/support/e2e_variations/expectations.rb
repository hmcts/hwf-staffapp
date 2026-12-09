# Letter checks on the application complete page - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module Expectations
    # letter: :complete for the application complete page, :return for the return and part payment pages
    LETTER_CSS = { complete: '.confirmation-letter', return: '.evidence-confirmation-letter' }.freeze

    def expect_no_letter
      LETTER_CSS.each_value { |css| expect(page).to have_no_css(css) }
    end

    # applicant_name differs by channel: online applications add the title ("Ms Anna Smith")
    def expect_applicant_letter(applicant_name, says:, does_not_say: nil, letter: :complete)
      letter = find(LETTER_CSS.fetch(letter))
      expect(letter).to have_text("Dear #{applicant_name}")
      expect(letter).to have_no_text('regarding')
      expect(letter).to have_text(says) if says
      expect(letter).to have_no_text(does_not_say) if does_not_say
    end

    def expect_representative_letter(applicant_name, says:, does_not_say: nil, letter: :complete)
      letter = find(LETTER_CSS.fetch(letter))
      expect(letter).to have_text("Dear #{REPRESENTATIVE_NAME} regarding #{applicant_name}")
      expect(letter).to have_text(says)
      expect(letter).to have_no_text(does_not_say) if does_not_say
    end
  end
end
