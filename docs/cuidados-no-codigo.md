# Cuidados no código

O que não dá para ler no nome nem no teste: página, testes, scripts e workflows, arquivo por arquivo. Era o que estava nos comentários até o BRV-31 ([ADR 0001](adr/0001-sem-comentarios.md)). Mudou um destes pontos? Atualize aqui no mesmo PR.

## `public/index.html`

- Cor da barra do navegador no celular; o tema.js troca no tema claro.

- As fontes aparecem logo no título: carregar junto com o CSS evita a troca na tela.

- Mesmo cabeçalho do portfólio: a marca à esquerda, links e tema à direita.

- O rótulo muda com o tema (app.mjs); este é o do tema escuro, o padrão.

- O cartão do formulário, com o resultado no pé.

- Botões de rádio de verdade, com cara de etiqueta: dá para escolher com as setas do teclado e o leitor de tela anuncia "1 de 12". A ordem e os valores são os mesmos de DOCUMENTOS em resultado.mjs.

- autocapitalize/autocorrect desligados: o teclado do celular colocaria a primeira letra do e-mail da chave Pix em maiúscula, e a chave seria recusada. O rótulo, a dica e o inputmode (teclado de números ou de letras) mudam com o documento.

- Preenchido pelo app.mjs depois de validar.

- Janela de código como a do topo do portfólio, com as cores do tema Dracula.

- tabindex: no celular as linhas longas rolam de lado, e o teclado também precisa chegar lá.

## `.github/dependabot.yml`

- `version: 2`: O Dependabot abre PRs semanais atualizando as Actions dos workflows. A gem não tem dependências em tempo de execução, e as ferramentas de desenvolvimento (Minitest, RuboCop...) já vêm sempre na versão mais nova na CI, porque o Gemfile.lock não é versionado.

As Actions estão fixadas pelo commit (SHA) com a versão no comentário ("@3d3c42e... # v7.0.1"); o Dependabot atualiza os dois juntos.

cooldown: espera alguns dias antes de sugerir uma versão recém-lançada.

## `.github/scripts/jira-transition.sh`

- `set -euo pipefail`: Move um card do Jira para outro status, pela API REST do Jira. Usado por .github/workflows/jira.yml (no lugar das regras de automação do Jira, que no plano Free têm só 150 passos por mês).

Uso: jira-transition.sh CHAVE "Status de destino" categorias-permitidas ex.: jira-transition.sh BRV-14 "Em análise" "new,indeterminate" Categorias do status atual (do Jira): new = A fazer, indeterminate = em andamento, done = concluído/cancelado. Se o card estiver numa categoria fora da lista, nada é feito (ex.: nunca reabrir um card concluído).

Mover o card é um extra: quando algo dá errado (card que não existe, Jira fora do ar, transição que não existe), o script só avisa e termina com sucesso, para não deixar a CI ou o merge automático vermelhos por causa do Jira.

Precisa de JIRA_EMAIL e JIRA_API_TOKEN (secrets do GitHub) e JIRA_SITE.

- `if [ "$current_name" = "Cancelado" ]; then`: "Cancelado" fica na categoria "new" no Jira, mas é decisão final: nunca sai dele sozinho.

## `.github/workflows/auto-merge.yml`

- `name: Auto-merge`: Mescla sozinho os PRs que passam em todas as verificações.

Para segurar um PR (revisar com calma, esperar algo), use o rótulo "segurar" ou deixe o PR em rascunho. Do Dependabot, entra sozinho o grupo "actions" (versões das Actions dos workflows, que a CI inteira e o actionlint conferem).

O PR só entra se: 1. não é rascunho, não tem o rótulo "segurar" e vem deste repositório; 2. a CI passou no commit ATUAL do PR (a CI testa a gem, a função da API e a página; não há prévia por PR); 3. o PR está atualizado com a main (o que foi testado é exatamente o que vai para a main). Atrás da main? Clique em "Update branch" e espere. Nunca roda o código do PR: só a API do GitHub e o script do Jira da main.

- `actions: read`: ler as execuções da CI

