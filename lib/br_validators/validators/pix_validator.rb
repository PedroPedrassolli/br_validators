# frozen_string_literal: true

class PixValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::Pix
  ERROR = :pix_invalid
end
