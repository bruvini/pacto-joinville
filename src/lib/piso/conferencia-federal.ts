import { urlDouValida } from "./dou";
export const BLOQUEIO_FINANCEIRO_PISO = "Situação federal excepcional: confirme a disponibilidade informada pela área financeira na Etapa 2.";
export const camposFederais = ["valor_homologado","desconto_saldo","acerto_contas","valor_transferido"] as const;
export const camposPublicacao = ["portaria_gm_numero","portaria_gm_data_ato","portaria_gm_data_publicacao","portaria_gm_url_dou","portaria_gm_edicao","portaria_gm_secao","portaria_gm_pagina"] as const;
export function travaExcepcionalPiso(c: any): boolean { return c?.portaria_conferencia?.bloqueio_financeiro === true; }
export function pdfsPortariaPiso(arquivos: any[] = []) {
  return arquivos.filter(a => a.categoria === "portaria_gm" && a.id && /^[a-f0-9]{64}$/i.test(a.sha256 ?? ""))
    .sort((a,b) => String(b.enviado_em ?? "").localeCompare(String(a.enviado_em ?? "")) || String(b.id).localeCompare(String(a.id)));
}
export function conferenciaVigentePiso(c: any, arquivos: any[] = []): boolean {
  const v = c?.portaria_conferencia;
  const pdf = pdfsPortariaPiso(arquivos)[0];
  return c?.tipo_parcela !== "decimo_terceiro" && ["localizado","nao_relacionado"].includes(v?.situacao) && Boolean(v.conferido_por && v.conferido_em && pdf &&
    pdf.id === v.arquivo_id && pdf.sha256 === v.sha256 &&
    c.portaria_gm_numero?.trim() && c.portaria_gm_data_ato && c.portaria_gm_data_publicacao &&
    urlDouValida(c.portaria_gm_url_dou) &&
    camposPublicacao.every(k => (c[k] ?? null) === (v.publicacao?.[k] ?? null)) &&
    (v.situacao === "localizado" ? camposFederais.every(k => c[k] != null) : v.bloqueio_financeiro === true && camposFederais.every(k => c[k] == null)));
}
export function ausenciaConferidaPiso(c: any, arquivos: any[] = []): boolean {
  return c?.portaria_conferencia?.situacao === "nao_relacionado" && conferenciaVigentePiso(c,arquivos);
}
export type SituacaoDisponibilidadePiso="em_analise"|"sem_saldo"|"saldo_confirmado";
export function precisaDisponibilidadePiso(c:any):boolean{return c?.tipo_parcela!=="decimo_terceiro"&&(travaExcepcionalPiso(c)||((c?.etapas_concluidas?.["2"]!==true||c?.etapas_reconferir?.includes(2)===true)&&c?.valor_transferido!=null&&c?.valor_apurado_investsus!=null&&Number(c.valor_transferido)<Number(c.valor_apurado_investsus)));}
export function situacaoDisponibilidadePiso(c:any,vigente?:boolean):SituacaoDisponibilidadePiso|null{const m=c?.manifestacao_financeira_afc;return vigente===true&&m?.modo==="acompanhamento_documental"&&["em_analise","sem_saldo","saldo_confirmado"].includes(m.situacao)?m.situacao:null;}
export const rotuloDisponibilidadePiso=(s:SituacaoDisponibilidadePiso|null)=>s==="saldo_confirmado"?"Saldo suficiente confirmado":s==="sem_saldo"?"Saldo indisponível ou insuficiente":s==="em_analise"?"Aguardando informação da área financeira":"Não conferido";

export function rotuloMotivoReconferenciaPiso(m:string):string{return ({publicacao_pendente:"Publicação federal pendente de conferência.",publicacao_alterada:"Publicação federal alterada após o registro.",apuracao_alterada:"Apuração ou evidência InvestSUS alterada após o registro.",distribuicao_alterada:"Distribuição por instituição alterada após o registro.",disponibilidade_nao_registrada:"Disponibilidade ainda não registrada no fluxo documental."} as Record<string,string>)[m]??"Evidência requer reconferência."}
