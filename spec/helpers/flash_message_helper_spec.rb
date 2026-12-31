require 'rails_helper'

RSpec.describe FlashMessageHelper do

  it { expect(helper).to be_a described_class }

  describe '#format_managers_contacts' do
    subject(:contacts) { helper.format_managers_contacts(managers) }

    context 'when passed a collection of Users' do
      let(:managers) { create_list(:manager, 2) }

      it 'returns a mailto link for each manager' do
        links = managers.map { |m| "<a href=\"mailto:#{m.email}\">#{m.name}</a>" }
        expect(contacts).to eql(links.join(' or '))
      end
    end

    context 'when a manager has HTML in the name and email' do
      let(:managers) { [build(:manager, name: '<img src=x>', email: '"><svg/onload=x>@justice.gov.uk')] }

      it 'escapes both' do
        html = Capybara.string(contacts)
        expect(html).to have_no_css('img, svg')
        expect(html).to have_link('<img src=x>')
      end
    end

    context 'when passed no users' do
      let(:managers) { [] }

      it { is_expected.to eql('a manager') }
    end
  end

  describe '#format_managers_combined_contacts' do
    context 'when a manager has HTML in the email' do
      let(:managers) { [build(:manager, email: "'><svg/onload=x>@justice.gov.uk")] }

      it 'escapes the email' do
        html = Capybara.string(helper.format_managers_combined_contacts(managers))
        expect(html).to have_no_css('svg')
        expect(html).to have_link('managers')
      end
    end

    context 'when not expected to start a sentence' do
      subject { helper.format_managers_combined_contacts(managers) }

      context 'when passed a collection of Users' do
        let(:managers) { create_list(:manager, 2) }
        it 'returns a single html mailto link with all managers' do
          is_expected.to eql("<a href=\"mailto:#{managers.first.email};#{managers.last.email}\">managers</a>")
        end
      end

      context 'when passed no users' do
        let(:managers) { [] }
        it 'returns a string' do
          is_expected.to eql('a manager')
        end
      end
    end

    context 'when expected to start a sentence' do
      subject { helper.format_managers_combined_contacts(managers, true) }

      context 'when passed a collection of Users' do
        let(:managers) { create_list(:manager, 2) }
        it 'returns a single html mailto link with all managers with capitalised text' do
          is_expected.to eql("<a href=\"mailto:#{managers.first.email};#{managers.last.email}\">Managers</a>")
        end
      end

      context 'when passed no users' do
        let(:managers) { [] }
        it 'returns a capitalised string' do
          is_expected.to eql('A manager')
        end
      end
    end
  end
end
