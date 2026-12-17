# Segurança

## Como avisar de uma falha

Use o aviso privado do GitHub: na aba **Security** deste repositório, clique em **Report a
vulnerability**. Só quem cuida do projeto vê o que você mandar.

Não abra issue nem conte a falha em público antes da correção.

Ajuda muito mandar:

- o que dá para fazer com a falha e onde ela aparece (a gem, a página, `/api/validar` ou um
  arquivo);
- os passos para repetir;
- a correção que você sugere, se tiver uma.

É um projeto pessoal, cuidado por uma pessoa só: a resposta pode levar alguns dias.

## O que vale testar

- A gem `br_validators`, a página no ar (<https://br-validators-349061930173.southamerica-east1.run.app>), a função
  `/api/validar` e este código.
- Ficam de fora: derrubar o site (negação de serviço ou enxurrada de pedidos), engenharia
  social e os serviços que o projeto usa (Google Cloud, RubyGems, BrasilAPI e GitHub). Falha num
  deles vai para o programa de segurança do próprio serviço.
- Documento válido recusado (ou inválido aceito) é bug, não falha de segurança: abra uma
  issue com o documento de exemplo.

## Versões

Só a última versão publicada no RubyGems recebe correção.
