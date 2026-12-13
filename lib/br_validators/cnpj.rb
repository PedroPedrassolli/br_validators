# frozen_string_literal: true

module BrValidators
  module CNPJ
    MASK = %r{[./\p{Pd}[:space:]]}

    PATTERN = /\A[0-9A-Z]{12}\d{2}\z/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "").upcase(:ascii)
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      cnpj = strip(value)
      return nil unless valid_stripped?(cnpj)

      "#{cnpj[0, 2]}.#{cnpj[2, 3]}.#{cnpj[5, 3]}/#{cnpj[8, 4]}-#{cnpj[12, 2]}"
    end

    def self.valid_stripped?(cnpj)
      return false unless cnpj.match?(PATTERN)

      return false if cnpj.squeeze.size == 1

      cnpj[12, 2] == check_digits(cnpj[0, 12])
    end

    def self.check_digits(base)
      first = Digitos.modulo11(base)
      second = Digitos.modulo11("#{base}#{first}")
      "#{first}#{second}"
    end

    private_class_method :valid_stripped?, :check_digits
  end
end
