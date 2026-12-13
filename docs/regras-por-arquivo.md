# Regras por arquivo

A regra de cada documento, a fonte oficial e o porquê de cada detalhe, arquivo por arquivo. Era o que estava nos comentários do código até o BRV-31 ([ADR 0001](adr/0001-sem-comentarios.md)). Mudou uma regra ou uma fonte? Atualize aqui no mesmo PR.

## `api/validar.rb`

- `module ValidarApi`: Função da Vercel que a página de teste chama. Usa a própria gem, então as regras de validação ficam num lugar só.

GET /api/validar?documento=cpf&valor=123.456.789-09 => {"documento":"cpf","valido":true,"formatado":"123.456.789-09","tipo":null,"detalhe":null, "caracteres":11}

"tipo" só aparece preenchido para chave Pix (:cpf, :email...), boleto (:cobranca ou :arrecadacao), telefone (:celular ou :fixo) e placa (:antiga ou :mercosul). "detalhe" só para telefone (DDD), título de eleitor (UF), processo (segmento) e chave de acesso (modelo). "caracteres" é o tamanho depois de tirar pontos, traços e espaços (nil para a chave Pix, que não tem máscara). Com ele a página diz "tem 10, o CPF tem 11" em vez de só "inválido".

- `DETALHES = {`: Informação a mais que alguns documentos têm; a página mostra junto com o resultado. Ex.: o título "1023 8501 0671" dá detalhe "PR".

- `TAMANHO_MAXIMO = 100`: Nenhum documento tem mais que isso; recusa textos enormes logo de cara.

- `def self.parametro(valor)`: O servidor da Vercel (WEBrick) entrega os parâmetros da URL como bytes, sem encoding. Marcar como UTF-8 deixa a gem reconhecer os espaços Unicode, como o espaço não separável que vem junto ao copiar um boleto de um PDF.

- `def self.responder(documento, valor)`: Devolve [status HTTP, corpo da resposta].

- `Handler = proc do |request, response|`: Formato que o runtime Ruby da Vercel espera: um Proc chamado Handler.

- `response["Cache-Control"] = "public, max-age=0, s-maxage=86400" if status == 200`: A resposta só depende da URL: a Vercel pode guardar em cache e responder sem rodar a função de novo (economiza execuções no plano gratuito).

## `br_validators.gemspec`

- `spec.required_ruby_version = ">= 3.3"`: 3.3 é a versão mais antiga do Ruby que ainda recebe correções de segurança.

- `"documentation_uri" => "https://rubydoc.info/gems/br_validators",`: Documentação gerada a partir dos comentários do código, sem configurar nada.

- `spec.files = Dir["lib/**/*.{rb,yml}", "sig/**/*.{rbs,yaml}", "README.md", "CHANGELOG.md", `: Só o código, as assinaturas de tipo e os textos vão para o pacote; testes e workflows ficam no repositório.

- `end`: Sem dependências em tempo de execução: a integração com o ActiveModel só é carregada quando a aplicação já tem o Rails (ou o ActiveModel) instalado.

## `lib/br_validators.rb`

- `require_relative "br_validators/documentos"`: Os documentos (BrValidators::CPF, BrValidators::CNPJ...). A explicação de cada método está em br_validators/documentos.rb.

- `require_relative "br_validators/active_model" if Gem.loaded_specs.key?("activemodel")`: Validação nos models (validates :cpf, cpf: true): só entra quando o projeto tem o ActiveModel (todo app Rails tem), para a gem continuar sem dependências.

## `lib/br_validators/active_model.rb`

- `I18n.load_path += Dir[File.expand_path("locale/*.yml", __dir__)]`: Validação nos models do Rails (ou de qualquer classe com ActiveModel):

validates :cpf, cpf: true validates :cnpj, cnpj: true, allow_blank: true validates :chave_pix, pix: { message: "não parece uma chave Pix" }

O Rails procura a classe pelo nome da opção ("cpf: true" vira CpfValidator), por isso os validadores ficam no nível de cima, fora do módulo BrValidators. Efeito colateral: se o app já tem um validador com o mesmo nome (por exemplo, app/validators/cpf_validator.rb), o Rails ignora o arquivo do app sem avisar, porque a classe já existe. Para ficar com o do app, o Gemfile carrega só os documentos: gem "br_validators", require: "br_validators/documentos". As mensagens de erro estão em lib/br_validators/locale (pt-BR e en).

- `class DocumentValidator < ActiveModel::EachValidator`: Base comum: cada validador só diz qual módulo usa e qual mensagem mostra. allow_nil e allow_blank já são tratados pelo próprio ActiveModel.

- `require_relative "validators/cpf_validator"`: Um arquivo por validador: uma classe por arquivo, como no resto da gem.

