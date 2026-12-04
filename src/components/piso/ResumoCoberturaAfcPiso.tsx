import {brl} from "@/lib/format";
import {coberturaAfcP4,execucaoAfcDisponivel} from "@/lib/piso/execucao-afc";
import {travaExcepcionalPiso,situacaoDisponibilidadePiso,rotuloDisponibilidadePiso} from "@/lib/piso/conferencia-federal";
import type {CtxPiso} from "@/lib/piso/regras";
export function AvisoEmpenhoRegularPiso(){return <div className="rounded-md border border-primary/20 bg-primary/5 p-3 text-xs text-muted-foreground">A etapa de empenho está disponível desde a abertura da competência, independentemente da preparação e conciliação. Você pode antecipar a Solicitação de NE; confira o valor devido assim que a auditoria e a Portaria Federal forem concluídas. Quando for necessária complementação, trate a solicitação de empenho junto à área financeira, registrando a fonte, dotação e documentos de cada instituição.</div>}
export function ResumoCoberturaAfcPiso({ctx}:{ctx:CtxPiso}){
 if(!travaExcepcionalPiso(ctx.comp))return null;
 const c=coberturaAfcP4(ctx), s=situacaoDisponibilidadePiso(ctx.comp,ctx.execucaoAfc?.disponibilidade_vigente);
 return <div className="space-y-2 rounded-lg border p-3 text-sm">
 <h4 className="font-semibold">Disponibilidade financeira — informação da Etapa 2</h4>
 <p><b>{rotuloDisponibilidadePiso(s)}</b> · Apurado: {ctx.comp.valor_apurado_investsus==null?"A conferir":brl(ctx.comp.valor_apurado_investsus)}</p>
 {ctx.comp.manifestacao_financeira_afc?.referencia&&<p className="text-xs">Referência informada: {ctx.comp.manifestacao_financeira_afc.referencia}</p>}
 {(ctx.comp.portaria_conferencia?.situacao==="nao_relacionado"||ctx.comp.valor_transferido===0)&&<p className="text-xs">Sem novo repasse individualizado previsto nesta publicação. Não registre crédito bancário fictício.</p>}
 <p className="text-xs text-muted-foreground">{execucaoAfcDisponivel(ctx,5)?"Disponibilidade informada como suficiente. A execução segue os documentos administrativos habituais.":"Atos financeiros dependem de disponibilidade confirmada e das etapas documentais anteriores."} O PACTO não administra saldo bancário nem autoriza pagamento.</p>
 {c&&ctx.parts.filter(p=>!p.sem_elegiveis).map(p=>{const d=c.distribuicao[p.id];return <p className="text-xs" key={p.id}>{p.prestadores?.nome_instituicao??"Instituição"} · devido {d?brl(d.devido):"A confirmar"} · subempenhado {d?brl(d.subempenhado):"—"} · pago {d?brl(d.pago):"—"}</p>;})}
 </div>;
}
