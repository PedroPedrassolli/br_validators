# frozen_string_literal: true

class ChaveAcessoValidator < BrValidators::DocumentValidator
  DOCUMENT = BrValidators::ChaveAcesso
  ERROR = :chave_acesso_invalid
end
