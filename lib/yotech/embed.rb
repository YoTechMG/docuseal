# frozen_string_literal: true

module Yotech
  module Embed
    ALLOWED_SCRIPT_FILES = %w[form.js builder.js].freeze
    YOTECH_ERP_ORIGINS = %w[https://yotech.mg https://www.yotech.mg].freeze

    module_function

    def framing_enabled?
      framing_origins.any? || allow_all_frames?
    end

    def allow_all_frames?
      ENV['EMBED_ALLOW_ALL_FRAMES'].to_s == 'true'
    end

    def framing_origins
      @framing_origins ||= (
        ENV.fetch('EMBED_ALLOWED_ORIGINS', '').split(/[\s,]+/) + YOTECH_ERP_ORIGINS
      ).map { |origin| origin.strip.sub(%r{\Ahttps?://erp\.yotech\.mg}i, 'https://yotech.mg') }
       .reject(&:blank?)
       .uniq
    end

    def frame_ancestors_directive
      return 'frame-ancestors *' if allow_all_frames?
      return nil if framing_origins.blank?

      "frame-ancestors 'self' #{framing_origins.join(' ')}"
    end

    def script_path(filename)
      name = filename.to_s
      name = "#{name}.js" unless name.end_with?('.js')
      return nil unless ALLOWED_SCRIPT_FILES.include?(name)

      path = Rails.root.join('public/js', name)
      path if path.file?
    end

    def app_origin
      url = Addressable::URI.parse(Docuseal::PRODUCT_URL)
      "#{url.scheme}://#{url.host}"
    rescue StandardError
      nil
    end
  end
end