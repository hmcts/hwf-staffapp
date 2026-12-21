# Letter checks; scenarios tagged qa: 'F1' cover that row of the RST-8885 QA sheet - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module Expectations
    # letter: :complete for the application complete page, :return for the return and part payment pages
    LETTER_CSS = { complete: '.confirmation-letter', return: '.evidence-confirmation-letter' }.freeze

    def expect_no_letter
      LETTER_CSS.each_value { |css| expect(page).to have_no_css(css) }
    end

    def expect_letter_to_say(text, letter: :complete)
      expect(find(LETTER_CSS.fetch(letter))).to have_text(text)
    end

    # The date the evidence was due, e.g. 13 January 2027
    def expect_due_date_in_bold
      expect(find(LETTER_CSS.fetch(:return))).to have_css('strong', text: /\A\d{1,2} [A-Z][a-z]+ \d{4}\z/)
    end

    # applicant_name differs by channel: online applications add the title ("Ms Anna Smith")
    def expect_applicant_letter(applicant_name, says:, does_not_say: nil, letter: :complete)
      letter = find(LETTER_CSS.fetch(letter))
      expect(letter).to have_text("Dear #{applicant_name}")
      expect(letter).to have_no_text('regarding')
      Array(says).each { |text| expect(letter).to have_text(text) }
      expect(letter).to have_no_text(does_not_say) if does_not_say
    end

    def expect_representative_letter(applicant_name, says:, does_not_say: nil, letter: :complete)
      letter = find(LETTER_CSS.fetch(letter))
      expect(letter).to have_text("Dear #{REPRESENTATIVE_NAME} regarding #{applicant_name}")
      Array(says).each { |text| expect(letter).to have_text(text) }
      expect(letter).to have_no_text(does_not_say) if does_not_say
    end
  end
end