- `- uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1`: Sempre a main (o script do Jira), nunca o código do PR.

- `run: |`: Merge feito com o GITHUB_TOKEN não dispara outros workflows (regra do GitHub contra loops). Por isso este passo mesmo move o card do Jira para "Concluído", que é o que o jira.yml faria.

- `number=$(gh api "repos/$REPO/commits/$SHA/pulls" \`: PR aberto cujo último commit é o que acabou de ser verificado.

- `[ "$from_fork" = "false" ] || skip "vem de um fork; precisa de revisão."`: 1. O PR pode entrar sozinho?

- `ci=$(gh api "repos/$REPO/actions/workflows/ci.yml/runs?head_sha=$SHA&event=pull_request" \`: 2. A CI passou no commit atual?

- `behind=$(gh api "repos/$REPO/compare/main...$SHA" --jq .behind_by)`: 3. Atualizado com a main?

- `gh pr merge "$number" --repo "$REPO" --squash --delete-branch --match-head-commit "$SHA" \`: Mensagem do commit na main: só o título do PR, sem a lista de commits da branch.

- `gh workflow run cloud-run.yml --repo "$REPO" --ref main`: O merge feito com o GITHUB_TOKEN não dispara o push na main, então o deploy do Cloud Run é chamado aqui. Por isso o job pede `actions: write`.

- `key=$(printf '%s' "$title" | grep -oiE '^BRV-[0-9]+' ||`: Card do Jira: a chave vem do começo do título ("BRV-14: ...") ou da branch.

## `.github/workflows/ci.yml`

- `name: CI`: Roda os testes e o lint a cada push na main e em todo pull request.

As Actions estão fixadas pelo commit (o SHA), com a versão no comentário: uma tag como "v7" pode ser movida para outro código, o SHA não. O Dependabot atualiza os dois juntos (ver .github/dependabot.yml).

- `on:`: Roda em todo PR, inclusive nos que só mudam Markdown: o repositório é público (minutos ilimitados) e o merge automático espera sempre a CI do commit.

- `concurrency:`: Num PR, um push novo cancela a execução anterior. Na main, cada commit termina a sua (o histórico da main fica com o resultado de todos).

- `workflows:`: trechos "run:") e os scripts de .github/scripts.

- `- name: actionlint`: O SHA256 vem do arquivo de checksums da release do actionlint. Se o download vier diferente (arquivo trocado ou corrompido), o job para antes de rodar.

- `- name: shellcheck`: Cada problema vira uma anotação no PR, com arquivo e linha. (As aspas simples são de propósito: o $err é do template do actionlint.) anotação no PR ("arquivo:linha:coluna: nível: mensagem" → "::error ...").

- `test:`: A gem roda em todas as versões do Ruby que ainda têm suporte.

- `- name: Testes`: O mínimo de 100% é cobrado pelo test/test_helper.rb.

- `- name: Assinaturas de tipo (RBS)`: Os tipos de sig/ precisam existir e estar escritos certo. Que cada método público tenha assinatura, quem confere é o test/assinaturas_test.rb.

- `- name: Montar e instalar a gem`: Monta o pacote e instala como quem usa a gem: fora do Bundler e fora da pasta do projeto. Pega arquivo que ficou de fora do spec.files (ex.: as traduções ou as consultas online, que têm require próprio).

- `- name: RuboCop`: O formato "github" transforma cada problema numa anotação no PR, com arquivo e linha.

- `pagina:`: A página de teste (public/) é HTML e JavaScript puro, sem dependências.

- `- name: Formatação (Prettier)`: Versão exata: com "prettier@3", uma versão nova do Prettier podia mudar a formatação e quebrar a CI sem ninguém ter mexido no código.

## `.github/workflows/cloud-run.yml`

- `--min-instances 1`: Fica sempre uma instância ligada. Sem ela, quem abre a página depois de um tempo parado espera o container subir; na Vercel a página vinha da CDN na hora. A instância parada custa pouco e o teste grátis do Google Cloud cobre.
- `--memory 256Mi`: O WEBrick com a gem usa bem menos que isso. Menos memória deixa a instância sempre ligada mais barata.
- `grep -qi "^content-encoding: br"`: Confere que a página sai comprimida e com `Cache-Control: no-cache`, no PR (imagem local) e depois de publicar.

## `.github/workflows/jira.yml`

- `name: Jira`: Move os cards do Jira conforme o trabalho anda no GitHub: branch criada (brv-14-...)      → Em andamento  (só se o card ainda estiver em "A fazer") PR aberto ("BRV-14: ...")       → Em análise    (nunca mexe em card concluído) PR mesclado                     → Concluído     (nunca mexe em card concluído)

A chave vem só do nome da branch ou do começo do título do PR: citar outros cards na descrição ou nos commits não move nada. Faz o papel das regras de automação do Jira, que no plano Free têm só 150 passos/mês. Precisa dos secrets JIRA_EMAIL e JIRA_API_TOKEN; sem eles, só avisa.

- `if: >-`: Branches e PRs de robôs (Dependabot) não têm card.

- `key=$(printf '%s' "$TITLE" | grep -oiE '^BRV-[0-9]+' || true)`: Chave do card: começo do título do PR ("BRV-14: ...") ou nome da branch ("brv-14-...").

## `.github/workflows/release.yml`

- `name: Release`: Publica a gem no RubyGems. Dois jeitos de disparar: - botão "Run workflow" na aba Actions, com a main selecionada: o próprio workflow cria a tag vX.Y.Z da versão atual e publica; - criar e enviar a tag vX.Y.Z na main (git tag v0.2.0 && git push origin v0.2.0).

Usa o "trusted publishing" do RubyGems: o RubyGems confia neste workflow (pelo token OIDC que o GitHub gera na hora), então nenhum token de API fica guardado nos secrets do repositório. Configuração no RubyGems: repositório PedroPedrassolli/br_validators, workflow release.yml, environment "release".

Este job pode publicar a gem, então as Actions ficam fixadas pelo commit (SHA): ninguém consegue trocar o código delas mudando uma tag.

- `concurrency:`: Duas publicações ao mesmo tempo brigariam pela mesma tag.

- `id-token: write`: o RubyGems confere que o pedido vem deste workflow

- `contents: write`: o rake release cria e envia a tag da versão

- `- name: Conferir a versão`: Evita publicar a versão errada. Pelo botão: só a partir da main, e a versão ainda não pode ter sido publicada (a tag vX.Y.Z não pode existir). Pela tag: a tag v0.1.0 só passa se a gem for 0.1.0, e o commit da tag precisa estar na main (não dá para publicar uma branch qualquer).

- `status=$(gh api "repos/$GITHUB_REPOSITORY/compare/main...$GITHUB_SHA" --jq .status)`: "identical" ou "behind": o commit da tag é a main ou já faz parte dela.

## `.github/workflows/rodape-pr.yml`

- `name: Rodapé dos PRs`: Tira do corpo dos PRs e dos comentários o rodapé que algumas ferramentas acrescentam sozinhas quando o texto é criado pela API ("Generated by [nome](link)" e o link da sessão), para ficar só o que foi escrito. A edição é feita com o GITHUB_TOKEN, então não dispara outros workflows.

Custo: o job só roda quando o texto tem o rodapé (o "if" abaixo). Nos outros casos a execução aparece como pulada e não gasta minutos.

- `if: >-`: Só PR do próprio repositório (em PR de fork o token não pode escrever) e só comentário do dono do repositório.

- `python3 - texto.md <<'PY'`: Apaga as linhas do rodapé e, no fim do texto, os separadores "---" e as linhas vazias que sobrarem.

## `.github/workflows/uptime.yml`

- `name: Uptime`: Monitor de disponibilidade (adaptado da Calculadora do Simples Nacional): a cada 4 horas, e logo depois de cada deploy de produção, confere a página e a função com curl. Se algo falhar, abre uma issue "Site fora do ar" (ou comenta na que já existe); quando volta ao normal, comenta e fecha a issue sozinho. Deploy de produção com falha abre uma issue com o rótulo "deploy". Com o app do GitHub no Slack inscrito em issues, os avisos chegam em #validadores.

Custo: 6 execuções por dia de menos de 1 minuto (só curl, sem checkout nem navegador). O repositório é público: minutos sem limite.

- `workflow_run:`: Roda quando o workflow "Cloud Run" termina. Os de PR (que só montam a imagem) não contam.

- `if: >-`: Em deploys, só os que deram certo e vieram da main (produção).

- `concurrency:`: Uma verificação por vez. Fica no job (e não no workflow): as execuções puladas não podem cancelar a que importa.

- `expect() {`: expect CAMINHO STATUS [TEXTO]: confere o status HTTP e, se passado, um trecho da resposta. Tenta até 3 vezes (com 60 s de intervalo) antes de considerar falha.

- `expect / 200 "br_validators: valide documentos brasileiros"`: A página é HTML estático: o título já vem no arquivo.

- `expect "/api/validar?documento=cpf&valor=12345678909" 200 '"valido":true'`: CPF de teste (o mesmo do resumo semanal no Slack): válido.

- `expect "/api/validar?documento=nenhum&valor=1" 400 "documento deve ser um destes"`: Documento que não existe: a função recusa com 400 e lista os que existem.

- `headers=$(curl --silent --max-time 30 --head "$SITE/" || true)`: Cabeçalhos de segurança da página (definidos em deploy/cloudrun/cabecalhos.json).

- `- name: Fechar a issue de deploy com falha`: Deploy de produção que deu certo resolve a falha de deploy anterior.

- `deploy-failed:`: Deploy de produção que falhou não chega a rodar a verificação acima (o site continua na versão anterior). Este job avisa por uma issue com o rótulo "deploy"; só existe uma aberta por vez, e falhas seguidas viram comentários nela.

## `.rubocop.yml`

- `Style/StringLiterals:`: Aspas duplas em tudo: assim não é preciso trocar de aspas ao interpolar.

- `Metrics/BlockLength:`: Os testes usam describe/it, que viram blocos grandes.

## `Gemfile`

- `gemspec`: As informações da gem (nome, versão, Ruby mínimo) ficam no br_validators.gemspec.

- `group :development, :test do`: Só para desenvolvimento e testes. Quem instala a gem não recebe nenhuma delas, e o container do Cloud Run também não.

- `gem "rbs", require: false`: Confere as assinaturas de tipo de sig/ (rbs validate).

## `Rakefile`

- `Rake::TestTask.new(:test) do |task|`: bundle exec rake test (ou só bundle exec rake) roda todos os testes. O bundler/gem_tasks acima traz o rake build e o rake release, usados na publicação.

## `deploy/cloudrun/Dockerfile`

- `FROM debian:trixie-slim AS comprimido`: Gera ao lado de cada arquivo de texto de public/ uma cópia .br e outra .gz. O WEBrick não comprime nada sozinho.

## `deploy/cloudrun/servidor.rb`

- `class Arquivos < WEBrick::HTTPServlet::FileHandler`: Serve a cópia .br ou .gz quando o navegador aceita (Accept-Encoding) e manda `Vary: Accept-Encoding`. Só troca respostas 200 de arquivo: pedido com Range (206) e 304 continuam como o WEBrick fez.

## `deploy/cloudrun/cabecalhos.json`

- `"Cache-Control": "no-cache"`: A página e os arquivos sempre conferem com o servidor (resposta 304 se nada mudou). Sem isso o navegador guardava a página antiga por um tempo depois de um deploy. As fontes trocam por um cache de um ano, e a API manda o próprio cabeçalho.

## `public/app.mjs`

- `import { DOCUMENTOS, descrever, realce, trechoRuby, urlDaValidacao } from "./resultado.mjs`: Liga a página à API. As regras ficam todas na gem (em Ruby); aqui só se monta a pergunta e se mostra a resposta.

- `const ESPERA_MAXIMA_MS = 10_000;`: A função Ruby responde em menos de 1 segundo; depois disso, algo deu errado.

- `const ICONES = {`: Desenhos dos ícones do resultado (traços de um quadro de 24 x 24).

- `let pedidoAtual = 0;`: Número do pedido mais recente. Se a pessoa trocar de documento ou mexer no campo enquanto espera, a resposta antiga chega depois e é ignorada.

- `function mostrar({ estado, titulo, dados, motivo }) {`: Mostra o resultado. Sempre com textContent (e não innerHTML), para nunca interpretar o que a pessoa digitou.

- `if (nome === "Formatado") valorDado.append(botaoCopiar(texto));`: Só o documento formatado vale a pena copiar.

- `const semMovimento = matchMedia("(prefers-reduced-motion: reduce)").matches;`: No celular, com o teclado aberto, o resultado pode ficar fora da tela.

- `function atualizarTrecho(resposta = null) {`: Trecho de código Ruby que faz o mesmo que a página. Sem resposta, mostra só as chamadas; depois de validar, mostra também o que cada uma devolveu.

- `const partes = trechoRuby(documento, texto, resposta).flatMap((linha) => [`: Cada pedaço com cor vira um <span> com a classe do tipo (ver realce).

- `function ajustarCampo() {`: Rótulo, dica e teclado do celular de acordo com o documento escolhido.

- `validar.disabled = true;`: Botão desligado enquanto espera: evita mandar o mesmo pedido duas vezes.

- `exemplo.addEventListener("click", () => {`: O exemplo já valida sozinho: um clique e a pessoa vê como a página funciona.

- `formulario.addEventListener("change", (evento) => {`: Trocou de documento: o formato muda, então o campo e o resultado começam do zero. O endereço guarda a escolha (?documento=placa), para dar para mandar o link.

- `valor.addEventListener("input", () => {`: Mexeu no número: o resultado anterior já não vale, e o trecho de código acompanha.

- `document.addEventListener("click", async (evento) => {`: Qualquer botão "Copiar" da página: copia o texto dele ou o do elemento indicado. Se o navegador não deixar copiar, seleciona o texto para a pessoa usar Ctrl+C.

- `clearTimeout(Number(botao.dataset.espera));`: Um clique novo antes de voltar ao normal recomeça a contagem.

- `function mostrarTema() {`: Tema claro ou escuro, como no portfólio: escuro por padrão, e a escolha fica guardada no navegador (o tema.js aplica antes de a página aparecer).

- `}`: Navegação privada pode bloquear o localStorage: o tema vale só até fechar.

- `formulario.addEventListener("pointermove", (evento) => {`: Brilho que segue o mouse no cartão, como nos cartões do portfólio. A posição vai para as variáveis --x e --y; o desenho do brilho fica no CSS.

- `const doLink = new URLSearchParams(location.search).get("documento");`: Abre no documento do link (?documento=placa), se houver um.

## `public/resultado.mjs`

- `export const DOCUMENTOS = {`: Funções da página que não mexem no HTML, para dar para testar com node --test.

- `export const DOCUMENTOS = {`: Tudo o que a página precisa saber de cada documento, na ordem dos botões: - mascara: o modelo do formato, que aparece apagado no campo vazio; - exemplo: fictício, o mesmo usado nos testes da gem; - nome e feminino: para escrever "CPF válido" ou "Placa válida"; - rotulo e dica: o que aparece em cima e embaixo do campo; - teclado: "numeric" abre o teclado de números no celular, "tel" o de telefone (com + e parênteses) e "text" o com letras (CNPJ alfanumérico, placa, e-mail); - modulo e metodos: o módulo da gem e os métodos que o trecho de código mostra; - tamanhos e tamanhoCerto: quantos caracteres o documento tem sem a máscara (null quando varia, como na chave Pix e no telefone com ou sem +55); - regra: o que mais precisa estar certo quando o tamanho já está.

- `const TIPOS = {`: Nomes em português para os tipos que a API devolve.

- `const DETALHES = {`: Rótulo do "detalhe" que a API devolve para alguns documentos.

- `const MODELOS = { 55: "NF-e", 65: "NFC-e", 57: "CT-e", 67: "CT-e OS", 58: "MDF-e" };`: Nome dos modelos mais comuns de documento fiscal (o código vem na chave de acesso).

- `export function urlDaValidacao(documento, valor) {`: Endereço da função Ruby que valida (api/validar.rb).

- `export function motivo(documento, caracteres) {`: Explica por que o documento é inválido: primeiro o tamanho, que é o erro mais comum (faltou ou sobrou um dígito); com o tamanho certo, o que mais é conferido.

- `export function descrever(resposta) {`: Transforma a resposta da API no que a página mostra: { estado: "valido" | "invalido" | "erro", titulo, dados: [[rótulo, valor]], motivo }.

- `export function textoRuby(valor) {`: Texto Ruby entre aspas duplas: escapa a barra, as aspas e o "#{" da interpolação.

- `const RETORNOS = { "valid?": "valido", format: "formatado", type: "tipo" };`: Campo da resposta da API que traz o retorno de cada método. Os métodos a mais (uf, ddd, segmento, modelo) vêm todos no "detalhe".

- `function retornoRuby(metodo, resposta) {`: O que o método devolveu, escrito como o Ruby mostraria (true, nil, :celular, "PR").

- `export function trechoRuby(documento, valor, resposta = null) {`: Linhas do trecho de código Ruby que faz o mesmo que a página. O valor vai numa variável com o nome do documento, para as chamadas caberem na tela do celular. Depois de validar, cada chamada ganha embaixo a linha "# => o que devolveu".

- `const PEDACOS_COM_COR = /"(?:[^"\\]|\\.)*"|\brequire\b|\b(?:true|false|nil)\b|\b[A-Z]\w*(?`: Pedaços de código que ganham cor na janela de código (cores do tema Dracula, as mesmas do portfólio): textos entre aspas, a palavra require, constantes (BrValidators::CPF), símbolos (:mercosul) e true, false e nil.

- `export function realce(linha) {`: Separa uma linha do trecho Ruby em pedaços [tipo, texto]; o tipo vira a classe do <span> (tipo "" fica na cor normal). Juntando os textos, volta a linha inteira. Na linha "# => resultado", o "# =>" é comentário e o resultado ganha a cor dele.

## `public/style.css`

- `@font-face {`: Visual do portfólio: mesmas cores, fontes, fundo e componentes, tirados de frontend/src/styles/tokens.css e dos *.module.css de lá (repositório PedroPedrassolli/portfolio). Mudou o portfólio? Comece por estes tokens. Tema escuro por padrão. O claro entra com data-tema="claro" no <html> (tema.js e app.mjs). A janela de código fica escura nos dois temas, como no portfólio.

- `@font-face {`: Geist e Geist Mono (licença OFL, em /fontes): variáveis, um arquivo por família.

- `--borda-campo: #6b6b80;`: Borda do campo de texto: o portfólio não tem campos. Esta tem contraste 3:1 com o fundo.

- `--codigo-fundo: #0d0d16;`: Janela de código (tema Dracula)

- `box-sizing: border-box;`: ---------- Base (frontend/src/styles/global.css do portfólio) ----------

- `body::before {`: Fundo: grade fina que some em direção às bordas e um brilho roxo/rosa no topo. Só gradientes, sem imagem: leve para o navegador.

- `p a {`: No meio de um texto, o link não pode depender só da cor.

- `main:focus {`: O <main> recebe foco pelo link "Pular para o conteúdo"; não precisa de contorno.

- `code,`: Sem ligaduras: a Geist Mono desenharia o "=>" do "# => true" como uma seta.

- `.topo-dentro {`: ---------- Cabeçalho (Header.module.css) ----------

- `.links {`: Links em formato de pílula, como o menu do portfólio.

- `@media (max-width: 34rem) {`: Em tela estreita os links não cabem ao lado da marca; eles também estão no rodapé.

- `.lua,`: No escuro o botão mostra o sol (vai para o claro); no claro, a lua.

- `na horizontal (overflow-x: clip), para as manchas nunca criarem rolagem de lado. */`: ---------- Abertura (Hero.module.css) ----------

- `main {`: Aurora: duas manchas de cor que se movem devagar atrás do topo. O main corta só na horizontal (overflow-x: clip), para as manchas nunca criarem rolagem de lado.

- `.aviso {`: Selo do topo, com o ponto verde do "Agora" do portfólio.

- `.instalar {`: Comando de instalação numa pílula, com o botão de copiar dentro.

- `@media (max-width: 26rem) {`: No celular o comando quebra em duas linhas: a pílula vira um retângulo arredondado.

- `.aviso,`: Entrada do topo ao carregar, como no portfólio.

- `.grade {`: ---------- Formulário e janela de código ----------

- `.cartao {`: Cartão do portfólio (SpotlightCard.module.css): borda fina, brilho que segue o mouse (--x e --y, do app.mjs) e borda em degradê no hover e no foco.

- `.cartao::after {`: A máscara deixa só a moldura de 1px do degradê.

- `.opcoes {`: Etiquetas como as do portfólio (TagList.module.css); a escolhida fica com a cor da marca.

- `.opcoes label {`: flex: os espaços entre o rádio e o texto, no HTML, não viram espaço na tela.

- `.opcoes input {`: O rádio fica por cima da etiqueta, invisível: o clique e o teclado continuam nele.

- `.botao {`: Botões do portfólio (Button.module.css).

- `button.copiar {`: Botão pequeno de copiar; fica verde ao copiar, como o "Copiar e-mail" do portfólio.

- `.resultado:not(:empty) {`: ---------- Resultado ----------

- `.veredito svg {`: Ícone num círculo com a cor do resultado: verde para válido, rubi para o resto.

- `.veredito strong {`: O título fica na cor do texto; a cor do resultado vai no ícone.

- `@media (max-width: 24rem) {`: Celular estreito: o nome do dado em cima do valor.

- `.janela {`: ---------- Janela de código (CodeWindow.module.css) ----------

- `.janela::before {`: Linha de luz na borda de cima

- `@media (max-width: 24rem) {`: Em tela bem estreita, as bolinhas (enfeite) saem para o título caber numa linha.

- `.janela button.copiar {`: Dentro da janela, que é sempre escura, o botão usa as cores do escuro.

- `.rodape {`: ---------- Rodapé (Footer.module.css) ----------

- `@keyframes subir {`: ---------- Movimento ----------

- `@media (prefers-reduced-motion: reduce) {`: Respeita quem pediu ao sistema para reduzir animações.

## `public/tema.js`

- `(function () {`: Aplica o tema salvo antes de a página aparecer, para não abrir no tema errado e trocar na frente da pessoa. Escuro é o padrão, como no portfólio. Fica num arquivo (e não dentro do HTML) porque a Content-Security-Policy só deixa rodar scripts do próprio site. A troca pelo botão fica no app.mjs.

- `}`: Navegação privada pode bloquear o localStorage: segue no escuro.

- `document.querySelector('meta[name="theme-color"]').content = "#fafafc";`: Cor da barra do navegador no celular, igual ao fundo da página.

## `test/active_model_test.rb`

- `class Cadastro`: Model de exemplo, só para os testes.

- `it "mostra as mensagens em português" do`: A mensagem é montada quando é lida, então tudo fica dentro do with_locale.

## `test/api_validar_test.rb`

- `describe "api/validar.rb" do`: Testa a função sem servidor: o request e o response são objetos simples com os mesmos métodos que o runtime usa.

- `it "aceita a linha de boleto copiada com espaço não separável" do`: O WEBrick entrega os parâmetros como bytes (encoding binário).

## `test/assinaturas_test.rb`

- `describe "sig/br_validators.rbs" do`: As assinaturas de sig/br_validators.rbs são escritas à mão. Este teste avisa quando um método público entra num módulo e fica sem assinatura (ou o contrário). Se os tipos estão certos, quem confere é o "rbs validate" da CI.

- `def modulos(raiz = BrValidators)`: Os módulos da gem (BrValidators e os de dentro dele), sem as classes.

- `subject do`: Lê o arquivo linha a linha e devolve { "BrValidators::CPF" => ["format", ...] }.

## `test/boleto_test.rb`

- `describe BrValidators::Boleto do`: Linhas digitáveis fictícias, montadas só para os testes.

## `test/cep_test.rb`

- `describe BrValidators::CEP do`: CEPs usados só como exemplo de formato.

## `test/chave_acesso_test.rb`

- `describe BrValidators::ChaveAcesso do`: Chaves fictícias: emitente com o CNPJ de exemplo 11.222.333/0001-81 ou com o CNPJ alfanumérico do manual da Receita (12.ABC.345/01DE-35).

## `test/cnpj_test.rb`

- `describe BrValidators::CNPJ do`: CNPJs fictícios, gerados só para os testes. O 12.ABC.345/01DE-35 é o exemplo do manual da Receita Federal.

- `assert subject.valid?("12ABCI3450DE60")`: Válidos com letras ASCII...

- `refute subject.valid?("12abcı3450de60")`: ...mas "ı" (i sem ponto), "ſ" (s longo) e "ß" não são letras de CNPJ.

## `test/cns_test.rb`

- `describe BrValidators::CNS do`: Números de CNS fictícios, gerados só para os testes com as rotinas do Ministério da Saúde.

## `test/consulta_test.rb`

- `describe BrValidators::Consulta do`: Nenhum teste chama a internet: as consultas usam um cliente falso, e o cliente HTTP de verdade conversa com um servidor de mentira na própria máquina.

- `let(:cliente) do`: Responde sempre o mesmo [status, corpo] e guarda os endereços pedidos.

- `responder(200, "{\"city\":\"S\xE3o Paulo\"}".b)`: Net::HTTP entrega o corpo sem encoding (binário).

- `def servidor_local(resposta)`: Servidor de mentira: aceita uma conexão, lê o pedido e devolve uma resposta fixa.

- `def ler_cabecalhos(conexao)`: Linhas do pedido HTTP até a linha em branco que fecha os cabeçalhos.

## `test/cpf_test.rb`

- `describe BrValidators::CPF do`: CPFs fictícios, gerados só para os testes.

- `describe "entradas copiadas ou corrompidas" do`: Texto copiado de PDF ou de site costuma trazer espaço não separável (U+00A0), e texto corrompido pode ter bytes que não são UTF-8 válido.

## `test/documentos_test.rb`

- `describe "br_validators/documentos" do`: require "br_validators/documentos" é a saída para o app que já tem um CpfValidator próprio. Cada teste roda o código num Ruby separado, porque neste processo os validadores do ActiveModel já foram carregados pelo test_helper.

## `test/js/resultado.test.mjs`

- `import assert from "node:assert/strict";`: Testes das funções da página: node --test "test/js/*.test.mjs"

## `test/pix_test.rb`

- `describe BrValidators::Pix do`: Chaves fictícias, criadas só para os testes.

## `test/placa_test.rb`

- `describe BrValidators::Placa do`: Placas fictícias; ABC-1234 → ABC1C34 é o exemplo da Resolução CONTRAN 780/2019.

## `test/processo_cnj_test.rb`

- `describe BrValidators::ProcessoCNJ do`: Números fictícios (unidade de origem 9999), gerados só para os testes.

## `test/renavam_test.rb`

- `describe BrValidators::RENAVAM do`: Códigos fictícios, gerados só para os testes.

## `test/telefone_test.rb`

- `describe BrValidators::Telefone do`: Números fictícios, criados só para os testes.

## `test/test_helper.rb`

- `require "simplecov"`: A cobertura precisa começar antes de carregar a gem, senão o SimpleCov não vê as linhas que rodam no require.

- `minimum_coverage 100`: Toda linha da gem precisa ser executada por algum teste.

## `test/titulo_eleitor_test.rb`

- `describe BrValidators::TituloEleitor do`: 1023 8501 0671 é o exemplo da OBMEP; os outros são fictícios, gerados para os testes.

