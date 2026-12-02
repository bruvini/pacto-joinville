import type {FontesCentral} from "./central-operacional";
import type {ResumoGerencial} from "./gerencial";
import type {Tables} from "@/integrations/supabase/types";
type R<T extends Parameters<typeof marcaTabela>[0]>=Tables<T>;
declare function marcaTabela(t:keyof import("@/integrations/supabase/types").Database["public"]["Tables"]|keyof import("@/integrations/supabase/types").Database["public"]["Views"]):void;
export type ContextoNe={
 lan:R<"emenda_lancamentos">;emenda:R<"emendas">;resumo:R<"emendas_resumo">;
 meses:R<"emenda_lancamento_meses">[];competencias:R<"emenda_competencias">[];
 etapas:R<"emenda_etapas_documentais">[];assinaturas:R<"emenda_assinaturas_conferidas">[];
 notas:R<"emenda_solicitacoes">[];pareceres:R<"emenda_pareceres_financeiros">[];
 envio:R<"emenda_envios_sefaz">|undefined;documentosFluxo:R<"emenda_fluxo_documentos">[];
 assinaturasFluxo:R<"emenda_fluxo_assinaturas">[];conciliacao:R<"emenda_conciliacoes_ne">|undefined;
 conciliacoes:R<"emenda_conciliacoes_ne">[];fechamentoNE:R<"emenda_f_ne_painel">|undefined;
 fechamentoMeses:R<"emenda_f_competencias_painel">[];programado:number;
};
export type ContextoCadeia={aloc:R<"emenda_ne_competencias_painel">[];sub:R<"emenda_subempenhos">[];docs:R<"emenda_subempenho_documentos_painel">[];ass:R<"emenda_subempenho_assinaturas">[];pol:R<"emenda_subempenho_matrizes">[]};
export type ContextoDetalhe={emenda:R<"emendas">;resumo:R<"emendas_resumo">;ajustes:R<"emenda_ajustes_valor">[]};
function objeto(v:unknown):Record<string,unknown>{if(!v||typeof v!=="object"||Array.isArray(v))throw Error("Contexto indisponível ou sem autorização.");return v as Record<string,unknown>;}
function arrays(v:Record<string,unknown>,keys:string[],limite=5000){for(const k of keys){if(!Array.isArray(v[k]))throw Error("Contrato de leitura incompleto: "+k);if((v[k] as unknown[]).length>limite)throw Error("Limite de leitura excedido: "+k+". Não serão apresentados dados parciais.");}}
export function lerContextoNe(v:unknown,emenda:string,lancamento:string):ContextoNe{
 const o=objeto(v);arrays(o,["meses","competencias","etapas","assinaturas","notas","pareceres","documentosFluxo","assinaturasFluxo","conciliacoes","fechamentoMeses"]);
 if(objeto(o.lan).id!==lancamento||objeto(o.lan).emenda_id!==emenda||objeto(o.emenda).id!==emenda||objeto(o.resumo).id!==emenda)throw Error("Contexto de NE divergente.");
 if(typeof o.programado!=="number"||!Number.isFinite(o.programado))throw Error("Programação indisponível.");
 if(o.fechamentoNE&&objeto(o.fechamentoNE).lancamento_id!==lancamento)throw Error("Resumo da NE divergente.");
 if(objeto(o.lan).status==="emitido"&&!o.fechamentoNE)throw Error("NE emitida sem projeção financeira.");
 if(Boolean(o.conciliacao)!==Boolean(o.fechamentoNE&&objeto(o.fechamentoNE).conciliada))throw Error("Conciliação vigente divergente.");
 return {...o,envio:o.envio??undefined,conciliacao:o.conciliacao??undefined,fechamentoNE:o.fechamentoNE??undefined} as unknown as ContextoNe;
}
export function lerContextoCadeia(v:unknown):ContextoCadeia{const o=objeto(v);arrays(o,["aloc","sub","docs","ass","pol"]);return o as unknown as ContextoCadeia;}
export function lerContextoDetalhe(v:unknown,id:string):ContextoDetalhe{const o=objeto(v);arrays(o,["ajustes"]);if(objeto(o.emenda).id!==id||objeto(o.resumo).id!==id)throw Error("Resumo cadastral indisponível.");return o as unknown as ContextoDetalhe;}
export type EventoN=R<"emenda_historico">;
export type CursorN={em:string;id:string}|null;
export const TAMANHO_HISTORICO=100;
export function paginaHistorico(rows:EventoN[]){
 if(rows.length>TAMANHO_HISTORICO+1)throw Error("Página de auditoria inválida.");
 const items=rows.slice(0,TAMANHO_HISTORICO),last=items[items.length-1];
 return {items,proximo:rows.length>TAMANHO_HISTORICO?{em:last.ocorrido_em,id:last.id}:null};
}
export async function exportarHistoricoCompleto(carregar:(cursor:CursorN)=>Promise<ReturnType<typeof paginaHistorico>>){
 const items:EventoN[]=[],seen=new Set<string>();let cursor:CursorN=null;
 for(let i=0;i<1000;i++){const p=await carregar(cursor);for(const e of p.items){if(seen.has(e.id))throw Error("Auditoria duplicada; exportação interrompida.");seen.add(e.id);items.push(e);}
 if(!p.proximo)return items;if(cursor?.em===p.proximo.em&&cursor?.id===p.proximo.id)throw Error("Cursor não avançou.");cursor=p.proximo;}
 throw Error("Histórico excede 100.000 eventos; solicite exportação dedicada. Nenhum CSV parcial foi emitido.");
}

