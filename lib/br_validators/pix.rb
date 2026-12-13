# frozen_string_literal: true

module BrValidators
  module Pix
    MAX_LENGTH = 77

    EDGE_SPACES = /\A[[:space:]]+|[[:space:]]+\z/

    PHONE = /\A\+[1-9][0-9]\d{1,14}\z/
    EVP = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/

    EMAIL = %r{
      \A[a-z0-9.!\#$&'*+/=?^_`{|}~-]+
      @[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?
      (?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\z
    }x

    CHECKS = {
      cpf: ->(key) { key.match?(/\A\d{11}\z/) && CPF.valid?(key) },
      cnpj: ->(key) { key.match?(/\A[0-9A-Z]{12}\d{2}\z/) && CNPJ.valid?(key) },
      phone: ->(key) { key.match?(PHONE) },
      email: ->(key) { key.match?(EMAIL) },
      evp: ->(key) { key.match?(EVP) }
    }.freeze

    def self.type(value)
      key = BrValidators.texto(value).gsub(EDGE_SPACES, "")
      return nil if key.size > MAX_LENGTH

      found = CHECKS.find { |_type, check| check.call(key) }
      found&.first
    end

    def self.valid?(value)
      !type(value).nil?
    end
  end
end
