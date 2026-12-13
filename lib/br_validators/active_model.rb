# frozen_string_literal: true

require "active_model"
require_relative "documentos"

I18n.load_path += Dir[File.expand_path("locale/*.yml", __dir__)]

module BrValidators
  class DocumentValidator < ActiveModel::EachValidator
    def validate_each(record, attribute, value)
      return if self.class::DOCUMENT.valid?(value)

      record.errors.add(attribute, options[:message] || self.class::ERROR)
    end
  end
end

require_relative "validators/cpf_validator"
require_relative "validators/cnpj_validator"
require_relative "validators/cns_validator"
require_relative "validators/pix_validator"
require_relative "validators/boleto_validator"
require_relative "validators/cep_validator"
require_relative "validators/telefone_validator"
require_relative "validators/placa_validator"
require_relative "validators/renavam_validator"
require_relative "validators/titulo_eleitor_validator"
require_relative "validators/processo_cnj_validator"
require_relative "validators/chave_acesso_validator"
