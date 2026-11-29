# frozen_string_literal: true

module Submissions
  module CreateFromPdfDocuments
    class Error < StandardError; end

    module_function

    def call(user:, params:)
      submitters_params = Array.wrap(params[:submitters])
      raise Error, 'submitters are required' if submitters_params.blank?

      documents_params = Array.wrap(params[:documents])
      raise Error, 'documents are required' if documents_params.blank?

      template = build_template(user, params)
      attachments = attach_documents!(template, documents_params)

      api_fields = Templates::BuildFieldsFromApi.call(
        documents: documents_params,
        attachments_by_index: attachments,
        submitters: template.submitters
      )

      extracted = Templates::ProcessDocument.normalize_attachment_fields(template, attachments)
      template.fields = api_fields.presence || extracted
      raise Error, 'No signing fields found — provide fields in the API or AcroForm/widgets in the PDF' if template.fields.blank?

      schema = attachments.map do |doc|
        { attachment_uuid: doc.uuid, name: FilenameUtils.basename(doc.blob.filename) }
      end

      template.update!(schema:, fields: template.fields)

      submissions_attrs = [{
        name: params[:name].presence,
        submitters: submitters_params.map(&:to_unsafe_h),
        expire_at: params[:expire_at],
        completed_redirect_url: params[:completed_redirect_url]
      }]

      submissions = Submissions.create_from_submitters(
        template:,
        user:,
        source: :api,
        submitters_order: params[:order].presence || 'preserved',
        submissions_attrs:,
        params:
      )

      template.update!(archived_at: Time.current)

      submissions
    rescue Templates::CreateAttachments::InvalidFileType, Templates::CreateAttachments::PdfEncrypted => e
      raise Error, e.message
    rescue DownloadUtils::UnableToDownload => e
      raise Error, e.message
    end

    def build_template(user, params)
      submitters = build_submitters(params[:submitters])

      template = Template.new(
        account: user.account,
        author: user,
        folder: user.account.default_template_folder,
        name: params[:name].presence || 'Document',
        source: :api,
        external_id: Template::ERP_SUBMISSION_EXTERNAL_ID,
        archived_at: Time.current,
        shared_link: false,
        fields: [],
        schema: [],
        submitters: submitters
      )

      template.save!
      template
    end

    def build_submitters(submitters_params)
      submitters_params.filter_map do |entry|
        name = entry['role'].presence || entry['name'].presence
        next if name.blank?

        { 'name' => name, 'uuid' => SecureRandom.uuid }
      end.uniq { |e| e['name'] }.tap do |list|
        raise Error, 'Each submitter must have a role' if list.blank?
      end
    end

    def attach_documents!(template, documents_params)
      documents_params.each_with_index.map do |doc_spec, index|
        file = build_uploaded_file(doc_spec, index)

        docs, = Templates::CreateAttachments.call(
          template,
          { files: [file] },
          extract_fields: doc_spec['fields'].blank?
        )

        doc = docs.first
        raise Error, "Could not process document #{doc_spec['name'] || index}" unless doc

        doc
      end
    end

    def build_uploaded_file(doc_spec, index)
      name = doc_spec['name'].presence || "document-#{index + 1}.pdf"
      bytes = decode_file(doc_spec['file'])

      tempfile = Tempfile.new(['yotech-pdf', '.pdf'])
      tempfile.binmode
      tempfile.write(bytes)
      tempfile.rewind

      ActionDispatch::Http::UploadedFile.new(
        tempfile:,
        filename: name.end_with?('.pdf') ? name : "#{name}.pdf",
        type: 'application/pdf'
      )
    end

    def decode_file(file_value)
      source = file_value.to_s
      raise Error, 'document file is required' if source.blank?

      if source.match?(%r{\Ahttps?://}i)
        DownloadUtils.call(source, validate: false).body
      else
        Base64.decode64(source.gsub(/\s/, ''))
      end
    end
  end
end