## `lib/br_validators/boleto.rb`

- `module Boleto`: Linha digitável de boleto. Aceita os dois tipos:

Cobrança (bancos), 47 dígitos em 5 campos: AAABC.CCCCX DDDDD.DDDDDY EEEEE.EEEEEZ K UUUUVVVVVVVVVV - campos 1, 2 e 3 terminam com um dígito verificador de módulo 10; - K é o dígito verificador geral do código de barras (módulo 11); - UUUU é o fator de vencimento e V o valor. Fonte: especificação de boleto do Banco do Brasil, que segue o padrão FEBRABAN. https://www.bb.com.br/docs/pub/emp/empl/dwn/Doc5175Bloqueto.pdf

Arrecadação (contas de consumo, tributos), 48 dígitos, sempre começa com 8: 4 blocos de 11 dígitos, cada um seguido do seu dígito verificador. O 3º dígito diz o módulo: 6 ou 7 usam módulo 10; 8 ou 9 usam módulo 11. O 4º dígito é o verificador geral do código de barras. Fonte: "Layout padrão de arrecadação" da FEBRABAN, versão 7 (2023). O manual diz que o dígito de cada bloco usa o mesmo módulo do verificador geral. https://cmsarquivos.febraban.org.br/Arquivos/documentos/PDF/Layout%20-%20C%C3%B3digo%20de%20Barras%20-%20Vers%C3%A3o%207%20-%2001_03_2023_mn.pdf

- `MASK = /[.\p{Pd}[:space:]]/`: Pontos, espaços e hífens que aparecem na linha impressa. A linha copiada do PDF do boleto ou do site do banco costuma vir com espaço não separável, que [:space:] também pega.

- `def self.type(value)`: :cobranca, :arrecadacao ou nil se a linha for inválida.

- `def self.format(value)`: Devolve a linha com a máscara de cada tipo, ou nil se for inválida: cobrança:    "00190.00009 02345.678904 12345.678176 1 10000000012345" arrecadação: "82670000001-9 00000000000-0 00000000000-0 00000000000-0"

- `def self.type_stripped(line)`: A regra, com a linha já sem máscara.

- `def self.cobranca_barcode(line)`: Remonta o código de barras (44 dígitos) a partir da linha digitável: banco e moeda, DV geral, fator e valor, e o "campo livre" dos campos 1 a 3.

- `def self.arrecadacao_check(value_id)`: O 3º dígito da arrecadação diz qual módulo usar. Outros valores são inválidos.

- `def self.check_digit_ok?(chunk, check)`: O último dígito do trecho é o verificador dos anteriores?

- `def self.without(text, index)`: O texto sem o caractere da posição indicada (onde fica o DV geral).

- `def self.mod10(digits)`: Pesos 2, 1, 2, 1... da direita para a esquerda; produtos com dois algarismos entram somados (12 vira 1 + 2). O dígito é o que falta para a próxima dezena. getbyte - 48 é o valor do dígito (explicado em digitos.rb).

- `def self.mod11_cobranca(digits)`: Na cobrança, a soma é a do módulo 11 com pesos de 2 a 9 (Digitos, em digitos.rb), mas quando a conta dá 0, 10 ou 11 o dígito vira 1 (nunca é 0).

- `def self.mod11_arrecadacao(digits)`: Na arrecadação, é o módulo 11 comum: resto 0 ou 1 vira dígito 0.

## `lib/br_validators/cep.rb`

- `module CEP`: CEP (Código de Endereçamento Postal): 8 dígitos, escritos como 00000-000.

Os 5 primeiros dígitos dizem a região, a sub-região, o setor, o subsetor e o divisor de subsetor; os 3 últimos (o sufixo) identificam a rua, a localidade ou a unidade dos Correios.

O CEP não tem dígito verificador: aqui só dá para conferir o formato. Para saber se o CEP existe (e qual é o endereço), use a consulta online da gem (BrValidators::Consulta.cep).

Fonte: "Tudo sobre CEP", dos Correios. https://www.correios.com.br/enviar/precisa-de-ajuda/imagens/tudo-sobre-cep

- `MASK = /[.\p{Pd}[:space:]]/`: Pontos, hífens e espaços (inclusive os Unicode, como o não separável).

- `def self.valid?(value)`: 8 dígitos. "00000-000" é o CEP que sistemas usam como "não informado"; nenhuma região dos Correios começa com 00000.

- `def self.format(value)`: Devolve "01001-000", ou nil se o CEP for inválido.

## `lib/br_validators/chave_acesso.rb`

- `module ChaveAcesso`: Chave de acesso dos documentos fiscais eletrônicos (NF-e, NFC-e, CT-e, MDF-e): 44 caracteres.

