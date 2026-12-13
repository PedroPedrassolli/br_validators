# frozen_string_literal: true

module BrValidators
  module CEP
    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      cep = strip(value)
      return nil unless valid_stripped?(cep)

      "#{cep[0, 5]}-#{cep[5, 3]}"
    end

    def self.valid_stripped?(cep)
      cep.match?(/\A\d{8}\z/) && cep != "00000000"
    end

    private_class_method :valid_stripped?
  end
end
