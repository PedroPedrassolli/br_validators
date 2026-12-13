# frozen_string_literal: true

module BrValidators
  module Digitos
    def self.soma_modulo11(texto)
      ultimo = texto.size - 1
      (0..ultimo).sum { |posicao| (texto.getbyte(ultimo - posicao) - 48) * ((posicao % 8) + 2) }
    end

    def self.modulo11(texto)
      resto = soma_modulo11(texto) % 11
      resto < 2 ? 0 : 11 - resto
    end
  end

  private_constant :Digitos
end
