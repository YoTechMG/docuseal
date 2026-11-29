# frozen_string_literal: true

module EmbedFraming
  extend ActiveSupport::Concern

  included do
    after_action :apply_embed_framing_headers
  end

  private

  def apply_embed_framing_headers
    return unless instance_of?(SubmitFormController) || instance_of?(StartFormController)

    directive = Yotech::Embed.frame_ancestors_directive
    return if directive.blank?

    response.headers.delete('X-Frame-Options')

    existing = response.headers['Content-Security-Policy'].to_s
    if existing.blank?
      response.headers['Content-Security-Policy'] = directive
      return
    end

    cleaned = existing.gsub(/\s*frame-ancestors[^;]*;?/, ' ').squeeze(' ').strip.sub(/;\s*$/, '')
    response.headers['Content-Security-Policy'] = [cleaned.presence, directive].compact.join('; ')
  end
end