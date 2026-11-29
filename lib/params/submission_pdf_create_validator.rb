# frozen_string_literal: true

module Params
  class SubmissionPdfCreateValidator < BaseValidator
    def call
      required(params, :submitters)
      required(params, :documents)
      type(params, :submitters, Array)
      type(params, :documents, Array)
      boolean(params, :send_email)
      boolean(params, :send_sms)
      type(params, :order, String)
      value_in(params, :order, %w[preserved random], allow_nil: true)

      in_path_each(params, :documents) do |doc|
        required(doc, :file)
        type(doc, :name, String)
        type(doc, :fields, Array)
      end

      in_path_each(params, :submitters) do |submitter|
        required(submitter, :role)
        required(submitter, %i[email phone])
        email_format(submitter, :email, allow_nil: true)
      end

      true
    end
  end
end