cUF (2)    código IBGE da UF do emitente AAMM (4)   ano e mês de emissão CNPJ (14)  CNPJ do emitente (ou CPF com zeros à esquerda) mod (2)    modelo do documento: 55 NF-e, 65 NFC-e, 57 CT-e, 58 MDF-e... serie (3), nNF (9), tpEmis (1), cNF (8) e o dígito verificador (1)

Com o CNPJ alfanumérico, os 12 primeiros caracteres do CNPJ podem ter letras; todo o resto continua só com números. Além do dígito verificador, conferimos que o cUF é o código IBGE de uma UF e que o mês vai de 01 a 12 (sem isso, uma chave só de zeros passaria).

O dígito verificador usa módulo 11 com pesos de 2 a 9, da direita para a esquerda, sobre os 43 primeiros caracteres. Cada caractere vale o código ASCII dele menos 48 (como no CNPJ alfanumérico: "0" vale 0, "A" vale 17). Se o resto for 0 ou 1, o dígito é 0; senão, é 11 menos o resto.

Fontes: Manual de Orientação do Contribuinte da NF-e e Nota Técnica Conjunta 2025.001 (CNPJ alfanumérico nos documentos fiscais eletrônicos), publicados no Portal da NF-e. https://www.nfe.fazenda.gov.br/portal/ Códigos das UFs: tabela do IBGE. https://www.ibge.gov.br/explica/codigos-dos-municipios.php

- `PATTERN = /\A\d{6}[0-9A-Z]{12}\d{26}\z/`: 6 números (cUF e AAMM), 12 letras ou números (raiz e ordem do CNPJ) e 26 números (dígitos do CNPJ e o resto da chave).

- `UFS_IBGE = %w[`: Códigos IBGE das 27 UFs (o cUF, dois primeiros dígitos da chave).

- `MASK = /[.\p{Pd}[:space:]]/`: O DANFE imprime a chave em grupos de 4, separados por espaço.

- `def self.strip(value)`: Tira a máscara e passa as letras do CNPJ para maiúsculas. O upcase(:ascii) está explicado no CNPJ.

- `def self.format(value)`: Devolve a chave em 11 grupos de 4 ("3526 1011 2223 ..."), ou nil se for inválida.

- `def self.modelo(value)`: O código do modelo ("55" para NF-e, "65" para NFC-e...), ou nil se for inválida.

- `def self.valid_stripped?(chave)`: A regra, com a chave já sem máscara. O dígito é o módulo 11 com pesos de 2 a 9 (Digitos, em digitos.rb), com as letras do CNPJ valendo ASCII menos 48.

## `lib/br_validators/cnpj.rb`

- `module CNPJ`: CNPJ: 14 caracteres. Os 12 primeiros podem ser números ou letras maiúsculas (formato alfanumérico, usado pela Receita Federal a partir de julho de 2026); os 2 últimos são sempre dígitos verificadores. Os CNPJs só com números continuam válidos e seguem a mesma conta.

Cada caractere vale o código ASCII dele menos 48: "0" vale 0, "9" vale 9, "A" vale 17, "Z" vale 42. Os dígitos verificadores usam módulo 11 com pesos de 2 a 9, da direita para a esquerda (voltando ao 2 depois do 9). Se o resto for 0 ou 1, o dígito é 0; senão, é 11 menos o resto.

Fonte: manual do dígito verificador do CNPJ, da Receita Federal. https://www.gov.br/receitafederal/pt-br/centrais-de-conteudo/publicacoes/documentos-tecnicos/cnpj/manual-dv-cnpj.pdf

- `MASK = %r{[./\p{Pd}[:space:]]}`: Caracteres de máscara aceitos na entrada: ponto, barra, hífen e espaços (inclusive os espaços Unicode, como o não separável).

- `PATTERN = /\A[0-9A-Z]{12}\d{2}\z/`: 12 caracteres alfanuméricos e 2 dígitos no final.

- `def self.strip(value)`: Tira a máscara e passa as letras para maiúsculas: "12.abc.345/01de-35" vira "12ABC34501DE35". A Receita só usa maiúsculas, mas é comum alguém digitar em minúsculas.

upcase(:ascii) mexe só nas letras de a a z. O upcase normal segue o Unicode e transforma "ı" (i sem ponto) em "I" e "ß" em "SS", o que faria um texto errado passar como CNPJ válido.

- `def self.format(value)`: Devolve "12.ABC.345/01DE-35", ou nil se o CNPJ for inválido.

- `def self.valid_stripped?(cnpj)`: A regra, com o CNPJ já sem máscara e em maiúsculas.

- `return false if cnpj.squeeze.size == 1`: 00.000.000/0000-00 e parecidos passam na conta, mas não existem.

