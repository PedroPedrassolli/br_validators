# frozen_string_literal: true

module BrValidators
  def self.texto(valor)
    valor.to_s.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
  end
end
