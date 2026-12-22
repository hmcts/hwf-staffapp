require 'rails_helper'

RSpec.describe GuideHelper do

  describe '#knowledge_central_url' do
    it { expect(helper.knowledge_central_url).to eq 'https://justiceuk.sharepoint.com/sites/knowledgecentral/SitePages/Help-With-Fees.aspx' }
  end

  describe '#how_to_url' do
    it { expect(helper.how_to_url).to include('sourcedoc=%7B5D999F01-6E39-4EB6-8703-E3E4A0262580%7D') }
  end

  describe '#old_process_application_url' do
    it { expect(helper.old_process_application_url).to include('processing-a-help-with-fees-application.docx') }
  end

  describe '#old_evidence_checks_url' do
    it { expect(helper.old_evidence_checks_url).to include('help-with-fees-processing-evidence-job-card.pdf') }
  end

  describe '#new_process_application_url' do
    it { expect(helper.new_process_application_url).to include('d=w16e76ffee0614a44b9e095196dd137c3') }
  end

  describe '#new_evidence_checks_url' do
    it { expect(helper.new_evidence_checks_url).to include('d=wb9f4849824cd4e73b4185a24d1dca202') }
  end

  describe '#part_payment_url' do
    it { expect(helper.part_payment_url).to include('d=w030275ccc48141329be20a8e9f0fe129') }
  end
end
