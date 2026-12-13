# frozen_string_literal: true

class CnsValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::CNS
  ERROR = :cns_invalid
end
