# frozen_string_literal: true

class TelefoneValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::Telefone
  ERROR = :telefone_invalid
end
