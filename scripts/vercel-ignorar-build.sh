#!/usr/bin/env bash

if [ "$VERCEL_ENV" != "production" ]; then
  echo "Não é produção: sem deploy (a CI já testa a página e a API)."
  exit 0
fi

if git diff --quiet HEAD^ HEAD -- api public lib vercel.json Gemfile \
  ':!lib/br_validators/consulta.rb' ':!lib/br_validators/version.rb' \
  ':!lib/br_validators/active_model.rb' ':!lib/br_validators/validators' ':!lib/br_validators/locale'; then
  echo "Nada da página, da API ou da gem mudou: sem deploy."
  exit 0
fi

echo "A página, a API ou a gem mudou: publicando."
exit 1
