# frozen_string_literal: true

module BrValidators
  module RENAVAM
    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      renavam = strip(value)
      valid_stripped?(renavam) ? renavam : nil
    end

    def self.valid_stripped?(renavam)
      return false unless renavam.match?(/\A\d{11}\z/)

      return false if renavam.squeeze.size == 1

      renavam[10] == Digitos.modulo11(renavam[0, 10]).to_s
    end

    private_class_method :valid_stripped?
  end
end
