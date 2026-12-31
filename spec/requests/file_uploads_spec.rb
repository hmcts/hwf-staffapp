require 'rails_helper'

RSpec.describe 'File uploads' do # rubocop:disable RSpec/DescribeClass
  let(:blob) { { filename: 'test.txt', byte_size: 5, checksum: Digest::MD5.base64digest('hello'), content_type: 'text/plain' } }

  it 'does not have an upload address' do
    expect {
      post '/rails/active_storage/direct_uploads', params: { blob: blob }, as: :json
    }.not_to change(ActiveStorage::Blob, :count)
    expect(response).to have_http_status(:not_found)
  end
end
