# frozen_string_literal: true

describe 'POST /api/submissions/pdf' do
  let(:account) { create(:account, :with_testing_account) }
  let(:author) { create(:user, account:) }
  let(:pdf) { Base64.strict_encode64(Rails.root.join('spec/fixtures/sample-document.pdf').read) }

  it 'creates a submission from a PDF with explicit field areas' do
    post '/api/submissions/pdf',
         headers: { 'x-auth-token': author.access_token.token },
         params: {
           name: 'Contrat ERP',
           send_email: false,
           submitters: [
             { role: 'Client', email: 'client@example.com' },
             { role: 'YoTech', email: 'sign@yotech.mg' }
           ],
           documents: [
             {
               name: 'Contrat',
               file: pdf,
               fields: [
                 {
                   name: 'Signature Client',
                   type: 'signature',
                   role: 'Client',
                   areas: [{ x: 0.1, y: 0.8, w: 0.25, h: 0.08, page: 1 }]
                 },
                 {
                   name: 'Signature YoTech',
                   type: 'signature',
                   role: 'YoTech',
                   areas: [{ x: 0.5, y: 0.8, w: 0.25, h: 0.08, page: 1 }]
                 }
               ]
             }
           ]
         },
         as: :json

    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body).to be_an(Array)
    expect(body.size).to eq(2)
    expect(body.first['embed_src']).to include('/s/')
    template = Template.order(:id).last
    expect(template.archived_at).to be_present
    expect(template.external_id).to eq(Template::ERP_SUBMISSION_EXTERNAL_ID)
  end

  it 'accepte le jeton d’intégration de compte' do
    previous = ENV['INTEGRATION_API_TOKEN']
    ENV['INTEGRATION_API_TOKEN'] = 'account-integration-secret'
    post '/api/submissions/pdf',
           headers: { 'x-auth-token': 'account-integration-secret' },
           params: {
             name: 'Devis ERP',
             send_email: false,
             submitters: [
               { role: 'Client', email: 'client@example.com' },
               { role: 'YoTech', email: 'marie@yotech.mg' }
             ],
             documents: [
               {
                 name: 'Devis',
                 file: pdf,
                 fields: [
                   {
                     name: 'Signature Client',
                     type: 'signature',
                     role: 'Client',
                     areas: [{ x: 0.1, y: 0.8, w: 0.25, h: 0.08, page: 1 }]
                   },
                   {
                     name: 'Signature YoTech',
                     type: 'signature',
                     role: 'YoTech',
                     areas: [{ x: 0.5, y: 0.8, w: 0.25, h: 0.08, page: 1 }]
                   }
                 ]
               }
             ]
           },
           as: :json

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.size).to eq(2)
  ensure
    ENV['INTEGRATION_API_TOKEN'] = previous
  end
end