export type ContextoExecucao={
 lancamentos:R<"emenda_lancamentos">[];meses:R<"emenda_lancamento_meses">[];competencias:R<"emenda_competencias">[];
 etapas:R<"emenda_etapas_documentais">[];assinaturas:R<"emenda_assinaturas_conferidas">[];solicitacoes:R<"emenda_solicitacoes">[];
 comprovantes:Pick<R<"emenda_comprovantes">,"id"|"lancamento_id">[];liberacoes:Pick<R<"emenda_liberacoes">,"id"|"lancamento_id">[];
 pagamentos:Pick<R<"emenda_blocos_pagamento">,"id"|"lancamento_id">[];encerramentos:Pick<R<"emenda_encerramentos_sem_execucao">,"id"|"lancamento_id"|"competencia_id">[];
 pareceres:R<"emenda_pareceres_financeiros">[];conciliacoes:Pick<R<"emenda_conciliacoes_ne">,"id"|"lancamento_id">[];
 anulacoes:Pick<R<"emenda_anulacoes">,"id"|"lancamento_id">[];fluxoDocumentos:Pick<R<"emenda_fluxo_documentos">,"id"|"lancamento_id"|"contexto">[];
 envios:Pick<R<"emenda_envios_sefaz">,"id"|"lancamento_id">[];consolidado:R<"emenda_f_emenda_painel">|undefined;nesFechamento:R<"emenda_f_ne_painel">[];
};
export function lerContextoExecucao(v:unknown):ContextoExecucao{const o=objeto(v);arrays(o,["lancamentos","meses","competencias","etapas","assinaturas","solicitacoes","comprovantes","liberacoes","pagamentos","encerramentos","pareceres","conciliacoes","anulacoes","fluxoDocumentos","envios","nesFechamento"]);return {...o,consolidado:o.consolidado??undefined} as unknown as ContextoExecucao;}
export type ContextoDashboard=FontesCentral&{resumos:ResumoGerencial[]};
export const COLECOES_DASHBOARD=["nes","subempenhos","pagamentos","parcelas","documentos","competencias","solicitacoes","lancamentos","etapas","pareceres","assinaturas","fluxos","assinaturasFluxo","matrizes","resumos"] as const;
export function lerContextoDashboard(v:unknown,ids:string[]):ContextoDashboard{
 const o=objeto(v);arrays(o,[...COLECOES_DASHBOARD],10000);
 const rs=o.resumos as ResumoGerencial[];
 if(rs.length!==ids.length||rs.some(r=>!r.id||!ids.includes(r.id))||new Set(rs.map(r=>r.id)).size!==ids.length||typeof o.institucionalAtiva!=="boolean")throw Error("Recorte financeiro incompleto ou divergente.");
 return o as unknown as ContextoDashboard;
}
export function unirContextosDashboard(lotes:ContextoDashboard[]):ContextoDashboard{
 const r=Object.fromEntries(COLECOES_DASHBOARD.map(k=>[k,lotes.flatMap(l=>l[k] as unknown[])]));
 if(lotes.some(l=>l.institucionalAtiva!==lotes[0].institucionalAtiva))throw Error("A política institucional mudou durante a consulta. Atualize.");
 return {...r,institucionalAtiva:lotes[0]?.institucionalAtiva??false} as unknown as ContextoDashboard;
}
