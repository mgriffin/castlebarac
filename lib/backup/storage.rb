# frozen_string_literal: true

require "digest"
require "json"
require "net/http"

module Backup
  # A bunny.net storage zone, through its HTTP API. The zone's password goes
  # in the AccessKey header.
  class Storage
    def initialize(host:, zone:, password:)
      @host = host
      @zone = zone
      @password = password
    end

    # bunny.net refuses the file if it doesn't match the checksum
    def upload(file, path)
      File.open(file, "rb") do |io|
        request = Net::HTTP::Put.new(uri(path), headers.merge(
                                                  "Checksum" => Digest::SHA256.file(file).hexdigest.upcase,
                                                  "Content-Type" => "application/octet-stream",
                                                  "Content-Length" => File.size(file).to_s
                                                ))
        request.body_stream = io
        perform(request)
      end
    end

    # The backups in a folder, oldest first
    def list(folder)
      request = Net::HTTP::Get.new(uri("#{folder}/"), headers)
      response = connect { it.request(request) }
      return [] if response.is_a?(Net::HTTPNotFound)

      check(response, "GET", request.path)
      JSON.parse(response.body).filter_map { it["ObjectName"] unless it["IsDirectory"] }.grep(NAME).sort
    end

    def delete(path)
      perform(Net::HTTP::Delete.new(uri(path), headers))
    end

    def download(path, to)
      connect do |http|
        http.request(Net::HTTP::Get.new(uri(path), headers)) do |response|
          check(response, "GET", path)
          File.open(to, "wb") { |file| response.read_body { file.write(it) } }
        end
      end
    end

    # Deletes all but the newest few backups in a folder, and returns the
    # names of the ones deleted
    def prune(folder, keep:)
      old = list(folder).reverse.drop(keep)
      old.each { delete("#{folder}/#{it}") }
      old
    end

    private

    def uri(path) = URI("https://#{@host}/#{@zone}/#{path}")
    def headers = { "AccessKey" => @password }

    def connect(&)
      Net::HTTP.start(@host, 443, use_ssl: true, open_timeout: 15, read_timeout: 300, &)
    end

    def perform(request)
      response = connect { it.request(request) }
      check(response, request.method, request.path)
      response
    end

    def check(response, method, path)
      return if response.is_a?(Net::HTTPSuccess)

      raise Error, "bunny.net said #{response.code} to #{method} #{path}"
    end
  end
end
