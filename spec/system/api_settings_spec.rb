# frozen_string_literal: true

RSpec.describe 'API Settings' do
  let!(:account) { create(:account) }
  let!(:user) { create(:user, account:) }

  before do
    sign_in(user)
    visit settings_api_index_path
  end

  it 'shows verify signed PDF page' do
    expect(page).to have_content('API')
    token = user.access_token.token
    expect(page).to have_field('X-Auth-Token', with: token.sub(token[5..], '*' * token[5..].size))
  end

  it 'allows copying the API key without password confirmation' do
    expect(page).to have_button('Copy', exact: false)
    token = user.access_token.token
    expect(page).to have_css("masked-input[data-token='#{token}']")
  end
end
