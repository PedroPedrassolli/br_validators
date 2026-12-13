# frozen_string_literal: true

module BrValidators
  module ProcessoCNJ
    SEGMENTOS = {
      "1" => "Supremo Tribunal Federal",
      "2" => "Conselho Nacional de Justiça",
      "3" => "Superior Tribunal de Justiça",
      "4" => "Justiça Federal",
      "5" => "Justiça do Trabalho",
      "6" => "Justiça Eleitoral",
      "7" => "Justiça Militar da União",
      "8" => "Justiça dos Estados e do Distrito Federal",
      "9" => "Justiça Militar Estadual"
    }.freeze

    MASK = /[.\p{Pd}[:space:]]/

    def self.strip(value)
      BrValidators.texto(value).gsub(MASK, "")
    end

    def self.valid?(value)
      valid_stripped?(strip(value))
    end

    def self.format(value)
      numero = strip(value)
      return nil unless valid_stripped?(numero)

      "#{numero[0, 7]}-#{numero[7, 2]}.#{numero[9, 4]}.#{numero[13]}.#{numero[14, 2]}.#{numero[16, 4]}"
    end

    def self.segmento(value)
      numero = strip(value)
      valid_stripped?(numero) ? SEGMENTOS[numero[13]] : nil
    end

    def self.valid_stripped?(numero)
      return false unless numero.match?(/\A\d{20}\z/)
      return false unless SEGMENTOS.key?(numero[13])

      (numero[0, 7] + numero[9, 11] + numero[7, 2]).to_i % 97 == 1
    end

    private_class_method :valid_stripped?
  end
end
