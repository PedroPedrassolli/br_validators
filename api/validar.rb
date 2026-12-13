# frozen_string_literal: true

require "json"
require_relative "../lib/br_validators"

module ValidarApi
  DOCUMENTOS = {
    "cpf" => BrValidators::CPF,
    "cnpj" => BrValidators::CNPJ,
    "cns" => BrValidators::CNS,
    "pix" => BrValidators::Pix,
    "boleto" => BrValidators::Boleto,
    "cep" => BrValidators::CEP,
    "telefone" => BrValidators::Telefone,
    "placa" => BrValidators::Placa,
    "renavam" => BrValidators::RENAVAM,
    "titulo_eleitor" => BrValidators::TituloEleitor,
    "processo_cnj" => BrValidators::ProcessoCNJ,
    "chave_acesso" => BrValidators::ChaveAcesso
  }.freeze

  DETALHES = {
    "telefone" => :ddd,
    "titulo_eleitor" => :uf,
    "processo_cnj" => :segmento,
    "chave_acesso" => :modelo
  }.freeze

  TAMANHO_MAXIMO = 100

  def self.parametro(valor)
    valor.to_s.dup.force_encoding(Encoding::UTF_8)
  end

  def self.responder(documento, valor)
    modulo = DOCUMENTOS[documento.to_s]
    return [400, { erro: "documento deve ser um destes: #{DOCUMENTOS.keys.join(', ')}" }] unless modulo
    return [400, { erro: "valor muito longo" }] if valor.to_s.size > TAMANHO_MAXIMO

    [200, resultado(documento, modulo, valor.to_s)]
  end

  def self.resultado(documento, modulo, valor)
    {
      documento: documento,
      valido: modulo.valid?(valor),
      formatado: modulo.respond_to?(:format) ? modulo.format(valor) : nil,
      tipo: modulo.respond_to?(:type) ? modulo.type(valor) : nil,
      detalhe: DETALHES.key?(documento) ? modulo.public_send(DETALHES[documento], valor) : nil,
      caracteres: modulo.respond_to?(:strip) ? modulo.strip(valor).size : nil
    }
  end
end

Handler = proc do |request, response|
  documento = ValidarApi.parametro(request.query["documento"])
  valor = ValidarApi.parametro(request.query["valor"])
  status, corpo = ValidarApi.responder(documento, valor)
  response.status = status
  response["Content-Type"] = "application/json; charset=utf-8"
  response["Cache-Control"] = "public, max-age=0, s-maxage=86400" if status == 200
  response.body = JSON.generate(corpo)
end
