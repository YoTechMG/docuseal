# frozen_string_literal: true

module Api
  class SubmissionsPdfController < ApiBaseController
    def create
      authorize!(:create, Submission)

      Params::SubmissionPdfCreateValidator.call(params)

      params[:send_email] = true unless params.key?(:send_email)
      params[:send_sms] = false unless params.key?(:send_sms)

      submissions = Submissions::CreateFromPdfDocuments.call(user: current_user, params:)

      WebhookUrls.enqueue_events(submissions, 'submission.created')
      Submissions.send_signature_requests(submissions)
      SearchEntries.enqueue_reindex(submissions)

      render json: build_create_json(submissions)
    rescue Submissions::CreateFromPdfDocuments::Error => e
      render json: { error: e.message }, status: :unprocessable_content
    rescue Submitters::NormalizeValues::BaseError, Submissions::CreateFromSubmitters::BaseError,
           Submitters::SubmitValues::ValidationError => e
      Rollbar.warning(e) if defined?(Rollbar)

      render json: { error: e.message }, status: :unprocessable_content
    end

    private

    def build_create_json(submissions)
      submissions.flat_map do |submission|
        submission.submitters.map do |s|
          Submitters::SerializeForApi.call(s, with_documents: false, with_urls: true, params:)
        end
      end
    end
  end
end