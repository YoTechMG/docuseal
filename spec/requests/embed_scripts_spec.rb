# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'EmbedScripts' do
  describe 'GET /js/form.js' do
    it 'serves the YoTech embed script' do
      get embed_script_path(filename: 'form.js')

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('text/javascript')
      expect(response.body).to include('docuseal-form')
    end
  end
end