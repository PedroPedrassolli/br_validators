# frozen_string_literal: true

class BoletoValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::Boleto
  ERROR = :boleto_invalid
end
