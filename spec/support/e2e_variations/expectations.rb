# Letter checks on the application complete page - see spec/support/e2e_variations/common_steps.rb
module E2eVariations
  module Expectations
    def expect_no_letter
      expect(page).to have_no_css('.confirmation-letter')
    end

    # applicant_name differs by channel: online applications add the title ("Ms Anna Smith")
    def expect_applicant_letter(applicant_name, says:, does_not_say:)
      letter = find('.confirmation-letter')
      expect(letter).to have_text("Dear #{applicant_name}")
      expect(letter).to have_no_text('regarding')
      expect(letter).to have_text(says) if says
      expect(letter).to have_no_text(does_not_say)
    end

    def expect_representative_letter(applicant_name, says:, does_not_say: nil)
      letter = find('.confirmation-letter')
      expect(letter).to have_text("Dear #{REPRESENTATIVE_NAME} regarding #{applicant_name}")
      expect(letter).to have_text(says)
      expect(letter).to have_no_text(does_not_say) if does_not_say
    end
  end
end
