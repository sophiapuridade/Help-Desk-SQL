const $ = (s) => document.querySelector(s);
const COLUNAS = { aberto: "Na fila", atribuido: "Atribuído", em_andamento: "Em andamento", resolvido: "Resolvido" };
const PROXIMO = { atribuido: ["em_andamento", "Iniciar"], em_andamento: ["resolvido", "Resolver"] };
const PRIORIDADE = { alta: "Alta", media: "Média", baixa: "Baixa" };
let dados = { chamados: [], tecnicos: [], categorias: [], usuarios: [] };
let timer;

// Cria elementos com textContent, evitando injeção de HTML
function el(tag, classe = "", texto = "") {
  const e = document.createElement(tag);
  e.className = classe;
  e.textContent = texto;
  return e;
}

function avisar(mensagem) {
  $("#aviso").textContent = mensagem;
  clearTimeout(timer);
  timer = setTimeout(() => ($("#aviso").textContent = ""), 4000);
}

async function api(url, corpo) {
  const resposta = await fetch(url, corpo && {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(corpo),
  });
  const json = await resposta.json();
  if (!resposta.ok) throw new Error(json.erro);
  return json;
}

async function carregar() {
  dados = await api("/api/dados");
  desenhar();
}

function cartao(c) {
  const card = el("article", `chamado ${c.prioridade}`);
  card.append(
    el("span", "etiqueta", `#${c.id} · ${PRIORIDADE[c.prioridade]} · ${c.categoria}`),
    el("strong", "", c.titulo),
    el("small", "", c.descricao),
    el("small", "", `De ${c.solicitante} → ${c.tecnico ?? "aguardando técnico"}`),
  );
  if (c.atrasado) card.append(el("span", "atraso", "Fora do prazo (SLA)"));
  if (PROXIMO[c.status]) {
    const [status, rotulo] = PROXIMO[c.status];
    const botao = el("button", "", rotulo);
    botao.onclick = async () => {
      botao.disabled = true;
      try {
        await api("/api/status", { id: c.id, status });
      } catch (erro) {
        avisar(erro.message);
      }
      await carregar();
    };
    card.append(botao);
  }
  return card;
}

function desenhar() {
  const { chamados, tecnicos } = dados;
  const contar = (f) => chamados.filter(f).length;

  $("#resumo").replaceChildren(...[
    ["Na fila", contar((c) => c.status === "aberto")],
    ["Em atendimento", contar((c) => ["atribuido", "em_andamento"].includes(c.status))],
    ["Resolvidos", contar((c) => c.status === "resolvido")],
    ["Fora do prazo", contar((c) => c.atrasado)],
  ].map(([nome, valor]) => {
    const box = el("div", "indicador");
    box.append(el("small", "", nome), el("strong", "", valor));
    return box;
  }));

  $("#equipe").replaceChildren(...tecnicos.map((t) => {
    const box = el("div", "tecnico");
    const barra = el("progress");
    barra.max = t.capacidade;
    barra.value = t.chamados_ativos;
    barra.setAttribute("aria-label", `Ocupação de ${t.nome}`);
    box.append(el("strong", "", t.nome), barra,
      el("small", "", `${t.chamados_ativos} de ${t.capacidade} vagas · peso ${t.carga_ponderada}`));
    return box;
  }));

  $("#ao-vivo").replaceChildren(...[...chamados]
    .filter((c) => c.status !== "resolvido")
    .sort((a, b) => b.id - a.id)
    .slice(0, 4)
    .map((c) => {
      const item = el("li", c.prioridade);
      item.append(el("span", "", c.titulo), el("small", "", c.tecnico ? `→ ${c.tecnico}` : "na fila"));
      return item;
    }));

  const termo = $("#busca").value.toLowerCase();
  const visiveis = chamados.filter((c) => `${c.titulo} ${c.tecnico ?? ""}`.toLowerCase().includes(termo));
  $("#quadro").replaceChildren(...Object.entries(COLUNAS).map(([status, nome]) => {
    const lista = visiveis.filter((c) => c.status === status);
    const coluna = el("div", "coluna");
    coluna.append(el("h3", "", `${nome} (${lista.length})`),
      ...(lista.length ? lista.map(cartao) : [el("p", "vazio", "Nenhum chamado")]));
    return coluna;
  }));
}

function preencher(nome, itens) {
  $(`[name=${nome}]`).replaceChildren(...itens.map((i) => new Option(i.nome, i.id)));
}

function abrirFormulario() {
  preencher("usuario_id", dados.usuarios);
  preencher("categoria_id", dados.categorias);
  $("#modal").showModal();
}
document.querySelectorAll("[data-novo]").forEach((b) => (b.onclick = abrirFormulario));
$("#cancelar").onclick = () => $("#modal").close();
$("#busca").oninput = desenhar;

$("#form").onsubmit = async (evento) => {
  evento.preventDefault();
  const form = evento.target;
  const corpo = Object.fromEntries(new FormData(form));
  corpo.usuario_id = Number(corpo.usuario_id);
  corpo.categoria_id = Number(corpo.categoria_id);
  try {
    const novo = await api("/api/chamados", corpo);
    $("#modal").close();
    form.reset();
    avisar(novo.tecnico ? `Chamado #${novo.id} enviado para ${novo.tecnico}` : `Chamado #${novo.id} entrou na fila`);
    await carregar();
  } catch (erro) {
    $("#modal").close();
    avisar(erro.message);
  }
};

carregar().catch(() => avisar("Não foi possível carregar. O servidor está rodando?"));
