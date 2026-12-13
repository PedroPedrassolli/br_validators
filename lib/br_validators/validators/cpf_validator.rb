# frozen_string_literal: true

class CpfValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::CPF
  ERROR = :cpf_invalid
end
