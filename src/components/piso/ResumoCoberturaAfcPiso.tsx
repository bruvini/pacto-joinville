import {brl} from "@/lib/format";
import {coberturaAfcP4,execucaoAfcDisponivel} from "@/lib/piso/execucao-afc";
import {travaExcepcionalPiso} from "@/lib/piso/conferencia-federal";
import type {CtxPiso} from "@/lib/piso/regras";
export function AvisoEmpenhoRegularPiso(){return <div className="rounded-md border border-primary/20 bg-primary/5 p-3 text-xs text-muted-foreground">A etapa de empenho está disponível desde a abertura da competência, independentemente da preparação e conciliação. Você pode antecipar a Solicitação de NE; confira o valor devido assim que a auditoria e a Portaria Federal forem concluídas. Quando for necessária complementação, trate a solicitação de empenho junto à área financeira, registrando a fonte, dotação e documentos de cada instituição.</div>}
export function ResumoCoberturaAfcPiso({ctx}:{ctx:CtxPiso}){
 if(!travaExcepcionalPiso(ctx.comp))return null;
 const c=coberturaAfcP4(ctx);
 const reserva=ctx.execucaoAfc?.reserva;
 return <div className="space-y-2 rounded-lg border p-3 text-sm">
 <h4 className="font-semibold">Execução da cobertura por saldo anterior</h4>
 <p className="text-xs text-muted-foreground">{execucaoAfcDisponivel(ctx,5)?"Limites autorizados pela ACO. O saldo reservado não é novo repasse federal.":"Atos financeiros bloqueados até cobertura vigente e atos municipais/disponibilidade concluídos. É possível preparar solicitações de NE em rascunho."}</p>
 <div className="grid gap-2 sm:grid-cols-3">{[["Apurado",ctx.comp.valor_apurado_investsus],["Cobertura autorizada",c?.autorizado],["Sem cobertura",c?.saldo_nao_coberto]].map(([l,v])=><div key={String(l)} className="rounded bg-muted p-2"><p className="text-xs">{l}</p><b>{v==null?"A confirmar":brl(Number(v))}</b></div>)}</div>
 {reserva&&<div className="space-y-1 rounded border p-2 text-xs">
 <p className="font-medium">Conciliação da reserva após execução</p>
 <p>Pago registrado: {brl(reserva.pago)} · Baixado no extrato: {reserva.valor_baixado==null?"A conferir":brl(reserva.valor_baixado)} · Autorizado a pagar: {brl(reserva.autorizado_a_pagar)}</p>
 <p>Reserva mantida: {brl(reserva.reservado)} · Excedente da reserva sobre autorização: {brl(reserva.reserva_acima_da_autorizacao)}</p>
 <p>Disponibilidade contábil no extrato de referência ({reserva.data_extrato??"sem data"}): {reserva.disponibilidade_no_extrato_registrado==null?"A conferir":brl(reserva.disponibilidade_no_extrato_registrado)}</p>
 {reserva.baixa_pendente&&<p className="text-amber-700">Baixa financeira pendente de conciliação formal. Nenhuma reserva é liberada automaticamente.</p>}
 </div>}
 {c&&<><p className="text-xs">Reserva protegida: {brl(c.reservado)}. Pagamentos não liberam automaticamente o saldo bancário.</p>
 {ctx.parts.filter(p=>!p.sem_elegiveis).map(p=>{const d=c.distribuicao[p.id];return <p className="text-xs" key={p.id}>{p.prestadores?.nome_instituicao??"Instituição"} · autorizado {d?brl(d.autorizado):"A confirmar"} · subempenhado {d?brl(d.subempenhado):"—"} · pago {d?brl(d.pago):"—"}</p>;})}
 {c.saldo_nao_coberto>0&&<p className="text-xs text-amber-700">Cobertura parcial: não permite encerramento ou anulação definitiva.</p>}</>}
 </div>;
}
