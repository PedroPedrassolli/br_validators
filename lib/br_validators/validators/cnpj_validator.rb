# frozen_string_literal: true

class CnpjValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::CNPJ
  ERROR = :cnpj_invalid
end
