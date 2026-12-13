# frozen_string_literal: true

module BrValidators
  module Telefone
    DDDS = %w[
      11 12 13 14 15 16 17 18 19
      21 22 24 27 28
      31 32 33 34 35 37 38
      41 42 43 44 45 46 47 48 49
      51 53 54 55
      61 62 63 64 65 66 67 68 69
      71 73 74 75 77 79
      81 82 83 84 85 86 87 88 89
      91 92 93 94 95 96 97 98 99
    ].freeze

    CELULAR = /\A9\d{8}\z/
    FIXO = /\A[2-5]\d{7}\z/

    MASK = /[()+.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.type(value)
      type_nacional(nacional(value))
    end

    def self.valid?(value)
      !type(value).nil?
    end

    def self.format(value)
      numero = nacional(value)
      return nil unless type_nacional(numero)

      "(#{numero[0, 2]}) #{numero[2...-4]}-#{numero[-4..]}"
    end

    def self.ddd(value)
      numero = nacional(value)
      type_nacional(numero) ? numero[0, 2] : nil
    end

    def self.type_nacional(numero)
      return nil unless numero && DDDS.include?(numero[0, 2])

      assinante = numero[2..]
      return :celular if assinante.match?(CELULAR)

      :fixo if assinante.match?(FIXO)
    end

    def self.nacional(value)
      digits = strip(value)
      return nil unless digits.match?(/\A\d+\z/)

      digits = digits.delete_prefix("55") if digits.start_with?("55") && digits.size.between?(12, 13)
      digits = digits.delete_prefix("0") if digits.start_with?("0")

      digits.size.between?(10, 11) ? digits : nil
    end

    private_class_method :type_nacional, :nacional
  end
end
