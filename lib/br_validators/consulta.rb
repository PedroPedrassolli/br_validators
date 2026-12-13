# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require_relative "documentos"

module BrValidators
  module Consulta
    BASE = "https://brasilapi.com.br/api"

    TIMEOUT = 5

    class Erro < StandardError; end

    class << self
      attr_writer :cliente

      def cliente
        @cliente ||= HTTP
      end
    end

    def self.cep(valor)
      return nil unless CEP.valid?(valor)

      buscar("/cep/v1/#{CEP.strip(valor)}")
    end

    def self.cnpj(valor)
      return nil unless CNPJ.valid?(valor)

      buscar("/cnpj/v1/#{CNPJ.strip(valor)}")
    end

    def self.banco(codigo)
      codigo = BrValidators.texto(codigo).strip
      return nil unless codigo.match?(/\A\d{1,3}\z/)

      buscar("/banks/v1/#{codigo.to_i}")
    end

    def self.ddd(valor)
      ddd = BrValidators.texto(valor).strip
      return nil unless Telefone::DDDS.include?(ddd)

      buscar("/ddd/v1/#{ddd}")
    end

    def self.buscar(caminho)
      status, corpo = cliente.get(URI("#{BASE}#{caminho}"))
      case status
      when 200 then objeto(corpo, caminho)
      when 400, 404 then nil
      else raise Erro, "A BrasilAPI respondeu #{status} em #{caminho}."
      end
    rescue JSON::ParserError
      raise Erro, "A BrasilAPI respondeu algo que não é JSON em #{caminho}."
    end

    def self.objeto(corpo, caminho)
      dados = JSON.parse(corpo.to_s.dup.force_encoding(Encoding::UTF_8).scrub)
      return dados if dados.is_a?(Hash)

      raise Erro, "A BrasilAPI respondeu algo que não é um objeto JSON em #{caminho}."
    end

    private_class_method :buscar, :objeto

    module HTTP
      HEADERS = { "Accept" => "application/json", "User-Agent" => "br_validators/#{VERSION}" }.freeze

      ERROS_DE_REDE = [
        Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError,
        Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Net::ProtocolError
      ].freeze

      def self.get(uri)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"
        http.open_timeout = TIMEOUT
        http.read_timeout = TIMEOUT
        resposta = http.get(uri.request_uri, HEADERS)
        [resposta.code.to_i, resposta.body]
      rescue *ERROS_DE_REDE => e
        raise Erro, "Não deu para falar com a BrasilAPI (#{e.class})."
      end
    end
  end
end
