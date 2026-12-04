import { travaExcepcionalPiso } from "./conferencia-federal";
import { requerAnulacaoPiso } from "./anulacao";
import type { CtxPiso } from "./regras";
export type CoberturaP4={decisao_id:string;autorizado:number;reservado:number;apurado:number;saldo_nao_coberto:number;municipal_vigente:boolean;etapa4_vigente:boolean;distribuicao:Record<string,{autorizado:number;devido:number;subempenhado:number;pago:number}>};
export type DiagnosticoReservaP4={decisao_id:string;situacao:string;data_extrato:string|null;saldo_extrato:number|null;compromissos_preexistentes:number|null;outras_reservas:number;autorizado:number;reservado:number;subempenhado:number;pago:number;autorizado_a_pagar:number;reserva_acima_da_autorizacao:number;valor_baixado?:number;disponibilidade_no_extrato_registrado:number|null;baixa_pendente:boolean;liberacao_automatica:false};
export type EventoPagamentoP4={id:string;competencia_id:string;obrigacao_id:string;subempenho_id:string;participante_id:string;decisao_id:string;valor:number;programacao_sei:string;programacao_link:string;programacao_data:string;programado_por:string;programado_em:string;comprovante_sei:string|null;comprovante_link:string|null;data_pagamento:string|null;pago_em:string|null;baixa_id?:string|null;comunicacao_sei:string|null;comunicacao_link:string|null;comunicacao_data:string|null;comunicado_em:string|null};
export type BaixaAfcP4={id:string;competencia_id:string;conta_id:string;debito:number;residual:number;reserva_anterior:number;reserva_posterior:number;anterior:{saldo_bancario:number;data_saldo:string;documento_sei:string};posterior:{saldo_bancario:number;data_saldo:string;documento_sei:string;documento_link:string};justificativa:string;evento_ids:string[];proposto_por:string;proposto_em:string;aprovado_em:string|null;cancelado_em:string|null};
export type EstadoExecucaoP4={integrada:boolean;vigente:boolean;cobertura:CoberturaP4|null;reserva?:DiagnosticoReservaP4|null;eventos?:EventoPagamentoP4[];baixas?:BaixaAfcP4[]};
export function coberturaAfcP4(ctx:Pick<CtxPiso,"comp"|"execucaoAfc"|"conciliacaoAfc">):CoberturaP4|null{
 if(!travaExcepcionalPiso(ctx.comp)||ctx.execucaoAfc?.integrada!==true||ctx.execucaoAfc.vigente!==true)return null;
 const c=ctx.execucaoAfc.cobertura;
 const livro=ctx.conciliacaoAfc as any;
 if(!c||livro?.situacao!=="confirmada"||livro.autorizacao_saldo_anterior?.id!==c.decisao_id)return null;
 return c;
}
export function execucaoAfcDisponivel(ctx:Pick<CtxPiso,"comp"|"execucaoAfc"|"conciliacaoAfc">,etapa:number){
 if(!travaExcepcionalPiso(ctx.comp))return true;
 const c=coberturaAfcP4(ctx);
 if(!c||c.municipal_vigente!==true)return false;
 if(etapa===4)return true;
 if(c.etapa4_vigente!==true)return false;
 if(etapa===9||etapa===10){if(c.saldo_nao_coberto!==0)return false;}
 const requer=etapa>=7?[5,6]:etapa===6?[5]:[];
 return requer.every(n=>ctx.comp.etapas_concluidas?.[String(n)]===true&&!ctx.comp.etapas_reconferir?.includes(n));
}
export function valorAlvoP4(ctx:CtxPiso,pid:string):number|null {
 if(!travaExcepcionalPiso(ctx.comp))return ctx.parts.find(p=>p.id===pid)?.valor_devido??null;
 return coberturaAfcP4(ctx)?.distribuicao[pid]?.autorizado??null;
}
export function requerAnulacaoContextoPiso(ctx:CtxPiso):boolean{
 return (!travaExcepcionalPiso(ctx.comp)||execucaoAfcDisponivel(ctx,10))&&requerAnulacaoPiso(ctx.obrigs);
}

export function programacaoContextoPiso(ctx:CtxPiso){return travaExcepcionalPiso(ctx.comp)?Boolean(ctx.execucaoAfc?.eventos?.length):ctx.docs.some(d=>d.tipo==="programacao_pagamento"&&!!d.numero_sei&&!!d.link_sei&&!!d.data_documento);}
