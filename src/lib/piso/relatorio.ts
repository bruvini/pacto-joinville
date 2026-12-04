import { situacaoDisponibilidadePiso, rotuloDisponibilidadePiso, rotuloMotivoReconferenciaPiso } from "./conferencia-federal";
import { brl } from "@/lib/format";
import { STATUS_COMPETENCIA } from "./etapas";
import { rotuloParcelaPiso } from "./parcelas";
import { formatarDataHoraEvento, formatarEventoPiso } from "./historico";
import { saldosAnulacaoPiso } from "./anulacao";
import { etapasApresentadasPiso, numeroVisualGrupoPiso, grupoConcluidoPiso, chavesGrupoPiso } from "./etapas";
import { numeroSeiCreditoPiso } from "./regras";
import { statusParticipantePiso } from "./status";
import { urlDouValida } from "./regras";
import { atraso, prazosEtapa1Piso } from "./prazos";
import { hrefSei, linkValido } from "@/lib/sei";
import { INVESTSUS_AUDIT_RULES_VERSION } from "./investsus";
import { disponibilidadeExtratoAfc, situacaoConciliacaoAfc, valorPublicacaoMunicipalComprovada } from "./conciliacao-afc";
import { secaoPanoramaExecutivoPiso, secaoAtosMunicipaisDetalhadaPiso, secaoInventarioDocumentalPiso, secaoEvidenciasOriginaisPiso, secaoHistoricoIntegralPiso } from "./relatorio-detalhamento";

