# coding: utf-8

require 'rails_helper'

RSpec.feature 'Confirmation page for remission' do

  include Warden::Test::Helpers

  Warden.test_mode!

  let(:office) { create(:office) }
  let(:user) { create(:user, office: office) }
  let(:application) { create(:application_part_remission, office: office) }

  def visit_confirmation_page
    visit application_confirmation_path(application_id: application.id)
  end

  context 'as a signed in user' do
    before do
      dwp_api_response 'Yes'
      login_as user
    end

    context 'who has part remission' do
      let(:part_remission_copy) do
        ['Write to the applicant using the letter on this page.',
         'Store the application form in a secure location until you receive the part payment.',
         'Write the reference number on the top right corner of the paper form']
      end

      context 'after user continues to confirmation page' do
        before { visit_confirmation_page }

        scenario 'they have part remission' do
          expect(application.outcome).to eq 'part'
        end

        scenario 'the part remission copy is show' do
          part_remission_copy.each { |line| expect(page).to have_text line }
        end
      end
    end

    context 'who has full remission' do
      let(:application) { create(:application_full_remission, office: office) }
      let(:full_remission_copy) do
        ['Write the reference number on the top right corner of the paper form',
         'Copy the reference number into the case management system',
         'The applicant’s process can now be issued']
      end

      context 'after user continues to confirmation page' do
        before { visit_confirmation_page }

        scenario 'they have full remission' do
          expect(application.outcome).to eq 'full'
        end

        scenario 'the full remission copy is shown' do
          full_remission_copy.each { |line| expect(page).to have_text line }
        end
      end
    end

    context 'who has a full refund' do
      let(:application) { create(:application_full_remission, :refund, office: office) }
      let(:letter) { find('.confirmation-letter') }

      context 'without a representative' do
        before { visit_confirmation_page }

        scenario 'the applicant letter is shown' do
          expect(letter).to have_text("Dear #{application.applicant.full_name}")
          expect(letter).to have_text('We have received your refund Help with Fees application.')
          expect(letter).to have_no_text("the applicant's refund")
          expect(letter).to have_no_text('regarding')
        end
      end

      context 'from an online application without a representative' do
        # the online application builder always saves a representative, with blank names when there is none
        before do
          application.update(online_application: create(:online_application))
          create(:representative, application: application, first_name: nil, last_name: nil, organisation: nil, position: nil)
          visit_confirmation_page
        end

        scenario 'the applicant letter is shown' do
          expect(letter).to have_text("Dear #{application.applicant.full_name}")
          expect(letter).to have_text('We have received your refund Help with Fees application.')
          expect(letter).to have_no_text("the applicant's refund")
          expect(letter).to have_no_text('regarding')
        end
      end

      context 'with a representative' do
        let(:representative) { create(:representative, application: application) }

        before do
          representative
          visit_confirmation_page
        end

        scenario 'the representative letter is shown' do
          expect(letter).to have_text("Dear #{representative.first_name} #{representative.last_name} regarding #{application.applicant.full_name}")
          expect(letter).to have_text("We have received the applicant's refund Help with Fees application.")
          expect(letter).to have_no_text('We have received your refund')
        end
      end
    end

    context 'who has a part refund from an online application without a representative' do
      let(:application) { create(:application_part_remission, :refund, office: office, online_application: create(:online_application)) }
      let(:letter) { find('.confirmation-letter') }

      before do
        create(:representative, application: application, first_name: nil, last_name: nil, organisation: nil, position: nil)
        visit_confirmation_page
      end

      scenario 'the applicant letter is shown' do
        expect(letter).to have_text("Dear #{application.applicant.full_name}")
        expect(letter).to have_text('We have received your refund Help with Fees application.')
        expect(letter).to have_no_text('regarding')
      end
    end

    context 'who has no remission' do
      let(:application) { create(:application_no_remission, office: office) }
      let(:no_remission_copy) do
        ['Write the reference number on the top right corner of the paper form',
         'Copy the reference number into the case management system',
         'Write to the applicant and send back all the documents']
      end

      context 'after user continues to confirmation page' do
        before { visit_confirmation_page }

        scenario 'they have no remission' do
          expect(application.outcome).to eq 'none'
        end

        scenario 'the no remission copy is shown' do
          no_remission_copy.each { |line| expect(page).to have_text line }
        end
      end
    end

    context 'who failed on benefits' do
      let(:refund) { false }
      let(:with_representative) { false }
      let(:application) do
        traits = [:processed_state, :benefit_type]
        traits << :refund if refund
        create(:application, *traits, office: office, outcome: 'none', decision: 'none')
      end
      let(:letter) { find('.confirmation-letter') }

      before do
        create(:representative, application: application) if with_representative
        record_benefits_result
        visit_confirmation_page
      end

      shared_examples 'the benefits not received letters' do
        scenario 'on issue: the applicant letter is shown' do
          expect(letter).to have_text("Your reference: #{application.reference}")
          expect(letter).to have_text("We've received your Help with Fees application. Unfortunately, you are not eligible for help with paying the fee.")
          expect(letter).to have_text('Pay the court fee')
        end

        context 'with a refund' do
          let(:refund) { true }

          scenario 'the refund applicant letter is shown' do
            expect(letter).to have_text("Your reference: #{application.reference}")
            expect(letter).to have_text('We have received your refund Help with Fees application. Unfortunately, you are not eligible for a refund of the fee paid.')
            expect(letter).to have_no_text('no remission has been granted')
          end
        end

        context 'with a representative' do
          let(:with_representative) { true }

          scenario 'on issue: the representative letter is shown' do
            expect(letter).to have_text("regarding #{application.applicant.full_name}")
            expect(letter).to have_text("We've received your Help with Fees application. Unfortunately, the applicant is not eligible for help with paying the fee.")
            expect(letter).to have_text('The applicant needs to pay')
          end
        end

        context 'with a refund and a representative' do
          let(:refund) { true }
          let(:with_representative) { true }

          scenario 'the refund representative letter is shown' do
            expect(letter).to have_text("regarding #{application.applicant.full_name}")
            expect(letter).to have_text('We have received your refund Help with Fees application. Unfortunately, the applicant is not eligible for a refund of the fee paid.')
            expect(letter).to have_no_text('no remission has been granted')
          end
        end
      end

      context 'when DWP said No' do
        def record_benefits_result
          create(:benefit_check, :no_result, applicationable: application, benefits_valid: false)
        end

        it_behaves_like 'the benefits not received letters'
      end

      context 'when DWP was offline and there was no paper evidence' do
        def record_benefits_result
          create(:benefit_override, application: application, correct: false)
        end

        it_behaves_like 'the benefits not received letters'
      end
    end
  end
end
