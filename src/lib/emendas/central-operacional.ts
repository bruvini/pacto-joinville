import type {Tables} from "@/integrations/supabase/types";
import {pendenciasFinanceirasEmenda,csvExcelSeguro,type FontesGerenciais,type ResumoGerencial} from "./gerencial";
import {gruposSolicitacaoCompletos,assinaturaNeCompleta} from "./assinaturas-formalizacao";
export type CadastroCentral=Tables<"emendas">;
type L=Tables<"emenda_lancamentos">;
export type FontesCentral=FontesGerenciais&{
 lancamentos:L[];
 etapas:Pick<Tables<"emenda_etapas_documentais">,"id"|"lancamento_id"|"etapa"|"coord_orcamentos_confirmada"|"dotacao"|"fonte"|"conferido_em"|"numero_sei"|"link_sei"|"valor_solicitado">[];
 pareceres:Pick<Tables<"emenda_pareceres_financeiros">,"id"|"lancamento_id"|"desfecho"|"ocorrido_em">[];
 assinaturas:Pick<Tables<"emenda_assinaturas_conferidas">,"id"|"lancamento_id"|"papel">[];
 fluxos:Pick<Tables<"emenda_fluxo_documentos">,"id"|"lancamento_id"|"contexto"|"reaberto_em"|"enviado_em"|"anulacao_id">[];
 assinaturasFluxo:Pick<Tables<"emenda_fluxo_assinaturas">,"id"|"documento_id"|"papel">[];
 matrizes:Pick<Tables<"emenda_subempenho_matrizes">,"id"|"emenda_id"|"tipo"|"ativa">[];
 institucionalAtiva:boolean;
};
export type AlvoCentral={secao?:"formalizacao-ne"|"competencias-subempenhos"|"distribuicao-ne"|"fechamento-ne"|"configuracao-assinaturas-emenda";competencia?:string;subempenho?:string;etapa?:"solicitacao_liquidacao"|"movimento_liquidacao"|"aviso_subempenho"|"pagamento"};
const uuid=(v:unknown):v is string=>typeof v==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(v);
export function validarAlvoCentral(v:Record<string,unknown>):AlvoCentral{
 const r:AlvoCentral={};
 if(["formalizacao-ne","competencias-subempenhos","distribuicao-ne","fechamento-ne","configuracao-assinaturas-emenda"].includes(String(v.secao)))r.secao=v.secao as AlvoCentral["secao"];
 if(uuid(v.competencia))r.competencia=v.competencia;
 if(uuid(v.subempenho))r.subempenho=v.subempenho;
 if(["solicitacao_liquidacao","movimento_liquidacao","aviso_subempenho","pagamento"].includes(String(v.etapa)))r.etapa=v.etapa as AlvoCentral["etapa"];
 return r;
}
export type PendenciaCentral={id:string;emendaId:string;lancamentoId?:string;tipo:string;prioridade:"critico"|"atencao"|"informativo";titulo:string;descricao:string;numeroNe:string;competencia:string;setor:string;valor:number|null;prazo:string|null;alvo:AlvoCentral};
const ordem={critico:0,atencao:1,informativo:2};
const etapas=["solicitacao_liquidacao","movimento_liquidacao","aviso_subempenho"] as const;
const dinheiro=(v:number|null|undefined)=>v!=null&&Number.isFinite(Number(v))?Math.round(Number(v)*100):null;
const somar=(vs:(number|null|undefined)[])=>{let n=0;for(const v of vs){const c=dinheiro(v);if(c===null)return null;n+=c;}return n/100;};
const minus=(a:number|null,b:number|null)=>a===null||b===null?null:(Math.round(a*100)-Math.round(b*100))/100;
const agrupar=<T,>(rows:T[],key:(r:T)=>string|null|undefined)=>{const m=new Map<string,T[]>();for(const r of rows){const k=key(r);if(k){const a=m.get(k)??[];a.push(r);m.set(k,a);}}return m;};
export function recortarCentral(f:FontesCentral,ids:Set<string>):FontesCentral{
 const porEmenda=<T extends {emenda_id:string|null}>(rs:T[])=>rs.filter(r=>r.emenda_id&&ids.has(r.emenda_id));
 const lancamentos=porEmenda(f.lancamentos).filter(l=>!l.excluido_em&&l.status!=="cancelado");
 const lancIds=new Set(lancamentos.map(l=>l.id)),subempenhos=porEmenda(f.subempenhos).filter(s=>lancIds.has(s.lancamento_id)),subIds=new Set(subempenhos.map(s=>s.id));
 const porLanc=<T extends {lancamento_id:string|null}>(rs:T[])=>rs.filter(r=>r.lancamento_id&&lancIds.has(r.lancamento_id));
 const fluxos=porLanc(f.fluxos),docIds=new Set(fluxos.map(d=>d.id));
 return {lancamentos,subempenhos,nes:porLanc(f.nes),competencias:porLanc(f.competencias),pagamentos:porLanc(f.pagamentos),parcelas:porLanc(f.parcelas),documentos:f.documentos.filter(d=>d.subempenho_id&&subIds.has(d.subempenho_id)),solicitacoes:porEmenda(f.solicitacoes),etapas:porLanc(f.etapas),pareceres:porLanc(f.pareceres),assinaturas:porLanc(f.assinaturas),fluxos,assinaturasFluxo:f.assinaturasFluxo.filter(a=>docIds.has(a.documento_id)),matrizes:porEmenda(f.matrizes),institucionalAtiva:f.institucionalAtiva};
}
export function proximaFormalizacao(l:L,f:FontesCentral){
 const nota=f.solicitacoes.find(s=>s.id===l.solicitacao_id);
 if(l.status==="emitido"){
  const d=f.fluxos.find(x=>x.lancamento_id===l.id&&x.contexto==="ne");
  if(!nota?.numero_ne||!d||d.reaberto_em||!assinaturaNeCompleta(f.assinaturasFluxo.filter(a=>a.documento_id===d.id)))return {tipo:"ne_documental",titulo:"Conferir registro e assinaturas da NE",setor:"ACP / SEFAZ",critico:!!d?.reaberto_em};
  return null;
 }
 if(l.status==="formalizado")return {tipo:"emissao_ne",titulo:"Aguardando emissão da NE",setor:"SEFAZ.UCG.AEO",critico:false};
 if(l.status!=="rascunho")return null;
 const es=f.etapas.filter(e=>e.lancamento_id===l.id),dot=es.find(e=>e.etapa==="dotacao");
 if(!dot?.coord_orcamentos_confirmada||!dot.dotacao?.trim()||!dot.fonte?.trim())return {tipo:"dotacao",titulo:"Confirmar dotação e fonte",setor:"Coordenação de Orçamentos / ACP",critico:false};
 const parecer=f.pareceres.filter(p=>p.lancamento_id===l.id).sort((a,b)=>b.ocorrido_em.localeCompare(a.ocorrido_em)||b.id.localeCompare(a.id))[0];
 if(parecer?.desfecho!=="aprovado"||parecer.ocorrido_em<dot.conferido_em)return {tipo:"autorizacao",titulo:"Conferir autorização financeira",setor:"Equipe financeira / ACP",critico:parecer?.desfecho==="recusado"};
 const pedido=es.find(e=>e.etapa==="solicitacao");
 if(!pedido?.numero_sei?.trim()||!/^https:\/\/\S+$/i.test(pedido.link_sei??"")||!(Number(pedido.valor_solicitado)>0))return {tipo:"solicitacao_ne",titulo:"Registrar solicitação de empenho",setor:"ACP",critico:false};
 if(gruposSolicitacaoCompletos(f.assinaturas.filter(a=>a.lancamento_id===l.id))!==5)return {tipo:"assinaturas_ne",titulo:"Conferir matriz de assinaturas da solicitação",setor:"ACP / Signatários",critico:false};
 return {tipo:"envio_ne",titulo:"Confirmar envio à SEFAZ",setor:"ACP · SEFAZ.UCG.AEO",critico:false};
}
export function pendenciasCentral(f:FontesCentral,cadastro:CadastroCentral[]):PendenciaCentral[]{
 const out:PendenciaCentral[]=[];
 const byLanc=new Map(f.lancamentos.map(l=>[l.id,l]));
 const byNe=new Map(f.nes.map(n=>[n.lancamento_id,n]));
 const subs=agrupar(f.subempenhos,s=>s.lancamento_id),docs=agrupar(f.documentos,d=>d.subempenho_id),parcelas=agrupar(f.parcelas,p=>p.subempenho_id);
 const pag=new Map(f.pagamentos.map(p=>[p.subempenho_id,p]));
 const gerenciais=agrupar(pendenciasFinanceirasEmenda(f),p=>p.lancamentoId);
 const cadastroMap=new Map(cadastro.map(c=>[c.id,c]));
 for(const l of f.lancamentos){
  const c=cadastroMap.get(l.emenda_id);
  if(!c||!["ativa","cadastrada"].includes(c.situacao))continue;
  const n=byNe.get(l.id);
  const base={emendaId:l.emenda_id,lancamentoId:l.id,numeroNe:n?.numero_ne? n.numero_ne+(n.exercicio_ne?"/"+n.exercicio_ne:""):"Sem NE emitida",competencia:l.competencia_inicial,prazo:null};
  const add=(p:Omit<PendenciaCentral,keyof typeof base|"id">&{id:string;competencia?:string;prazo?:string|null})=>out.push({...base,...p,id:l.id+":"+p.id});
  if(n?.conciliada)continue;
  if(l.status==="emitido"&&n?.modelo_financeiro==="conflito_entre_modelos"){
   add({id:"integridade",tipo:"integridade",prioridade:"critico",titulo:"Conferir integridade financeira da NE",descricao:"Modelos financeiros conflitantes; não somar duas representações do ato.",setor:"ACP / Financeiro",valor:null,alvo:{secao:"fechamento-ne"}});continue;
  }
  const formal=proximaFormalizacao(l,f);
  if(formal){add({id:formal.tipo,tipo:formal.tipo,prioridade:formal.critico?"critico":"atencao",titulo:formal.titulo,descricao:"Acesse a formalização para conferir a etapa efetiva.",setor:formal.setor,valor:null,alvo:{secao:"formalizacao-ne"}});continue;}
  if(l.status!=="emitido")continue;
  if(!n||n.status_ne!=="emitida"||n.modelo_financeiro==null||n.modelo_financeiro==="conflito_entre_modelos"||Number(n.saldo_disponivel_anular??-1)<0){
   add({id:"integridade",tipo:"integridade",prioridade:"critico",titulo:"Conferir integridade financeira da NE",descricao:"Modelo conflitante, saldo inconsistente ou projeção ausente. Não interpretar valores incertos como saldo disponível.",setor:"ACP / Financeiro",valor:null,alvo:{secao:"fechamento-ne"}});continue;
  }
  const ativos=(subs.get(l.id)??[]).filter(s=>s.status!=="cancelado");
  const recon=ativos.flatMap(s=>(docs.get(s.id)??[]).filter(d=>d.reconferencia_pendente).map(d=>({s,d})));
  if(recon.length){for(const {s,d} of recon)add({id:"reconferencia:"+d.id,tipo:"reconferencia",prioridade:"critico",titulo:"Concluir reconferência documental",descricao:"A NE está bloqueada para novas movimentações até concluir a versão vigente.",setor:"ACP / Signatários",valor:null,alvo:{secao:"competencias-subempenhos",competencia:s.competencia_id,subempenho:s.id,etapa:etapas.find(t=>t===d.tipo)}});continue;}
  if(n.ne_documental_pendente){add({id:"retificacao-ne",tipo:"retificacao_ne",prioridade:"critico",titulo:"Concluir retificação documental da NE",descricao:"A conferência documental da NE foi reaberta.",setor:"ACP / SEFAZ",valor:null,alvo:{secao:"formalizacao-ne"}});continue;}
  if(n.anulacao_documental_pendente){add({id:"anulacao",tipo:"anulacao",prioridade:"atencao",titulo:"Concluir anulação encaminhada",descricao:"Existe documento encaminhado ainda sem ato de anulação vinculado.",setor:"ACP / SEFAZ",valor:null,alvo:{secao:"fechamento-ne"}});}
  const matrizPendente=ativos.some(s=>{const tipo=s.status==="rascunho"?"solicitacao_liquidacao":s.status==="solicitado"?"movimento_liquidacao":s.status==="em_liquidacao"?"aviso_subempenho":null;return tipo&&!docs.get(s.id)?.some(d=>d.tipo===tipo)&&!f.institucionalAtiva&&!f.matrizes.some(m=>m.emenda_id===l.emenda_id&&m.tipo===tipo&&m.ativa);});
  if(matrizPendente)add({id:"matriz",tipo:"matriz",prioridade:"atencao",titulo:"Homologar regras de assinatura",descricao:"A criação do documento requer matriz institucional ou específica vigente. Solicite a homologação ao administrador.",setor:"Administração",valor:null,alvo:{secao:"configuracao-assinaturas-emenda"}});
  for(const s of ativos){
   const ds=docs.get(s.id)??[],comp=f.competencias.find(x=>x.lancamento_id===l.id&&x.competencia_id===s.competencia_id)?.competencia??"";
   const alvo={secao:"competencias-subempenhos" as const,competencia:s.competencia_id,subempenho:s.id};
   const tipo= s.status==="rascunho"?"solicitacao_liquidacao":s.status==="solicitado"?"movimento_liquidacao":s.status==="em_liquidacao"?"aviso_subempenho":undefined;
   if(tipo){
    const d=ds.find(x=>x.tipo===tipo), pendentes=d?.grupos_pendentes??[];
    if(!d&&!f.institucionalAtiva&&!f.matrizes.some(m=>m.emenda_id===l.emenda_id&&m.tipo===tipo&&m.ativa))continue;
    const titulo=!d?"Registrar "+({solicitacao_liquidacao:"solicitação de liquidação",movimento_liquidacao:"aviso de liquidação",aviso_subempenho:"aviso de subempenho"}[tipo]):pendentes.length?"Conferir assinaturas obrigatórias":d.exige_encaminhamento&&!d.encaminhamento_id?"Confirmar encaminhamento":"Concluir subetapa documental";
    add({id:"cadeia:"+s.id,tipo:!d?"documento":pendentes.length?"assinaturas":d.exige_encaminhamento&&!d.encaminhamento_id?"encaminhamento":"conclusao_documental",prioridade:"atencao",titulo,descricao:"Solicitação #"+s.sequencia+" · "+tipo.replaceAll("_"," "),setor:d?.exige_encaminhamento&&!d.encaminhamento_id&&!pendentes.length?d.destino_encaminhamento??"ACP / SEFAZ":"ACP / Signatários",valor:s.valor_solicitado,competencia:comp,alvo:{...alvo,etapa:tipo}});
   }else if(s.status==="subempenhado"){
    const p=pag.get(s.id),aviso=ds.find(d=>d.tipo==="aviso_subempenho");
    if(!p||!aviso?.conclusao_id||p.saldo_a_pagar==null||p.saldo_a_programar==null||p.saldo_a_pagar<0||p.saldo_a_programar<0){add({id:"integridade-sub:"+s.id,tipo:"integridade",prioridade:"critico",titulo:"Conferir evidência e saldo do subempenho",descricao:"Dados financeiros ausentes ou inconsistentes.",setor:"ACP / Financeiro",valor:null,competencia:comp,alvo:{...alvo,etapa:"aviso_subempenho"}});continue;}
    if(p.saldo_a_pagar>0){
     const pend=(parcelas.get(s.id)??[]).filter(x=>(x.saldo_programacao_pendente??0)>0&&x.data_prevista).sort((a,b)=>a.data_prevista!.localeCompare(b.data_prevista!))[0];
     add({id:"pagamento:"+s.id,tipo:p.saldo_a_programar>0?"programacao":"pagamento",prioridade:"atencao",titulo:p.saldo_a_programar>0?"Programar saldo do subempenho":"Conferir pagamento programado",descricao:"Saldo líquido a pagar; programação não equivale a pagamento.",setor:"ACP / Financeiro",valor:p.saldo_a_pagar,competencia:comp,prazo:pend?.data_prevista??null,alvo:{...alvo,etapa:"pagamento"}});
    }else if(!p.conciliado)add({id:"conciliacao-sub:"+s.id,tipo:"conciliacao_subempenho",prioridade:"atencao",titulo:"Conciliar pagamento do subempenho",descricao:"Saldo a pagar zerado, sem conciliação vigente.",setor:"ACP / Financeiro",valor:0,competencia:comp,alvo:{...alvo,etapa:"pagamento"}});
   }
  }
  if(n.pronta_conciliar){add({id:"conciliacao-ne",tipo:"conciliacao_ne",prioridade:"atencao",titulo:"NE apta para nova conciliação",descricao:"Conferir fotografia financeira antes de encerrar.",setor:"ACP / Financeiro",valor:n.ne_liquida,alvo:{secao:"fechamento-ne"}});}
  for(const p of gerenciais.get(l.id)??[]){
   if(!["saldo_anulavel","distribuicao_a_rever","competencia_pendente"].includes(p.tipo))continue;
   const comp=f.competencias.find(c=>c.lancamento_id===l.id&&c.competencia===p.competencia);
   if(n.pronta_conciliar||p.tipo==="saldo_anulavel"&&ativos.length>0)continue;
   add({id:p.id,tipo:p.tipo,prioridade:p.severidade,titulo:p.titulo,descricao:p.descricao,setor:"ACP / Financeiro",valor:p.valorPendente,competencia:p.competencia,alvo:p.tipo==="distribuicao_a_rever"?{secao:"distribuicao-ne"}:p.tipo==="competencia_pendente"?{secao:"fechamento-ne",competencia:comp?.competencia_id??undefined}:{secao:"fechamento-ne"}});
  }
  if(!ativos.length&&Number(n.ne_liquida)>0&&!Number(n.liberacoes_legadas)&&!n.pronta_conciliar)add({id:"sem-uso",tipo:"ne_sem_utilizacao",prioridade:"atencao",titulo:"Definir execução da NE",descricao:"NE sem compromisso ou liberação; criar solicitação ou avaliar encerramento sem execução.",setor:"ACP",valor:n.saldo_disponivel_anular,alvo:{secao:"competencias-subempenhos"}});
 }
 for(const c of cadastro){if(["ativa","cadastrada"].includes(c.situacao)&&!f.lancamentos.some(l=>l.emenda_id===c.id))out.push({id:"cadastro:"+c.id,emendaId:c.id,tipo:"sem_lancamento",prioridade:"informativo",titulo:"Emenda sem lançamento ativo",descricao:"Conferir cadastro e preparar lançamento quando aplicável.",numeroNe:"—",competencia:c.competencia_inicial??"",setor:"ACP",valor:null,prazo:null,alvo:{}});}
 return out.sort((a,b)=>ordem[a.prioridade]-ordem[b.prioridade]||(a.prazo??"9999").localeCompare(b.prazo??"9999")||a.id.localeCompare(b.id));
}
export function indicadoresCentral(f:FontesCentral,cadastro:CadastroCentral[],resumos:ResumoGerencial[]){
 const m=new Map(resumos.map(r=>[r.id,r]));
 const nes=f.nes.filter(n=>["emitida","encerrada"].includes(n.status_ne??""));
 const desconhecidas=f.lancamentos.filter(l=>l.status==="emitido"&&!nes.some(n=>n.lancamento_id===l.id));
 const conflito=nes.filter(n=>n.modelo_financeiro==="conflito_entre_modelos"||!["modelo_legado","novo_subempenho","sem_movimentacao"].includes(n.modelo_financeiro??""));
 const autoriz= somar(cadastro.map(c=>m.get(c.id)?.valor_autorizado_vigente));
 const reservado= somar(cadastro.map(c=>m.get(c.id)?.valor_reservado));
 const empenhado=desconhecidas.length?null:somar(nes.map(n=>n.ne_liquida));
 const novo=nes.filter(n=>["novo_subempenho","sem_movimentacao"].includes(n.modelo_financeiro??""));
 const legado=nes.filter(n=>n.modelo_financeiro==="modelo_legado");
 const semConflito=new Set([...novo,...legado].map(n=>n.lancamento_id));
 const novasPag=f.pagamentos.filter(p=>semConflito.has(p.lancamento_id));
 const faltamPagamentos=f.subempenhos.some(s=>semConflito.has(s.lancamento_id)&&!novasPag.some(p=>p.subempenho_id===s.id));
 const pagoNovo=somar(novo.map(n=>n.pago_liquido_novo)),pagoLegado=somar(legado.map(n=>n.pago_legado));
 const compromisso=somar(novo.map(n=>n.compromissos_novos)),liberadoLegado=somar(legado.map(n=>n.liberacoes_legadas));
 const efetivo=somar(novo.map(n=>n.subempenhos_confirmados_valor));
 const pagoTotal=conflito.length||desconhecidas.length||pagoNovo===null||pagoLegado===null?null:somar([pagoNovo,pagoLegado]);
 const divergencia=empenhado!==null&&somar(cadastro.map(c=>m.get(c.id)?.valor_empenhado))!==empenhado;
 const disponivel=conflito.length||desconhecidas.length||divergencia?null:somar(nes.map(n=>n.saldo_disponivel_anular));
 const residual=conflito.length||desconhecidas.length||divergencia||compromisso===null||liberadoLegado===null?null:minus(empenhado,somar([compromisso,liberadoLegado]));
 const percentual=pagoTotal!==null&&autoriz!==null&&autoriz>0&&pagoTotal>=0&&pagoTotal<=autoriz&&!divergencia?100*pagoTotal/autoriz:null;
 return {autoriz,reservado,empenhado,compromisso,efetivo,programado:faltamPagamentos?null:somar(novasPag.map(p=>p.valor_programado)),pagoBruto:faltamPagamentos?null:somar(novasPag.map(p=>p.valor_pago_bruto)),pagoNovo,pagoLegado,pagoTotal,liberadoLegado,saldoPagar:minus(efetivo,pagoNovo),residual,disponivel,percentual,conciliadas:nes.filter(n=>n.conciliada).length,conflitos:conflito.length,desconhecidas:desconhecidas.length,divergencia,nes:nes.length};
}
export function intervalosCentral(f:FontesCentral){
 const dias=(a:string|null|undefined,b:string|null|undefined)=>{if(!a||!b||!/^\d{4}-\d{2}-\d{2}/.test(a)||!/^\d{4}-\d{2}-\d{2}/.test(b))return null;const n=(Date.parse(b.slice(0,10))-Date.parse(a.slice(0,10)))/86400000;return Number.isFinite(n)&&n>=0?n:null;};
 const sol=new Map(f.solicitacoes.map(s=>[s.id,s])),sub=new Map(f.subempenhos.map(s=>[s.id,s]));
 const avisos=new Map(f.documentos.filter(d=>d.tipo==="aviso_subempenho"&&d.conclusao_id&&!d.revisao_de_concluida).map(d=>[d.subempenho_id,d.data_documento]));
 const ativos=f.subempenhos.filter(s=>s.status==="subempenhado"&&avisos.has(s.id));
 const parcelas=f.parcelas.filter(p=>sub.get(p.subempenho_id??"")?.status==="subempenhado");
 const resumir=(titulo:string,pares:(number|null)[])=>{const v=pares.filter((x):x is number=>x!==null);return {titulo,n:v.length,excluidos:pares.length-v.length,media:v.length?v.reduce((a,b)=>a+b,0)/v.length:null};};
 return [resumir("Solicitação → emissão da NE",f.solicitacoes.filter(s=>["emitida","encerrada"].includes(s.status)).map(s=>dias(s.data_solicitacao,s.data_emissao))),resumir("Emissão da NE → aviso confirmado",ativos.map(s=>dias(sol.get(s.solicitacao_id)?.data_emissao,avisos.get(s.id)))),resumir("Aviso → programação vigente",parcelas.filter(p=>p.programacao_id&&Number(p.valor_programado)>0).map(p=>dias(avisos.get(p.subempenho_id),p.programacao_data_documento))),resumir("Programação vigente → pagamento",parcelas.filter(p=>p.comprovante_id&&Number(p.valor_pago_liquido)>0).map(p=>dias(p.programacao_data_documento,p.data_pagamento)))];
}
export function csvCentralPendencias(rows:PendenciaCentral[],cadastro:CadastroCentral[],instituicoes:Map<string,string>){
 const c=new Map(cadastro.map(e=>[e.id,e]));
 return csvExcelSeguro(["Emenda","Instituição","Prioridade","Tipo","Ação","NE","Competência","Setor de referência","Data prevista registrada","Valor relacionado","Descrição","ID emenda","ID lançamento","ID competência","ID subempenho","Etapa"],rows.map(p=>{const e=c.get(p.emendaId);return [e?.numero,instituicoes.get(e?.prestador_id??""),p.prioridade,p.tipo,p.titulo,p.numeroNe,p.competencia,p.setor,p.prazo,p.valor?.toFixed(2),p.descricao,p.emendaId,p.lancamentoId,p.alvo.competencia,p.alvo.subempenho,p.alvo.etapa];}));
}