- `def self.check_digits(base)`: Cada dígito é o módulo 11 com pesos de 2 a 9 (Digitos, em digitos.rb) dos caracteres anteriores; o segundo conta também o primeiro.

## `lib/br_validators/cns.rb`

- `module CNS`: CNS (Cartão Nacional de Saúde): 15 dígitos, só números.

A validação segue as duas rotinas do Ministério da Saúde: - Números que começam com 1 ou 2 são gerados a partir do PIS (os 11 primeiros dígitos). A soma do PIS com pesos de 15 a 5 dá o dígito verificador; o número esperado é PIS + "000" + DV, ou PIS + "001" + DV quando a primeira conta dá 10. - Números que começam com 7, 8 ou 9 são válidos quando a soma dos 15 dígitos, com pesos de 15 a 1, é divisível por 11. Qualquer outro primeiro dígito é inválido.

O CNS não tem máscara oficial. O 16º número impresso no cartão é o número da via e não faz parte do CNS.

Fonte: regras de validação do CNS publicadas pela Anvisa, com as rotinas do Ministério da Saúde. https://rni-docs.anvisa.gov.br/docs/regras_gerais/validacoes/validacaoCNS/

- `MASK = /[.\p{Pd}[:space:]]/`: O cartão mostra o número em grupos separados por espaço; aceitamos também pontos e hífens, que às vezes aparecem em sistemas antigos. Espaços Unicode (como o não separável) também contam como espaço.

- `def self.format(value)`: Devolve o CNS em grupos de 3, 4, 4 e 4 dígitos, como aparece impresso no cartão ("123 4567 8901 0000"), ou nil se for inválido.

- `def self.valid_stripped?(cns)`: A regra, com o CNS já sem máscara.

- `def self.from_pis(pis)`: Monta o CNS esperado para um PIS, como na rotina do Ministério da Saúde.

- `digit = 11 - ((sum + 2) % 11)`: Quando o dígito dá 10, a rotina soma 2 e coloca "001" no meio.

- `def self.weighted_sum(digits)`: Pesos começando em 15 e diminuindo de 1 em 1 a cada dígito. getbyte - 48 é o valor do dígito (explicado em digitos.rb).

## `lib/br_validators/consulta.rb`

- `require_relative "documentos"`: Só os documentos (para validar antes de consultar), sem os validadores do Rails.

