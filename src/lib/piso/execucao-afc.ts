import { travaExcepcionalPiso } from "./conferencia-federal";
import { requerAnulacaoPiso } from "./anulacao";
import type { CtxPiso } from "./regras";
export type CoberturaP4={decisao_id:string;autorizado:number;reservado:number|null;credito_documentado?:boolean;apurado:number;saldo_nao_coberto:number;municipal_vigente:boolean;etapa4_vigente:boolean;distribuicao:Record<string,{autorizado:number;devido:number;subempenhado:number;pago:number}>};
export type EventoPagamentoP4={id:string;competencia_id:string;obrigacao_id:string;subempenho_id:string;participante_id:string;decisao_id:string;valor:number;programacao_sei:string;programacao_link:string;programacao_data:string;programado_por:string;programado_em:string;comprovante_sei:string|null;comprovante_link:string|null;data_pagamento:string|null;pago_em:string|null;comunicacao_sei:string|null;comunicacao_link:string|null;comunicacao_data:string|null;comunicado_em:string|null};
export type EstadoExecucaoP4={integrada:boolean;vigente:boolean;cobertura:CoberturaP4|null;disponibilidade_vigente?:boolean;eventos?:EventoPagamentoP4[];baixas?:BaixaAfcP4[]};
export function coberturaAfcP4(ctx:Pick<CtxPiso,"comp"|"execucaoAfc"|"conciliacaoAfc">):CoberturaP4|null{
 if(!travaExcepcionalPiso(ctx.comp)||ctx.execucaoAfc?.integrada!==true||ctx.execucaoAfc.vigente!==true)return null;
 const c=ctx.execucaoAfc.cobertura;
 if(!c||ctx.execucaoAfc.disponibilidade_vigente!==true||ctx.comp.manifestacao_financeira_afc?.situacao!=="saldo_confirmado"||ctx.comp.manifestacao_financeira_afc?.id!==c.decisao_id)return null;
 return c;
}
export function execucaoAfcDisponivel(ctx:Pick<CtxPiso,"comp"|"execucaoAfc"|"conciliacaoAfc">,etapa:number){
 if(!travaExcepcionalPiso(ctx.comp))return true;
 const c=coberturaAfcP4(ctx);
 if(!c||c.municipal_vigente!==true)return false;
 if(etapa===4)return c.credito_documentado===true;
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
