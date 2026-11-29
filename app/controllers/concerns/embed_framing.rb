# frozen_string_literal: true

module EmbedFraming
  extend ActiveSupport::Concern

  included do
    after_action :apply_embed_framing_headers
  end

  private

  def apply_embed_framing_headers
    return unless Yotech::Embed.framing_enabled?

    directive = Yotech::Embed.frame_ancestors_directive
    return if directive.blank?

    response.headers.delete('X-Frame-Options')

    existing = response.headers['Content-Security-Policy'].to_s
    if existing.blank?
      response.headers['Content-Security-Policy'] = directive
    elsif existing.exclude?('frame-ancestors')
      response.headers['Content-Security-Policy'] = "#{existing}; #{directive}"
    end
  end
end