const dinheiro = (v: number | null | undefined) => v == null ? "Não informado" : brl(v);
const esc = (v: unknown) =>
  String(v ?? "—").replace(
    /[&<>"]/g,
    (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c] ?? c,
  );
const data = (v?: string | null) =>
  v ? new Date(`${v.slice(0, 10)}T12:00`).toLocaleDateString("pt-BR") : "—";
const dataHora = (v?: string | null) => {
  if (!v) return "—";
  const d = new Date(v);
  return Number.isNaN(d.getTime())
    ? "—"
    : d.toLocaleString("pt-BR", { dateStyle: "short", timeStyle: "short" });
};
const arquivoMaisRecente = (arquivos: any[], categoria: string, participanteId?: string) =>
  arquivos
    .filter(
      (a) =>
        a.categoria === categoria &&
        (participanteId === undefined || a.participante_id === participanteId),
    )
    .sort((a, b) => b.enviado_em.localeCompare(a.enviado_em))[0];
const hash = (a: any) =>
  a
    ? `${esc(a.nome_original)}<br><small>SHA-256 ${esc(a.sha256)} · ${Math.round(Number(a.tamanho ?? 0) / 1024)} KB</small>`
    : "—";

export function gerarRelatorioExecutivoPiso(
  comp: any,
  participantes: any[],
  obrigacoes: any[],
  documentos: any[],
  logs: any[],
  emissor?: string,
  extras: {
    arquivos?: any[];
    ocorrencias?: any[];
    feriados?: any[];
    encaminhamentos?: any[];
    notificacoesEmail?: any[];
    conciliacaoAfc?: any;
    execucaoAfc?: any;
    reservasAfc?: any[];
    assinaturas?: any[];
    matriz?: any[];
    subempenhos?: any[];
  } = {},
  janela?: Window | null,
) {
  const arquivos = extras.arquivos ?? [],
    ocorrencias = extras.ocorrencias ?? [],
    encaminhamentos = extras.encaminhamentos ?? [],
    notificacoesEmail = extras.notificacoesEmail ?? [],
    prazosEtapa1 = comp.tipo_parcela === "decimo_terceiro"
       ? { envioInstituicoes: null, retornoInstituicoes: null, envioInvestsus: null }
       : prazosEtapa1Piso(comp.competencia),
    prazoEnvio = prazosEtapa1.envioInstituicoes,
    prazoRetorno = prazosEtapa1.retornoInstituicoes,
    prazoInvestsus = prazosEtapa1.envioInvestsus;
  const fontesRelatorio = {
    comp, participantes, obrigacoes,
    documentos,
    assinaturas: extras.assinaturas ?? [],
    matriz: extras.matriz ?? [],
    encaminhamentos,
    arquivos,
    logs,
  };
  const conciliacao = extras.conciliacaoAfc ?? null;
  const contaFms = conciliacao?.piso_afc_contas_fms ?? null;
  const reservasOutras = contaFms ? (extras.reservasAfc ?? [])
    .filter((r: any) => r.conta_id === contaFms.id &&
      r.competencia_id !== comp.id && ["confirmada", "reconferir"].includes(r.situacao))
    .reduce((acc: number, r: any) => acc + Number(r.valor_reservado ?? 0), 0) : null;
  const disponivelExtrato = disponibilidadeExtratoAfc(contaFms, reservasOutras);
  const situacaoAfc = situacaoConciliacaoAfc(comp, conciliacao, contaFms, reservasOutras);
  const excepcional=comp.portaria_conferencia?.bloqueio_financeiro===true;
  const documental=excepcional && !conciliacao;
  const situacaoDocumental=situacaoDisponibilidadePiso(comp,extras.execucaoAfc?.disponibilidade_vigente);
  const motivos=(extras.execucaoAfc?.motivos_reconferencia??[]) as string[];
  const eventos=(extras.execucaoAfc?.eventos??[]) as any[];
  const publicadoComprovado = valorPublicacaoMunicipalComprovada(comp, documentos);
  const parecerMunicipal = publicadoComprovado == null
    ? "Valor municipal não confirmado por ato documental. A apuração InvestSUS não equivale à publicação."
    : "Valor comprovado no ato municipal e vinculado ao documento SEI.";
  const quadroAfc = [
    ["Homologação federal",comp.valor_homologado],
    ["Desconto federal por compensação",comp.desconto_saldo],
    ["Acerto federal",comp.acerto_contas],
    ["Transferência federal prevista",comp.valor_transferido],
    ["Crédito efetivo no FMS",comp.credito_fms_valor],
    ["Saldo anterior declarado (não presumir disponível)",comp.saldo_afc_anterior],
    ["Saldo bancário do extrato",contaFms?.saldo_bancario],
    ["Compromissos anteriores no FMS",contaFms?.compromissos_preexistentes],
    ["Reserva em outras competências",reservasOutras],
    ["Disponibilidade líquida calculada do extrato",disponivelExtrato],
    ["Reserva desta competência (confirmada ou em reconferência)",["confirmada","reconferir"].includes(conciliacao?.situacao) ? conciliacao.valor_reservado : null],
  ].map(([nome, valor]) => `<tr><td>${esc(nome)}</td><td>${dinheiro(valor as number | null)}</td></tr>`).join("");
  const linhasInstituicoes = participantes
    .map((p) => {
      const arq = arquivoMaisRecente(arquivos, "planilha_carga", p.id),
        ocorr = ocorrencias.filter(
          (o) => o.participante_id === p.id && (!arq || o.arquivo_id === arq.id),
        );
      const status = statusParticipantePiso(p, Boolean(arq), ocorr.length);
      return `<tr><td><b>${esc(p.prestadores?.nome_instituicao)}</b></td><td>${data(p.data_envio)}${atraso(p.data_envio, prazoEnvio) ? '<br><b class="late">Em atraso</b>' : ""}<br><small>Prazo ${data(prazoEnvio)}</small></td><td>${data(p.data_retorno)}${atraso(p.data_retorno, prazoRetorno) ? '<br><b class="late">Em atraso</b>' : ""}<br><small>Prazo ${data(prazoRetorno)}</small></td><td>${esc(status.rotulo)}</td><td>${hash(arq)}</td><td>${p.auditoria_resumo?.linhas ?? 0}</td><td>${p.auditoria_resumo?.erros ?? 0}</td><td>${p.auditoria_resumo?.alertas ?? 0}</td><td>${ocorr.length}</td></tr>`;
    })
    .join("");
  const ocorrCarga = ocorrencias
    .filter((o) => o.categoria === "carga")
    .map(
      (o) =>
        `<tr><td>${esc(o.instituicao_nome)}</td><td>${o.linha ?? "—"}</td><td>${esc(o.cpf_mascarado)}</td><td>${esc(o.cnes)}</td><td>${esc(o.descricao)}</td></tr>`,
    )
    .join("");
  const auditoriaAtual =
      Number(comp.investsus_auditoria?.versao_regras ?? 0) === INVESTSUS_AUDIT_RULES_VERSION,
    cruz = auditoriaAtual ? comp.investsus_auditoria?.conciliacao ?? {} : {},
    arquivoInvest = arquivoMaisRecente(arquivos, "investsus"),
    arquivoPortaria = arquivoMaisRecente(arquivos, "portaria_gm");
  const tabelaConciliacao = (titulo: string, filtro: (o: any) => boolean) => {
    const linhas = ocorrencias
      .filter(
        (o) =>
          o.categoria === "conciliacao" &&
          (!arquivoInvest || o.arquivo_id === arquivoInvest.id) &&
          filtro(o),
      )
      .map(
        (o) =>
          `<tr><td>${esc(o.instituicao_nome)}</td><td>${o.linha ?? "—"}</td><td>${esc(o.cpf_mascarado)}</td><td>${esc(o.cnes)}</td><td>${esc(o.descricao)}</td></tr>`,
      )
      .join("");
    return `<h4>${titulo}</h4><table><thead><tr><th>Instituição</th><th>Linha</th><th>CPF mascarado</th><th>CNES</th><th>Ocorrência</th></tr></thead><tbody>${linhas || '<tr><td colspan="5">Nenhum registro.</td></tr>'}</tbody></table>`;
  };
  const linhasObrig = obrigacoes
    .map((o) => {
      const p = participantes.find((x) => x.id === o.participante_id);
      const solicitacao = documentos.find(
        (d) => d.tipo === "solicitacao_ne" && d.obrigacao_id === o.id,
      );
      const nota = documentos.find(
        (d) => d.tipo === "nota_empenho" && d.obrigacao_id === o.id,
      );
      const encaminhamentoSolicitacao = encaminhamentos
        .filter((e) => e.documento_id === solicitacao?.id)
        .sort((a, b) => String(b.ocorrido_em ?? "").localeCompare(String(a.ocorrido_em ?? "")))[0];
      const situacaoSolicitacao =
        encaminhamentoSolicitacao?.acao === "encaminhado"
          ? `Encaminhada para ${esc(encaminhamentoSolicitacao.destino)}`
          : "Pendente de encaminhamento";
      const linkProcesso = linkValido(o.link_processo_sei)
        ? `<a href="${esc(hrefSei(o.link_processo_sei))}">Abrir no SEI</a>`
        : "—";
      const primeira = obrigacoes.find(x=>x.participante_id===o.participante_id)?.id === o.id;
      return `<tr><td>${esc(p?.prestadores?.nome_instituicao)}</td><td>${esc(o.processo_sei)}<br><small>${linkProcesso}</small></td><td>${esc(o.fonte)}</td><td>${esc(o.cr_dotacao)}</td><td>${primeira ? dinheiro(p?.valor_devido) : "—"}</td><td>${dinheiro(o.valor_empenhado)}</td>
      <td>${dinheiro(o.valor_a_liquidar)}</td>
      <td>${o.valor_empenhado==null || o.valor_a_liquidar==null ? "Não informado" :
        brl(Math.max(0,Number(o.valor_empenhado)-Number(o.valor_a_liquidar)))}</td>
      <td>Nº SEI ${esc(solicitacao?.numero_sei)}<br>${data(solicitacao?.data_documento)}<br>
        <small>${linkValido(solicitacao?.link_sei) ? `<a href="${esc(hrefSei(solicitacao.link_sei))}">Abrir no SEI</a>` : "Sem link SEI"}</small><br><small>${situacaoSolicitacao}</small></td>
      <td>NE: ${esc(nota?.numero)}<br><small>Documento SEI nº ${esc(nota?.numero_sei)}</small><br><small>${data(nota?.data_documento)}</small><br>
        <small>${linkValido(nota?.link_sei) ? `<a href="${esc(hrefSei(nota.link_sei))}">Abrir NE no SEI</a>` : "Sem link SEI"}</small></td></tr>`;
    })
    .join("");
  const linkEvento=(numero:any,url:any)=>linkValido(url)?`<a href="${esc(hrefSei(url))}">SEI ${esc(numero)}</a>`:`SEI ${esc(numero)}`;
  const linhasPag = excepcional && extras.execucaoAfc?.integrada ? eventos.map(e=>{
    const p=participantes.find(x=>x.id===e.participante_id);
    return `<tr><td>${esc(p?.prestadores?.nome_instituicao)}</td><td>${data(e.programacao_data)} · ${linkEvento(e.programacao_sei,e.programacao_link)} · ${dinheiro(e.valor)}</td><td>${e.pago_em?data(e.data_pagamento)+" · "+linkEvento(e.comprovante_sei,e.comprovante_link):"Pendente"}</td><td>${dinheiro(e.pago_em?e.valor:null)}</td><td>${e.pago_em?"Comprovante registrado":"Programação não equivale a pagamento"}</td></tr>`;
  }).join("") : obrigacoes
    .map((o) => {
      const p = participantes.find((x) => x.id === o.participante_id);
      const programacao = documentos.find((d) => d.tipo === "programacao_pagamento" && d.obrigacao_id === o.id);
      return `<tr><td>${esc(p?.prestadores?.nome_instituicao)}</td><td>${data(programacao?.data_documento ?? o.data_programacao)}</td><td>${data(o.data_pagamento)}</td><td>${dinheiro(o.data_pagamento && o.valor_pago != null ? o.valor_pago : null)}</td><td>${esc(o.observacao)}</td></tr>`;
    })
    .join("");
  const linhasNotificacoes = excepcional && extras.execucaoAfc?.integrada ? eventos.filter(e=>e.comunicado_em).map(e=>{
    const p=participantes.find(x=>x.id===e.participante_id);
    return `<tr><td>${esc(p?.prestadores?.nome_instituicao)} · ${dinheiro(e.valor)}</td><td>${esc(e.comunicacao_destinatarios?.join("; "))}</td><td>${esc(e.comunicacao_assunto)}</td><td>${data(e.comunicacao_data)}</td><td>Registro documental em ${dataHora(e.comunicado_em)}</td><td>${linkEvento(e.comunicacao_sei,e.comunicacao_link)}</td></tr>`;
  }).join("") : participantes
    .filter((p) => !p.sem_elegiveis)
    .map((p) => {
      const notificacao = notificacoesEmail.find((n) => n.participante_id === p.id);
      const linkProcesso = linkValido(notificacao?.processo_sei_link)
        ? `<a href="${esc(hrefSei(notificacao.processo_sei_link))}">Abrir no SEI</a>`
        : "—";
      const destinatarios = Array.isArray(notificacao?.destinatarios)
        ? notificacao.destinatarios.join("; ")
        : "—";
      return `<tr><td>${esc(p.prestadores?.nome_instituicao)}</td><td>${esc(destinatarios)}</td><td>${esc(notificacao?.assunto)}</td><td>${dataHora(notificacao?.enviado_em)}</td><td>${esc(notificacao?.enviado_por_nome)}</td><td>${esc(notificacao?.processo_sei_numero)}<br><small>${linkProcesso}</small></td></tr>`;
    })
    .join("");
  const coberturaP4 = extras.execucaoAfc?.vigente ? extras.execucaoAfc.cobertura : null;
  const saldosAnulacao = comp.portaria_conferencia?.bloqueio_financeiro && (!coberturaP4 || coberturaP4.saldo_nao_coberto!==0) ? [] : saldosAnulacaoPiso(obrigacoes);
  const linhasAnulacao = saldosAnulacao.map(s => {
    const instituicao = participantes.find(p => p.id === s.participanteId)?.prestadores?.nome_instituicao;
    const solicitacao = documentos.find(d => d.obrigacao_id === s.obrigacaoId && d.tipo === "solicitacao_anulacao");
    const aviso = documentos.find(d => d.obrigacao_id === s.obrigacaoId && d.tipo === "aviso_anulacao");
    const enviada = encaminhamentos.filter(e => e.documento_id === solicitacao?.id).sort(
      (a,b) => String(a.ocorrido_em).localeCompare(String(b.ocorrido_em))).at(-1)?.acao === "encaminhado";
    const link = (d: any) => linkValido(d?.link_sei)
      ? `<a href="${esc(hrefSei(d.link_sei))}">Abrir SEI</a>` : "—";
    return `<tr><td>${esc(instituicao)}</td><td>${brl(s.empenhado)}</td><td>${brl(s.necessario)}</td><td>${brl(s.previsto)}</td><td>${s.anulado==null?"Pendente":brl(s.anulado)}</td><td>${esc(solicitacao?.numero_sei)}<br>${link(solicitacao)}<br>${enviada?"Enviada à SEFAZ":"Envio pendente"}</td><td>${esc(aviso?.numero_sei)}<br>${link(aviso)}</td></tr>`;
  }).join("");
  const etapas = etapasApresentadasPiso(comp.tipo_parcela, saldosAnulacao.length > 0).map(
    (e) =>
      `<tr><td>${numeroVisualGrupoPiso(e.n, comp.tipo_parcela)}. ${esc(e.titulo)}${e.n === 3 ? " e confirmação do recurso no FMS" : ""}</td><td>${grupoConcluidoPiso(e.n, comp.etapas_concluidas, comp.etapas_reconferir ?? []) ? '<b class="ok">Concluída</b>' : "Pendente"}</td><td>${chavesGrupoPiso(e.n).some(k => (comp.etapas_reconferir ?? []).includes(k)) ? "Reconferir" : "—"}</td></tr>`,
  ).join("");
  const resumoInstituicoes = participantes
    .map((p) => {
      const os = obrigacoes.filter((o) => o.participante_id === p.id);
      const pagamentosRegistrados = os.filter(o => o.data_pagamento && o.valor_pago != null);
      const valorPago = pagamentosRegistrados.length
        ? pagamentosRegistrados.reduce((t, o) => t + Number(o.valor_pago), 0) : null;
      return `<tr><td>${esc(p.prestadores?.nome_instituicao)}</td><td>${dinheiro(p.valor_devido)}</td><td>${dinheiro(valorPago)}</td></tr>`;
    })
    .join("");
  const timeline = logs
    // Resumo auditável do PDF; o histórico integral permanece disponível no PACTO.
    .filter(l => /import|portaria|homolog|cr[eé]dito|financ|empenh|anula|assin|encaminh|pagam|conclu|reconfer|AFC/i
      .test(String(l.acao ?? "") + " " + JSON.stringify(l.detalhes ?? {})))
    .map((l) => {
      const evento = formatarEventoPiso(l);
      return `<li><b>${esc(evento.titulo)}</b><br><span>${formatarDataHoraEvento(l.data_hora)} · ${esc(l.usuario_nome || "Sistema")}</span>${evento.linhas.length ? `<br><small>${evento.linhas.map(esc).join(" · ")}</small>` : ""}</li>`;
    })
    .join("");
  const linkDou = urlDouValida(comp.portaria_gm_url_dou)
    ? `<a href="${esc(comp.portaria_gm_url_dou)}">Abrir publicação oficial no DOU</a>`
    : "—";
  const linkCredito = linkValido(comp.credito_fms_link)
    ? `<a href="${esc(hrefSei(comp.credito_fms_link))}">Abrir Informação no SEI</a>`
    : "—";
  const html = `<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>Relatório Executivo - Piso ${esc(rotuloParcelaPiso(comp))}</title><style>
  *{box-sizing:border-box}body{font-family:"Segoe UI",Arial,sans-serif;color:#17263a;margin:12mm;font-size:10px;line-height:1.45}.head{border-bottom:3px solid #003b69;padding-bottom:10px}.head h1{margin:0;color:#003b69;font-size:19px}.head p{margin:4px 0;color:#607086}h2{break-after:avoid;border-left:4px solid #2d9ed1;padding-left:8px;color:#003b69;font-size:13px;margin:18px 0 7px}h3,h4{color:#174f78;font-size:11px;margin:12px 0 5px;break-after:avoid}.cards{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:6px}.card{border:1px solid #d9e1ea;border-radius:7px;padding:8px;min-width:0}.card small{display:block;color:#687586}.card b{font-size:13px;color:#003b69;overflow-wrap:anywhere}.lead{font-size:11px}.resumo-paineis{display:grid;grid-template-columns:repeat(2,1fr);gap:8px;margin:8px 0}.resumo-paineis>div{padding:10px;border:1px solid #d9e1ea;border-radius:6px}.bloco-documental{border:1px solid #d9e1ea;border-radius:7px;padding:10px;margin:12px 0;break-inside:auto}.bloco-documental h3{margin-top:0}.subnote{color:#4b5d6b;font-size:9px}.pendente{color:#a33b00}table{width:100%;border-collapse:collapse;break-inside:auto}thead{display:table-header-group}tr{break-inside:avoid}th{background:#003b69;color:#fff;text-align:left;padding:6px}td{border-bottom:1px solid #dfe5ec;padding:6px;vertical-align:top;overflow-wrap:anywhere}.tabela-chaves td:nth-child(odd){color:#536575;width:16%;font-weight:600}.tabela-documentos{font-size:9px;margin-bottom:12px}.ok{color:#13864b}.late{color:#a33b00}.note{border:1px solid #8bbbd3;background:#edf7fc;padding:8px;border-radius:6px}.warn{border-color:#e5b94e;background:#fff8df}ul{padding-left:18px}li{margin:6px 0}a{color:#006aa6;overflow-wrap:anywhere}.footer{margin-top:24px;color:#687586;font-size:8px}@page{size:A4 landscape;margin:11mm}@media print{body{margin:0}.head{margin-bottom:10px}a{text-decoration:underline}}</style></head><body onload="window.focus();window.print()">
  <header class="head"><h1>Relatório Executivo - Piso da Enfermagem</h1><p>Secretaria Municipal de Saúde de Joinville · Competência ${esc(rotuloParcelaPiso(comp))} · ${esc(STATUS_COMPETENCIA[comp.status] ?? comp.status)}</p></header>
  ${secaoPanoramaExecutivoPiso(fontesRelatorio, publicadoComprovado, documental ? rotuloDisponibilidadePiso(situacaoDocumental) : situacaoAfc, documental)}
  <h2>1. Coleta das instituições</h2><table><thead><tr><th>Instituição</th><th>Envio / prazo</th><th>Retorno / prazo</th><th>Situação</th><th>Arquivo original</th><th>Registros</th><th>Erros</th><th>Alertas</th><th>Ocorrências</th></tr></thead><tbody>${linhasInstituicoes}</tbody></table>
  <h3>1A. Auditoria das Planilhas de Carga</h3><div class="note warn">Ocorrências registradas preservando o arquivo original. O impacto sobre a continuidade depende da validação específica da etapa.</div><table><thead><tr><th>Instituição</th><th>Linha</th><th>CPF mascarado</th><th>CNES</th><th>Ocorrência</th></tr></thead><tbody>${ocorrCarga || '<tr><td colspan="5">Sem ocorrências.</td></tr>'}</tbody></table>
  <h3>1B. Envio das Planilhas de Carga ao InvestSUS</h3><table><tr><td>Data do envio</td><td>${data(comp.investsus_carga_em)}${atraso(comp.investsus_carga_em, prazoInvestsus) ? ' · <b class="late">Em atraso</b>' : ""}</td><td>Prazo fixo</td><td>${data(prazoInvestsus)}</td></tr></table>
  <h2>2. Auditoria da saída do InvestSUS e Portaria GM/MS</h2><p><b>Arquivo InvestSUS:</b> ${hash(arquivoInvest)}</p>${auditoriaAtual ? "" : '<div class="note warn">A auditoria armazenada foi calculada por regras anteriores. Reprocesse o InvestSUS antes de usar os indicadores de conciliação.</div>'}<div class="cards">${[
    ["Cargas", cruz.registros_carga],
    ["InvestSUS", cruz.registros_investsus],
    ["Localizados", cruz.localizados],
    ["Críticas", cruz.criticas],
    ["Alertas", cruz.alertas],
    ["Sem complemento", cruz.sem_complemento],
    ["Fora da conciliação", cruz.fora_conciliacao],
  ]
    .map(([l, v]) => `<div class="card"><small>${l}</small><b>${auditoriaAtual && v != null ? v : "Não apurado"}</b></div>`)
    .join("")}</div>
  <h3>2A. Conciliação Planilhas de Carga × InvestSUS</h3>${tabelaConciliacao("Críticas que exigem ação", (o) => o.severidade === "erro")}${tabelaConciliacao("Alertas para conferência", (o) => o.severidade === "alerta")}${tabelaConciliacao("Ausências sem complemento esperado", (o) => o.regra === "ausencia_sem_complemento")}${tabelaConciliacao("Fora da conciliação por erro de origem", (o) => o.regra === "fora_conciliacao_origem")}
  <h3>Portaria GM/MS</h3>${comp.portaria_conferencia?.bloqueio_financeiro ? `<p class="note">Situação federal excepcional: ${esc(comp.portaria_conferencia.situacao)}. A conferência federal isolada não autoriza execução.</p>` : ""}<table><tr><td>Número</td><td>${esc(comp.portaria_gm_numero)}</td><td>Data do ato</td><td>${data(comp.portaria_gm_data_ato)}</td></tr><tr><td>Publicação</td><td>${data(comp.portaria_gm_data_publicacao)}</td><td>Edição / seção / página</td><td>${esc(comp.portaria_gm_edicao)} / ${esc(comp.portaria_gm_secao)} / ${esc(comp.portaria_gm_pagina)}</td></tr><tr><td>PDF</td><td>${hash(arquivoPortaria)}</td><td>DOU</td><td>${linkDou}</td></tr><tr><td>Homologado</td><td>${dinheiro(comp.valor_homologado)}</td><td>Desconto</td><td>${dinheiro(comp.desconto_saldo)}</td></tr><tr><td>Acerto</td><td>${dinheiro(comp.acerto_contas)}</td><td>Transferido</td><td>${dinheiro(comp.valor_transferido)}</td></tr></table>
  ${secaoAtosMunicipaisDetalhadaPiso(fontesRelatorio)}
  <p class="note">${esc(parecerMunicipal)}</p>
  ${excepcional ? `<h3>2A. Disponibilidade financeira — acompanhamento documental</h3><p class="note">Situação vigente: <b>${esc(rotuloDisponibilidadePiso(situacaoDocumental))}</b>. Referência: ${esc(comp.manifestacao_financeira_afc?.referencia ?? "Não informada")}. Registro: ${dataHora(comp.manifestacao_financeira_afc?.registrado_em)}. Apuração com disponibilidade confirmada: ${dinheiro(situacaoDocumental==="saldo_confirmado"?comp.valor_apurado_investsus:null)}. O PACTO não administra saldo bancário nem autoriza despesa.${motivos.length ? "<br>Reconferência: "+motivos.map(x=>esc(rotuloMotivoReconferenciaPiso(x))).join("; "):""}</p>` : ""}
  <h2>4. Crédito recebido no FMS</h2><table><tr><td>Data</td><td>${data(comp.credito_fms_data)}</td><td>Valor efetivamente creditado</td><td>${dinheiro(comp.credito_fms_valor)}</td></tr><tr><td>Informação SEI</td><td>${esc(comp.credito_fms_referencia)}<br>Número SEI: ${esc(numeroSeiCreditoPiso(comp))}</td><td>Link SEI</td><td>${linkCredito}</td></tr><tr><td>Transferido / diferença</td><td>${dinheiro(comp.valor_transferido)} / ${comp.credito_fms_valor==null || comp.valor_transferido==null ? "Não informado" : brl(Number(comp.credito_fms_valor)-Number(comp.valor_transferido))}</td><td>Justificativa</td><td>${esc(comp.justificativa_credito)}</td></tr></table>
  ${documental ? "" : `  <h2>4A. Conciliação Financeira da Assistência Complementar (controle complementar)</h2><p>${comp.portaria_conferencia?.bloqueio_financeiro ? "Competência excepcional: ausência de autorização financeira impede execução e encerramento." : "A ausência de conciliação bancária não equivale a disponibilidade comprovada nem impede o encerramento operacional."}</p>
  <p class="note">Situação: <b>${esc(situacaoAfc)}</b>. Fonte no âmbito do FMS: ${esc(contaFms?.identificacao)}.
  Data do extrato: ${data(contaFms?.data_saldo)}. Número SEI: ${esc(contaFms?.documento_sei)}.
  ${linkValido(contaFms?.documento_link)
      ? `<a href="${esc(hrefSei(contaFms.documento_link))}">Abrir extrato no SEI</a>` : "Evidência SEI não informada"}.
  Crédito registrado não é somado novamente ao saldo do extrato. O desconto federal não prova disponibilidade.</p>
  <table><thead><tr><th>Componente / origem</th><th>Valor ou situação</th></tr></thead><tbody>${quadroAfc}</tbody></table>
  <h3>4B. Fundamentação da conciliação, revisão e exceções formais</h3>
  <table class="tabela-chaves"><tbody>
  <tr><td>Estado cadastral da conciliação</td><td>${esc(conciliacao?.situacao)}</td><td>Conferência registrada</td><td>${dataHora(conciliacao?.confirmada_em)}</td></tr>
  <tr><td>Justificativa de conciliação / reconferência</td><td colspan="3">${esc(conciliacao?.justificativa)}</td></tr>
  <tr><td>Identificação da fonte FMS</td><td>${esc(contaFms?.identificacao)}</td><td>Observação sobre o extrato</td><td>${esc(contaFms?.observacao)}</td></tr>
  <tr><td>Autorização excepcional (nº SEI)</td><td>${esc(conciliacao?.autorizacao_excecao_sei)}</td><td>Documento de autorização</td><td>${linkValido(conciliacao?.autorizacao_excecao_link) ? `<a href="${esc(hrefSei(conciliacao.autorizacao_excecao_link))}">Abrir autorização no SEI</a>` : "Não informado"}</td></tr>
  <tr><td>Responsável pela exceção</td><td>${esc(conciliacao?.responsavel_excecao)}</td><td>Status da revisão da compensação</td><td>${esc(conciliacao?.revisao_situacao)}</td></tr>
  <tr><td>Ofício e protocolo da revisão</td><td>${esc(conciliacao?.revisao_oficio)} · ${esc(conciliacao?.revisao_protocolo)}</td><td>Data do protocolo</td><td>${data(conciliacao?.revisao_data)}</td></tr>
  <tr><td>Fundamentação da revisão</td><td colspan="3">${esc(conciliacao?.revisao_justificativa)}</td></tr>
  <tr><td>Decisão ou resposta oficial</td><td colspan="3">${esc(conciliacao?.revisao_decisao)}</td></tr>
  </tbody></table>
  <p class="note">Saldo declarado não é disponibilidade comprovada. Reservas em reconferência permanecem comprometidas até liberação formal. Revisão administrativa não altera automaticamente os valores homologados.</p>`}
  <h2>5. Empenho e liquidação</h2><table><thead><tr><th>Instituição</th><th>Processo SEI</th><th>Fonte</th><th>CR/dotação</th><th>${excepcional ? 'Valor apurado devido' : 'Valor devido após homologação'}</th><th>Valor originalmente empenhado</th><th>Necessário após conciliação</th><th>Previsão de anulação</th><th>Solicitação de NE</th><th>Nº da NE</th></tr></thead><tbody>${linhasObrig}</tbody></table>
  <h2>6. Execução no e-Pública</h2><table><thead><tr><th>Instituição / NE</th><th>Valor da solicitação</th><th>Solicitação de Subempenho / Liquidação</th><th>Aviso de Movimento - Empenho em Liquidação</th><th>Aviso de Movimento - Subempenho</th></tr></thead><tbody>${obrigacoes.flatMap((o) => {
    const cadeias = extras.subempenhos?.filter(s=>s.obrigacao_id===o.id) ?? [{ legado: true, id: null, valor: null }];
    return cadeias.map(s=>{
    const pertence = (d:any) => d.obrigacao_id===o.id && (d.subempenho_id??null)===(s.legado?null:s.id);
    const solicitacao = documentos.find((d) => d.tipo === "solicitacao_liquidacao" && pertence(d));
    const aviso = documentos.find((d) => d.tipo === "aviso_liquidacao" && pertence(d));
    const avisoSub = documentos.find((d) => d.tipo === "aviso_subempenho" && pertence(d));
    const linkSub = linkValido(avisoSub?.link_sei)
      ? `<a href="${esc(hrefSei(avisoSub.link_sei))}">Abrir no SEI</a>`
      : "—";
    const link = (doc: any) => linkValido(doc?.link_sei)
      ? `<a href="${esc(hrefSei(doc.link_sei))}">Abrir SEI</a>` : "Link não informado";
    const ne = documentos.find(d=>d.obrigacao_id===o.id && d.tipo==="nota_empenho");
    return `<tr><td>${esc(participantes.find((p) => p.id === o.participante_id)?.prestadores?.nome_instituicao)}<br>NE ${esc(ne?.numero)}${s.sequencia ? ` · solicitação ${esc(s.sequencia)}` : ""}</td><td>${dinheiro(s.valor)}</td><td>Nº SEI ${esc(solicitacao?.numero_sei)}<br>${data(solicitacao?.data_documento)}<br>${link(solicitacao)}</td><td>Nº SEI ${esc(aviso?.numero_sei)}<br>${data(aviso?.data_documento)}<br>${link(aviso)}</td><td>Nº SEI ${esc(avisoSub?.numero_sei)}<br>${data(avisoSub?.data_documento)}<br><small>${linkSub}</small></td></tr>`;
    });
  }).join("")}</tbody></table>
  <h2>7. Pagamento</h2><table><thead><tr><th>Instituição</th><th>Programação</th><th>Pagamento</th><th>Valor pago</th><th>Observação</th></tr></thead><tbody>${linhasPag || '<tr><td colspan="5">Nenhum pagamento ou programação registrado.</td></tr>'}</tbody></table>
  <h2>7A. Anulação condicional de empenhos</h2><table><thead><tr><th>Instituição</th><th>Empenhado original</th><th>Necessário</th><th>Previsto a anular</th><th>Anulado efetivo</th><th>Solicitação e envio SEFAZ</th><th>Aviso da SEFAZ</th></tr></thead><tbody>${linhasAnulacao || '<tr><td colspan="7">Sem excedente declarado para anulação nesta competência.</td></tr>'}</tbody></table>
  <h2>8. Notificação por e-mail</h2><table><thead><tr><th>Instituição</th><th>Destinatários</th><th>Assunto</th><th>Envio registrado</th><th>Responsável</th><th>Processo SEI</th></tr></thead><tbody>${linhasNotificacoes || '<tr><td colspan="6">Nenhuma notificação registrada.</td></tr>'}</tbody></table>
  <h2>9. Validações temporais e resumo</h2><div class="cards">${[
    ["InvestSUS", comp.valor_apurado_investsus],
    ["Homologado", comp.valor_homologado],
    ["Transferido", comp.valor_transferido],
    ["Valor municipal efetivamente comprovado", publicadoComprovado],
    ["Crédito FMS efetivamente informado", comp.credito_fms_valor],
  ]
    .map(([l, v]) => `<div class="card"><small>${l}</small><b>${dinheiro(v as number | null)}</b></div>`)
    .join(
      "",
    )}</div><h3>Valores por instituição</h3><table><thead><tr><th>Instituição</th><th>Valor devido</th><th>Valor pago</th></tr></thead><tbody>${resumoInstituicoes}</tbody></table><h3>Etapas e reconferências</h3><table><thead><tr><th>Etapa</th><th>Status</th><th>Reconferência</th></tr></thead><tbody>${etapas}</tbody></table>
  <h2>10. Eventos relevantes da linha do tempo</h2><p class="note">O PDF prioriza acontecimentos financeiros e documentais. A trilha completa, sem exclusões, permanece no histórico do PACTO.</p><ul>${timeline || "<li>Sem registros.</li>"}</ul>
  <h2>11. Conclusão</h2><p>${esc(comp.conclusao_ocorrencia)}</p>
  <h2>12. Referências e critérios de leitura</h2><p>Fontes: planilhas originais das instituições, saída InvestSUS, Portaria GM/MS, atos municipais e documentos SEI, conciliação financeira do FMS, registros de obrigações, assinaturas, encaminhamentos e trilha de auditoria. Os valores não informados são explicitados; ausência de registro não significa valor zero. Os registros de assinatura são cadastrais e devem ser verificados contra o documento assinado no SEI.</p>
  ${secaoInventarioDocumentalPiso(fontesRelatorio)}
  ${secaoEvidenciasOriginaisPiso(fontesRelatorio)}
  ${secaoHistoricoIntegralPiso(fontesRelatorio)}
  <p class="footer">Emitido em ${new Date().toLocaleString("pt-BR")}${emissor ? ` por ${esc(emissor)}` : ""}. Documento gerado automaticamente; nenhum CPF completo é exibido.</p></body></html>`;
  const w = janela ?? window.open("", "_blank", "width=1200,height=900");
  if (!w) return false;
  w.document.write(html);
  w.document.close();
  return true;
}
