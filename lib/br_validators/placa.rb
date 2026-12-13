# frozen_string_literal: true

module BrValidators
  module Placa
    ANTIGA = /\A[A-Z]{3}\d{4}\z/
    MERCOSUL = /\A[A-Z]{3}\d[A-Z]\d{2}\z/

    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "").upcase(:ascii)
    end

    def self.type(value)
      type_stripped(strip(value))
    end

    def self.valid?(value)
      !type(value).nil?
    end

    def self.format(value)
      placa = strip(value)
      case type_stripped(placa)
      when :antiga then "#{placa[0, 3]}-#{placa[3, 4]}"
      when :mercosul then placa
      end
    end

    def self.mercosul(value)
      placa = strip(value)
      case type_stripped(placa)
      when :antiga then placa[0, 4] + ("A".ord + placa[4].to_i).chr + placa[5, 2]
      when :mercosul then placa
      end
    end

    def self.antiga(value)
      placa = strip(value)
      case type_stripped(placa)
      when :antiga then placa
      when :mercosul
        placa[0, 4] + (placa[4].ord - "A".ord).to_s + placa[5, 2] if placa[4].between?("A", "J")
      end
    end

    def self.type_stripped(placa)
      return :antiga if placa.match?(ANTIGA)

      :mercosul if placa.match?(MERCOSUL)
    end

    private_class_method :type_stripped
  end
end
