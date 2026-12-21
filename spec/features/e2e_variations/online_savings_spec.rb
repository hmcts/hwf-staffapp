require 'rails_helper'

# Savings over the limit: always a none outcome, whatever the income (fee £300)
RSpec.feature 'E2E variations: online application, savings route' do
  include E2eVariations::CommonSteps
  include E2eVariations::OnlineSteps
  include E2eVariations::Expectations

  let(:applicant_name) { 'Ms Anna Smith' }

  before { sign_in_staff }

  context 'none outcome (savings £16,000 or more)' do
    context 'not a refund' do
      scenario 'signed by the applicant: applicant over savings letter', qa: 'H5' do
        process_online_application(savings: :over_limit, income: 1000, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: ['This is because you have more than the maximum amount of savings and investments allowed.',
                                       'Your savings and investments total'],
                                does_not_say: 'the applicant has more than the maximum amount of savings')
      end

      scenario 'signed by a representative: representative over savings letter', qa: 'I5' do
        process_online_application(savings: :over_limit, income: 1000, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'This is because the applicant has more than the maximum amount of savings and investments allowed.')
      end
    end

    context 'refund' do
      scenario 'signed by the applicant: applicant refund not eligible letter', qa: 'H6' do
        process_online_application(savings: :over_limit, income: 1000, refund: true, signed_by: :applicant)

        expect(page).to have_text('Not eligible for help with fees')
        expect_applicant_letter(applicant_name,
                                says: 'meaning that you are not eligible for a refund of the fee paid',
                                does_not_say: 'meaning that the applicant is not eligible for a refund of the fee paid')
      end

      scenario 'signed by a representative: representative refund not eligible letter', qa: 'I6' do
        process_online_application(savings: :over_limit, income: 1000, refund: true, signed_by: :representative)

        expect(page).to have_text('Not eligible for help with fees')
        expect_representative_letter(applicant_name,
                                     says: 'meaning that the applicant is not eligible for a refund of the fee paid')
      end
    end
  end
end
