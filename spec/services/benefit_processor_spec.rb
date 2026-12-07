require 'rails_helper'

RSpec.describe BenefitProcessor do
  subject(:processor) { described_class.new(application) }

  let(:online_application) { create(:online_application) }
  let(:application) { create(:application, benefits: true, online_application: online_application, amount_to_pay: 0) }

  describe '#process!' do
    context 'when the online benefit check said yes' do
      before do
        create(:benefit_check, :yes_result, applicationable: online_application)
        processor.process!
        application.reload
      end

      it 'sets the outcome to full' do
        expect(application.outcome).to eq('full')
        expect(application.application_type).to eq('benefit')
      end
    end

    context 'when the online benefit check said no' do
      before do
        create(:benefit_check, :no_result, applicationable: online_application)
        processor.process!
        application.reload
      end

      it 'sets outcome to none and the full fee as the amount to pay' do
        expect(application.outcome).to eq('none')
        expect(application.amount_to_pay).to eq(application.detail.fee)
      end
    end
  end
end