- `module Consulta`: Consultas online pela BrasilAPI (https://brasilapi.com.br), um serviço gratuito, de código aberto e sem chave de acesso. É opcional: não vem com o require "br_validators" (a validação continua sem rede); carregue com

require "br_validators/consulta"

BrValidators::Consulta.cep("01001-000") # => {"cep"=>"01001000", "state"=>"SP", "city"=>"São Paulo", "street"=>..., ...} BrValidators::Consulta.cnpj("11.222.333/0001-81")  # dados da Receita Federal BrValidators::Consulta.banco("001")                # => {"code"=>1, "name"=>"BCO DO BRASIL S.A.", ...} BrValidators::Consulta.ddd("11")                   # => {"state"=>"SP", "cities"=>[...]}

Cada método: - valida o dado antes (documento inválido devolve nil sem chamar a internet); - devolve o JSON da BrasilAPI como Hash (chaves em texto), ou nil se não achar; - levanta BrValidators::Consulta::Erro se a BrasilAPI não responder ou der erro.

- `TIMEOUT = 5`: Segundos de espera para conectar e para receber a resposta.

- `class Erro < StandardError; end`: A BrasilAPI não respondeu, demorou demais ou respondeu com erro.

- `attr_writer :cliente`: Quem faz a requisição: qualquer objeto com get(uri) que devolva [status, corpo]. O padrão é o HTTP abaixo; os testes trocam por um falso, e quem usa a gem pode trocar por um com cache, por exemplo.

- `def self.cep(valor)`: Endereço do CEP: cep, state, city, neighborhood, street e service.

- `def self.cnpj(valor)`: Dados do CNPJ na Receita Federal (razao_social, nome_fantasia, descricao_situacao_cadastral, uf, municipio...). O CNPJ alfanumérico só é encontrado quando a BrasilAPI passar a aceitá-lo.

- `def self.banco(codigo)`: Banco pelo código de compensação ("001", "237", 341): code, name, fullName e ispb.

- `codigo = BrValidators.texto(codigo).strip`: BrValidators.texto: aceita número e texto em qualquer encoding (UTF-16 dava erro).

- `def self.ddd(valor)`: UF e cidades de um DDD: state e cities.

- `def self.buscar(caminho)`: 200 vira Hash; 400 e 404 (não achou) viram nil; o resto é erro.

- `def self.objeto(corpo, caminho)`: O corpo de um 200 vira Hash. Duas coisas que antes passavam e estouravam depois, em quem usa o resultado (viravam erro 500 na API da calculadora): - o Net::HTTP entrega o corpo sem encoding, e bytes que não são UTF-8 ficavam nos textos e quebravam o JSON.generate; o scrub troca esses bytes por "�"; - a BrasilAPI sempre responde um objeto: nulo, número ou lista é resposta quebrada, e o corpo vazio (nil) cai no "não é JSON".

- `module HTTP`: Cliente padrão, só com a biblioteca padrão do Ruby (Net::HTTP).

- `ERROS_DE_REDE = [`: Problemas de rede: não conectou, a conexão caiu, demorou demais, o certificado falhou ou a resposta veio quebrada (não é HTTP de verdade). Viram Consulta::Erro, para quem chama tratar um erro só.

## `lib/br_validators/cpf.rb`

- `module CPF`: CPF: 11 dígitos, sendo os dois últimos verificadores.

Cada dígito verificador é calculado com módulo 11 sobre os dígitos anteriores: o primeiro usa pesos de 10 a 2 nos 9 primeiros dígitos; o segundo usa pesos de 11 a 2 nos 10 primeiros (os 9 + o primeiro verificador). Se o resto da divisão por 11 for 0 ou 1, o dígito é 0; senão, é 11 menos o resto.

- `MASK = /[.\p{Pd}[:space:]]/`: Caracteres de máscara que aceitamos na entrada: ponto, traços e espaços. Ao copiar um número de um PDF, do Word ou de um site, o hífen pode virar meia-risca (–) ou hífen sem quebra, e o espaço pode virar o não separável: \p{Pd} pega qualquer traço e [:space:] qualquer espaço. Os outros módulos seguem a mesma ideia.

- `def self.strip(value)`: Tira a máscara: "123.456.789-09" vira "12345678909". Não remove letras nem outros símbolos, para que valid? possa recusá-los. BrValidators.texto (texto.rb) converte para UTF-8 e troca bytes inválidos por "�", que nunca passa na validação.

- `def self.format(value)`: Devolve "123.456.789-09", ou nil se o CPF for inválido (formatar um número errado esconderia o erro de quem chamou).

- `def self.valid_stripped?(digits)`: A regra, com o CPF já sem máscara.

- `return false if digits.squeeze.size == 1`: 111.111.111-11, 222.222.222-22... passam na conta, mas não são CPFs reais.

- `def self.check_digit(digits)`: Pesos decrescentes até 2, começando por (tamanho + 1): 10..2 para 9 dígitos, 11..2 para 10 dígitos. getbyte devolve o código ASCII do dígito; menos 48 dá o valor dele ("0" é 48), sem criar uma string por dígito.

## `lib/br_validators/digitos.rb`

- `module Digitos`: Contas de dígito verificador usadas por mais de um documento. É interno da gem (private_constant no fim): quem usa a gem não precisa dele.

O valor de cada caractere é o código ASCII dele menos 48: "0" vale 0, "9" vale 9 e "A" vale 17, como manda a regra do CNPJ alfanumérico. Para dígitos, dá o mesmo que to_i, sem criar uma string por caractere (getbyte devolve o código).

- `def self.soma_modulo11(texto)`: Soma do "módulo 11 com pesos de 2 a 9": da direita para a esquerda, cada caractere é multiplicado por 2, 3, ..., 9, e o peso volta ao 2 depois do 9. Usada no CNPJ, no RENAVAM, na chave de acesso e no boleto.

- `def self.modulo11(texto)`: O dígito mais comum do módulo 11: resto 0 ou 1 vira 0; senão, 11 menos o resto.

## `lib/br_validators/documentos.rb`

- `module BrValidators`: Validação e formatação de documentos brasileiros.

Cada documento tem um módulo próprio (BrValidators::CPF, BrValidators::CNPJ...) com os mesmos três métodos: valid?(valor)  -> true ou false format(valor)  -> o documento com a máscara, ou nil se for inválido strip(valor)   -> o documento sem a máscara A chave Pix é a exceção: tem valid? e type, mas não format nem strip, porque precisa estar exatamente como o Banco Central guarda. Alguns têm métodos a mais: type (Pix, Boleto, Telefone, Placa), uf (TituloEleitor), segmento (ProcessoCNJ), modelo (ChaveAcesso), ddd (Telefone), mercosul e antiga (Placa).

Dentro de cada módulo, os métodos públicos tiram a máscara uma vez só e passam o texto limpo para um método privado com a regra (valid_stripped? ou type_stripped). Assim format, uf, modelo... não refazem o mesmo trabalho.

Este arquivo carrega só os documentos, sem os validadores do Rails. Serve para o app que já tem um CpfValidator (ou outro com o mesmo nome) e quer continuar com o dele: no Gemfile, gem "br_validators", require: "br_validators/documentos".

## `lib/br_validators/pix.rb`

- `module Pix`: Chave Pix: diz se a chave está no formato que o DICT (o diretório de chaves do Banco Central) aceita e qual é o tipo dela.

Tipos e formatos, como o DICT guarda as chaves (sem máscara): - :cpf   -> 11 dígitos, com os dígitos verificadores corretos - :cnpj  -> 14 caracteres, numérico ou alfanumérico, com os verificadores corretos - :phone -> "+", código do país e número, só dígitos (ex.: "+5511987654321") - :email -> em minúsculas, com no máximo 77 caracteres - :evp   -> chave aleatória, um UUID em minúsculas

Fontes: especificação da API do DICT e Manual Operacional do DICT (v8.5), que passou a aceitar o CNPJ alfanumérico. https://github.com/bacen/pix-dict-api https://www.bcb.gov.br/content/estabilidadefinanceira/pix/Regulamento_Pix/X_ManualOperacionaldoDICT.pdf

- `EDGE_SPACES = /\A[[:space:]]+|[[:space:]]+\z/`: Espaços nas pontas, inclusive os Unicode (o strip do Ruby só tira os ASCII).

- `EMAIL = %r{`: Mesma expressão da especificação do DICT, quebrada em linhas (o "x" no final faz o Ruby ignorar as quebras). O "\#" precisa da barra: sem ela, o Ruby leria "#$&" como uma variável e sumiria com esses caracteres.

- `CHECKS = {`: Cada tipo e a verificação dele, na ordem em que são testados.

- `def self.type(value)`: Devolve :cpf, :cnpj, :phone, :email ou :evp, ou nil se a chave for inválida. Só os espaços nas pontas são ignorados: o resto precisa estar exatamente como o DICT guarda (sem máscara, e-mail e chave aleatória em minúsculas).

## `lib/br_validators/placa.rb`

- `module Placa`: Placa de veículo, nos dois modelos que circulam:

- Antiga (cinza): 3 letras e 4 números, escrita "ABC-1234". - Mercosul: LLLNLNN (letra, letra, letra, número, letra, número, número), escrita "ABC1D23".

Para converter a placa antiga, troca-se só o quinto caractere (o segundo número) por uma letra: 0 vira A, 1 vira B... 9 vira J. Ex.: ABC-1234 → ABC1C34. As letras de A a J nessa posição existem justamente para essa conversão, e os dois formatos valem para buscar o mesmo veículo.

Fonte: Resolução CONTRAN nº 780/2019, Anexo I (item 1.2) e Anexo II.

- `MASK = /[.\p{Pd}[:space:]]/`: Pontos, hífens e espaços.

- `def self.strip(value)`: Tira a máscara e passa as letras para maiúsculas: "abc-1234" vira "ABC1234". O upcase(:ascii) está explicado no CNPJ.

- `def self.type(value)`: :antiga, :mercosul ou nil se a placa for inválida.

- `def self.format(value)`: Devolve "ABC-1234" (antiga) ou "ABC1D23" (Mercosul), ou nil se for inválida.

- `def self.mercosul(value)`: A placa no modelo Mercosul: converte a antiga e devolve a Mercosul como está. mercosul("ABC-1234") # => "ABC1C34"

- `def self.antiga(value)`: A placa no modelo antigo: desfaz a conversão (só para letras de A a J na quinta posição) e devolve a antiga como está. Placa Mercosul emitida já no modelo novo, com outra letra, não tem placa antiga: devolve nil. antiga("ABC1C34") # => "ABC1234"

- `placa[0, 4] + (placa[4].ord - "A".ord).to_s + placa[5, 2] if placa[4].between?("A", "J")`: Só as letras de A a J na quinta posição vieram da conversão.

- `def self.type_stripped(placa)`: A regra, com a placa já sem máscara e em maiúsculas.

## `lib/br_validators/processo_cnj.rb`

- `module ProcessoCNJ`: Número de processo judicial na numeração única do CNJ:

NNNNNNN-DD.AAAA.J.TR.OOOO  (20 dígitos) NNNNNNN  número sequencial do processo no ano DD       dígito verificador AAAA     ano em que o processo começou J        segmento do Judiciário (1 a 9, ver SEGMENTOS) TR       tribunal dentro do segmento OOOO     unidade de origem

O dígito verificador usa módulo 97 (norma ISO 7064). Para conferir, junta-se NNNNNNN AAAA J TR OOOO e coloca-se o DD no fim; o número de 20 dígitos que sai dividido por 97 precisa deixar resto 1.

Fonte: Resolução CNJ nº 65/2008, art. 1º e Anexo VIII. https://atos.cnj.jus.br/files/resolucao_comp_65_16122008_26032019140041.pdf

- `MASK = /[.\p{Pd}[:space:]]/`: Pontos, hífens e espaços.

- `def self.format(value)`: Devolve "0000123-45.2024.8.26.0100", ou nil se o número for inválido.

- `def self.segmento(value)`: O nome do segmento do Judiciário ("Justiça do Trabalho"), ou nil se o número for inválido.

- `def self.valid_stripped?(numero)`: A regra, com o número já sem máscara.

- `(numero[0, 7] + numero[9, 11] + numero[7, 2]).to_i % 97 == 1`: NNNNNNN + AAAA J TR OOOO + DD

## `lib/br_validators/renavam.rb`

- `module RENAVAM`: RENAVAM (Registro Nacional de Veículos Automotores): 11 dígitos, sendo 10 de número e 1 dígito verificador.

O dígito verificador usa módulo 11 com pesos de 2 a 9 ("peso 9"), da direita para a esquerda, voltando ao 2 depois do 9. Se o resto da divisão por 11 for 0 ou 1, o dígito é 0; senão, é 11 menos o resto.

Os códigos antigos tinham 9 dígitos. Para validar um deles, complete com zeros à esquerda até ficar com 11 ("123456789" vira "00123456789"): os zeros não mudam a conta.

Fonte: Portaria DENATRAN nº 27/2013 (11 dígitos, "dígito verificador, calculado através do módulo 11, peso 9"), válida desde abril de 2013.

- `MASK = /[.\p{Pd}[:space:]]/`: O RENAVAM não tem máscara oficial; aceitamos pontos, hífens e espaços.

- `def self.format(value)`: O RENAVAM não tem máscara: devolve os 11 dígitos, ou nil se for inválido.

- `def self.valid_stripped?(renavam)`: A regra, com o RENAVAM já sem máscara. O dígito é o módulo 11 com pesos de 2 a 9 (Digitos, em digitos.rb).

- `return false if renavam.squeeze.size == 1`: 00000000000, 11111111111... não são códigos reais.

## `lib/br_validators/telefone.rb`

- `module Telefone`: Telefone brasileiro, fixo ou celular, com DDD.

- DDD: um dos 67 códigos nacionais da Anatel. - Celular: 9 dígitos começando com 9 (o "nono dígito", Resolução Anatel 553/2010). - Fixo: 8 dígitos começando com 2, 3, 4 ou 5 (faixa da telefonia fixa no Regulamento de Numeração, Resolução Anatel 86/1998, art. 19, com a redação da Resolução 553/2010; a 86/1998 foi revogada pela 749/2022 e os números em uso continuam nesse formato).

Aceita o código do país (+55) e o zero antes do DDD ("011..."). Não aceita o código da operadora (0 XX DDD ...) nem números especiais, como 0800 e 190.

Fontes: - Lista dos 67 códigos nacionais (DDD): perguntas frequentes da Anatel sobre áreas locais, 2026. https://sistemas.anatel.gov.br/anexar-api/publico/anexos/download/a8c6650c72539ff2334c327ab5c169e4 - Resolução 86/1998 (Regulamento de Numeração do STFC) e Resolução 553/2010.

- `DDDS = %w[`: Os 67 DDDs em uso. Os que faltam na sequência (20, 23, 25, 26, 29, 30, 36, 39, 40, 50, 52, 56 a 60, 70, 72, 76, 78, 80 e 90) não existem.

- `MASK = /[()+.\p{Pd}[:space:]]/`: Parênteses, "+", pontos, hífens e espaços.

- `def self.strip(value)`: Tira a máscara: "+55 (11) 98765-4321" vira "5511987654321".

- `def self.type(value)`: :celular, :fixo ou nil se o número for inválido.

- `def self.format(value)`: Devolve "(11) 98765-4321" ou "(11) 3456-7890", ou nil se for inválido.

- `def self.ddd(value)`: O DDD ("11"), ou nil se o número for inválido.

- `def self.type_nacional(numero)`: A regra, com o número já como devolvido por nacional (ou nil).

- `def self.nacional(value)`: O número só com DDD e assinante (10 ou 11 dígitos), sem o código do país (55) nem o zero antes do DDD. Devolve nil se não sobrar um número desse tamanho.

- `digits = digits.delete_prefix("55") if digits.start_with?("55") && digits.size.between?(12`: Com o código do país: 55 + 10 ou 11 dígitos.

- `digits = digits.delete_prefix("0") if digits.start_with?("0")`: O DDD nunca começa com 0; um zero na frente é o prefixo de chamada nacional.

## `lib/br_validators/texto.rb`

- `module BrValidators`: Entrada comum a todos os validadores: ver BrValidators.texto abaixo.

- `def self.texto(valor)`: Converte o valor recebido em texto UTF-8 antes de tirar a máscara. Todos os validadores passam por aqui, para tratar a entrada do mesmo jeito: - nil vira "" e números viram texto; - texto em outro encoding (Latin-1, Windows-1252, UTF-16) é convertido; - bytes inválidos (texto corrompido) viram "�", que nunca passa na validação. Assim os validadores devolvem false em vez de levantar erro, e as máscaras podem usar classes Unicode, como [:space:] (espaços) e \p{Pd} (traços).

## `lib/br_validators/titulo_eleitor.rb`

- `module TituloEleitor`: Título de eleitor: 12 dígitos. - 8 primeiros: número sequencial; - 9º e 10º: código da UF onde foi emitido (01 a 28; 28 é o exterior, "ZZ"); - 11º e 12º: dígitos verificadores.

1º dígito: soma dos 8 primeiros com pesos de 2 a 9, da esquerda para a direita; o dígito é o resto da divisão por 11. 2º dígito: soma dos 2 dígitos da UF e do 1º dígito, com pesos 7, 8 e 9; também é o resto da divisão por 11. Nos dois casos, resto 10 vira 0. Em títulos de São Paulo (01) e Minas Gerais (02), resto 0 vira 1.

Alguns títulos antigos de SP e MG têm 13 dígitos (9 no número sequencial). Eles não são aceitos aqui: a regra pública só cobre os de 12.

Fonte: o TSE não publica o cálculo. A regra é a usada pelos sistemas e explicada pela OBMEP em "A Matemática nos Documentos: Título de Eleitor". https://clubes.obmep.org.br/blog/a-matematica-nos-documentos-titulo-de-eleitor/

- `MASK = %r{[./\p{Pd}[:space:]]}`: O título impresso mostra o número em grupos separados por espaço.

- `def self.format(value)`: Devolve "1023 8501 0671", ou nil se o título for inválido.

- `def self.uf(value)`: A sigla da UF onde o título foi emitido ("SP", "ZZ" para o exterior), ou nil.

- `def self.valid_stripped?(titulo)`: A regra, com o título já sem máscara.

- `def self.weighted_sum(digits, first_weight)`: Pesos crescentes da esquerda para a direita, a partir de first_weight (2 no primeiro dígito, 7 no segundo). getbyte - 48 é o valor do dígito (digitos.rb).

- `def self.check_digit(sum, codigo_uf)`: codigo_uf: "01" (SP) e "02" (MG) têm a regra especial do resto 0.

## `lib/br_validators/validators/boleto_validator.rb`

- `class BoletoValidator < BrValidators::DocumentValidator`: validates :linha_digitavel, boleto: true

## `lib/br_validators/validators/cep_validator.rb`

- `class CepValidator < BrValidators::DocumentValidator`: validates :cep, cep: true

## `lib/br_validators/validators/chave_acesso_validator.rb`

- `class ChaveAcessoValidator < BrValidators::DocumentValidator`: validates :chave_nfe, chave_acesso: true

## `lib/br_validators/validators/cnpj_validator.rb`

- `class CnpjValidator < BrValidators::DocumentValidator`: validates :cnpj, cnpj: true

## `lib/br_validators/validators/cns_validator.rb`

- `class CnsValidator < BrValidators::DocumentValidator`: validates :cns, cns: true

## `lib/br_validators/validators/cpf_validator.rb`

- `class CpfValidator < BrValidators::DocumentValidator`: validates :cpf, cpf: true

## `lib/br_validators/validators/pix_validator.rb`

- `class PixValidator < BrValidators::DocumentValidator`: validates :chave_pix, pix: true

## `lib/br_validators/validators/placa_validator.rb`

- `class PlacaValidator < BrValidators::DocumentValidator`: validates :placa, placa: true

## `lib/br_validators/validators/processo_cnj_validator.rb`

- `class ProcessoCnjValidator < BrValidators::DocumentValidator`: validates :processo, processo_cnj: true

## `lib/br_validators/validators/renavam_validator.rb`

- `class RenavamValidator < BrValidators::DocumentValidator`: validates :renavam, renavam: true

## `lib/br_validators/validators/telefone_validator.rb`

- `class TelefoneValidator < BrValidators::DocumentValidator`: validates :celular, telefone: true

## `lib/br_validators/validators/titulo_eleitor_validator.rb`

- `class TituloEleitorValidator < BrValidators::DocumentValidator`: validates :titulo, titulo_eleitor: true

## `lib/br_validators/version.rb`

- `module BrValidators`: Versão da gem, lida também pelo gemspec.

## `sig/manifest.yaml`

- `dependencies:`: Bibliotecas padrão do Ruby que as assinaturas usam (o rbs collection lê daqui).

