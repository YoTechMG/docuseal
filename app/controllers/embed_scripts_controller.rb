# frozen_string_literal: true

class EmbedScriptsController < ActionController::Metal
  CACHE_MAX_AGE = 1.day.to_i

  def show
    path = Yotech::Embed.script_path(params[:filename])

    unless path
      self.status = 404
      self.response_body = "// embed script not found\n"
      headers['Content-Type'] = 'application/javascript'
      return
    end

    headers['Content-Type'] = 'application/javascript'
    headers['Cache-Control'] = "public, max-age=#{CACHE_MAX_AGE}"
    headers['Access-Control-Allow-Origin'] = '*' if request.get_header('HTTP_ORIGIN').present?

    self.response_body = File.read(path)
    self.status = 200
  end
end