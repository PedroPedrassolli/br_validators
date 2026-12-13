import { DOCUMENTOS, descrever, realce, trechoRuby, urlDaValidacao } from "./resultado.mjs";

const formulario = document.querySelector("#formulario");
const valor = document.querySelector("#valor");
const rotulo = document.querySelector("#rotulo");
const dica = document.querySelector("#dica");
const validar = document.querySelector("#validar");
const exemplo = document.querySelector("#exemplo");
const resultado = document.querySelector("#resultado");
const trecho = document.querySelector("#trecho");
const rails = document.querySelector("#rails");
const botaoTema = document.querySelector("#tema");
const corDaBarra = document.querySelector('meta[name="theme-color"]');

const ESPERA_MAXIMA_MS = 10_000;

const ICONES = {
  valido: "M5 12.5l4.5 4.5L19 7.5",
  invalido: "M6.5 6.5l11 11M17.5 6.5l-11 11",
  erro: "M12 6.5v7M12 17.5v.01",
};

let pedidoAtual = 0;

function documentoAtual() {
  return formulario.elements.documento.value;
}

function criar(tag, texto, classe) {
  const elemento = document.createElement(tag);
  if (texto != null) elemento.textContent = texto;
  if (classe) elemento.className = classe;
  return elemento;
}

function icone(estado) {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("fill", "none");
  svg.setAttribute("stroke", "currentColor");
  svg.setAttribute("stroke-width", "2.75");
  svg.setAttribute("stroke-linecap", "round");
  svg.setAttribute("stroke-linejoin", "round");
  svg.setAttribute("aria-hidden", "true");
  const caminho = document.createElementNS("http://www.w3.org/2000/svg", "path");
  caminho.setAttribute("d", ICONES[estado]);
  svg.append(caminho);
  return svg;
}

function botaoCopiar(texto) {
  const botao = criar("button", "Copiar", "copiar");
  botao.type = "button";
  botao.dataset.texto = texto;
  return botao;
}

function mostrar({ estado, titulo, dados, motivo }) {
  const veredito = criar("p", null, "veredito");
  veredito.dataset.estado = estado;
  veredito.append(icone(estado), criar("strong", titulo));
  const partes = [veredito];

  if (motivo) partes.push(criar("p", motivo, "motivo"));

  if (dados.length > 0) {
    const lista = criar("dl", null, "dados");
    for (const [nome, texto] of dados) {
      const valorDado = criar("dd");
      valorDado.append(criar("code", texto));
      if (nome === "Formatado") valorDado.append(botaoCopiar(texto));
      lista.append(criar("dt", nome), valorDado);
    }
    partes.push(lista);
  }

  resultado.replaceChildren(...partes);

  const semMovimento = matchMedia("(prefers-reduced-motion: reduce)").matches;
  resultado.scrollIntoView({ block: "nearest", behavior: semMovimento ? "auto" : "smooth" });
}

function atualizarTrecho(resposta = null) {
  const documento = documentoAtual();
  const texto = valor.value.trim() || DOCUMENTOS[documento].exemplo;
  const partes = trechoRuby(documento, texto, resposta).flatMap((linha) => [
    ...realce(linha).map(([tipo, pedaco]) => (tipo ? criar("span", pedaco, tipo) : pedaco)),
    "\n",
  ]);
  trecho.replaceChildren(...partes);
  rails.textContent = `validates :${documento}, ${documento}: true`;
}

function limparResultado() {
  pedidoAtual++;
  validar.disabled = false;
  resultado.replaceChildren();
}

function ajustarCampo() {
  const campo = DOCUMENTOS[documentoAtual()];
  rotulo.textContent = campo.rotulo;
  dica.textContent = campo.dica;
  valor.placeholder = campo.mascara;
  valor.inputMode = campo.teclado;
  atualizarTrecho();
}

formulario.addEventListener("submit", async (evento) => {
  evento.preventDefault();
  const pedido = ++pedidoAtual;

  validar.disabled = true;
  resultado.replaceChildren(criar("p", "Validando…", "carregando"));

  let resposta;
  try {
    const retorno = await fetch(urlDaValidacao(documentoAtual(), valor.value), {
      signal: AbortSignal.timeout(ESPERA_MAXIMA_MS),
    });
    resposta = await retorno.json();
  } catch {
    resposta = { erro: "O servidor não respondeu. Confira a conexão e tente de novo." };
  }

  if (pedido !== pedidoAtual) return;
  validar.disabled = false;
  mostrar(descrever(resposta));
  atualizarTrecho(resposta.erro ? null : resposta);
});

exemplo.addEventListener("click", () => {
  valor.value = DOCUMENTOS[documentoAtual()].exemplo;
  formulario.requestSubmit();
});

formulario.addEventListener("change", (evento) => {
  if (evento.target.name !== "documento") return;
  limparResultado();
  valor.value = "";
  ajustarCampo();
  history.replaceState(null, "", `?documento=${documentoAtual()}`);
});

valor.addEventListener("input", () => {
  if (resultado.hasChildNodes()) limparResultado();
  atualizarTrecho();
});

document.addEventListener("click", async (evento) => {
  const botao = evento.target.closest("button.copiar");
  if (!botao) return;
  const alvo = botao.dataset.copiar && document.getElementById(botao.dataset.copiar);
  try {
    await navigator.clipboard.writeText(botao.dataset.texto ?? alvo.textContent);
    botao.textContent = "Copiado";
    botao.dataset.estado = "copiado";
  } catch {
    if (alvo) getSelection().selectAllChildren(alvo);
    botao.textContent = alvo ? "Selecionado" : "Não deu para copiar";
  }
  clearTimeout(Number(botao.dataset.espera));
  botao.dataset.espera = setTimeout(() => {
    botao.textContent = "Copiar";
    delete botao.dataset.estado;
  }, 1500);
});

function mostrarTema() {
  const claro = document.documentElement.dataset.tema === "claro";
  const rotuloTema = claro ? "Mudar para o tema escuro" : "Mudar para o tema claro";
  botaoTema.setAttribute("aria-label", rotuloTema);
  botaoTema.title = rotuloTema;
  corDaBarra.content = claro ? "#fafafc" : "#09090f";
}

botaoTema.addEventListener("click", () => {
  const claro = document.documentElement.dataset.tema !== "claro";
  if (claro) document.documentElement.dataset.tema = "claro";
  else delete document.documentElement.dataset.tema;
  try {
    localStorage.setItem("tema", claro ? "claro" : "escuro");
  } catch {}
  mostrarTema();
});

formulario.addEventListener("pointermove", (evento) => {
  const caixa = formulario.getBoundingClientRect();
  formulario.style.setProperty("--x", `${evento.clientX - caixa.left}px`);
  formulario.style.setProperty("--y", `${evento.clientY - caixa.top}px`);
});

const doLink = new URLSearchParams(location.search).get("documento");
if (Object.hasOwn(DOCUMENTOS, doLink ?? "")) formulario.elements.documento.value = doLink;
mostrarTema();
ajustarCampo();
