# frozen_string_literal: true

module Templates
  module BuildFieldsFromApi
    VALID_FIELD_TYPES = %w[
      heading text signature initials date number image checkbox multiple file radio select
      cells stamp payment phone verification kba strikethrough
    ].freeze

    module_function

    def call(documents:, attachments_by_index:, submitters:)
      role_uuid = submitters.each_with_object({}) { |s, acc| acc[s['name']] = s['uuid'] }

      documents.each_with_index.flat_map do |doc_spec, index|
        attachment = attachments_by_index[index]
        next [] if attachment.blank?

        Array.wrap(doc_spec['fields']).filter_map do |field_spec|
          build_field(field_spec, attachment, role_uuid)
        end
      end
    end

    def build_field(field_spec, attachment, role_uuid)
      role = field_spec['role'].to_s.presence
      submitter_uuid = role_uuid[role] || role_uuid.values.first
      return if submitter_uuid.blank?

      areas = Array.wrap(field_spec['areas']).filter_map { |area| normalize_area(area, attachment) }
      return if areas.blank?

      type = field_spec['type'].to_s.presence || 'signature'
      type = 'signature' unless VALID_FIELD_TYPES.include?(type)

      {
        'uuid' => SecureRandom.uuid,
        'submitter_uuid' => submitter_uuid,
        'name' => field_spec['name'].presence || type.capitalize,
        'type' => type,
        'required' => field_spec.key?('required') ? field_spec['required'] != false : true,
        'title' => field_spec['title'],
        'description' => field_spec['description'],
        'preferences' => field_spec['preferences'].presence || {},
        'areas' => areas
      }.compact
    end

    def normalize_area(area, attachment)
      page = [area['page'].to_i - 1, 0].max
      x = area['x'].to_f
      y = area['y'].to_f
      w = area['w'].to_f
      h = area['h'].to_f

      return if w <= 0 || h <= 0

      if pixel_coordinates?(x, y, w, h)
        page_w, page_h = page_dimensions(attachment, page)
        x /= page_w
        y /= page_h
        w /= page_w
        h /= page_h
      end

      {
        'page' => page,
        'x' => x.clamp(0, 1),
        'y' => y.clamp(0, 1),
        'w' => w.clamp(0, 1),
        'h' => h.clamp(0, 1),
        'attachment_uuid' => attachment.uuid
      }
    end

    def pixel_coordinates?(x, y, w, h)
      [x, y, w, h].any? { |v| v > 1.5 }
    end

    def page_dimensions(attachment, page_index)
      preview = attachment.preview_images.find { |img| img.filename.base == page_index.to_s }
      if preview&.metadata
        [preview.metadata['width'].to_f, preview.metadata['height'].to_f]
      else
        [PdfUtils::US_LETTER_W.to_f, PdfUtils::US_LETTER_H.to_f]
      end
    end
  end
end