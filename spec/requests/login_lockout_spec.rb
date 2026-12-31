require 'rails_helper'

RSpec.describe 'Login lockout' do # rubocop:disable RSpec/DescribeClass
  let(:user) { create(:user) }
  let(:locked_message) { I18n.t('devise.failure.locked') }

  def sign_in_with(password)
    post user_session_path, params: { user: { email: user.email, password: password } }
  end

  def fail_sign_in(times)
    times.times { sign_in_with('wrong-password') }
  end

  def signed_in?
    get user_path(user)
    response.status == 200
  end

  it 'still allows the correct password after 9 failed attempts' do
    fail_sign_in(9)
    sign_in_with('password1234')
    expect(signed_in?).to be true
  end

  it 'refuses the correct password after 10 failed attempts' do
    fail_sign_in(10)
    sign_in_with('password1234')
    expect(response.body).to include(locked_message)
    expect(signed_in?).to be false
  end

  it 'starts counting again after a successful sign in' do
    fail_sign_in(9)
    sign_in_with('password1234')
    delete destroy_user_session_path
    fail_sign_in(9)
    sign_in_with('password1234')
    expect(signed_in?).to be true
  end

  it 'keeps the account locked for 30 minutes' do
    fail_sign_in(10)
    travel 29.minutes
    sign_in_with('password1234')
    expect(signed_in?).to be false
  end

  it 'unlocks the account after 30 minutes' do
    fail_sign_in(10)
    travel 31.minutes
    sign_in_with('password1234')
    expect(signed_in?).to be true
  end

  it 'does not send an unlock email' do
    user
    expect { fail_sign_in(10) }.not_to have_enqueued_mail
  end
end
