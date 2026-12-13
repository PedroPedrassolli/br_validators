# frozen_string_literal: true

module BrValidators
  module ChaveAcesso
    PATTERN = /\A\d{6}[0-9A-Z]{12}\d{26}\z/

    UFS_IBGE = %w[
      11 12 13 14 15 16 17
      21 22 23 24 25 26 27 28 29
      31 32 33 35
      41 42 43
      50 51 52 53
    ].freeze

    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "").upcase(:ascii)
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      chave = strip(value)
      return nil unless valid_stripped?(chave)

      chave.scan(/.{4}/).join(" ")
    end

    def self.modelo(value)
      chave = strip(value)
      valid_stripped?(chave) ? chave[20, 2] : nil
    end

    def self.valid_stripped?(chave)
      return false unless chave.match?(PATTERN)
      return false unless UFS_IBGE.include?(chave[0, 2]) && chave[4, 2].between?("01", "12")

      chave[43] == Digitos.modulo11(chave[0, 43]).to_s
    end

    private_class_method :valid_stripped?
  end
end
