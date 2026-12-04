import {useState} from "react";
import {useAuth} from "@/hooks/useAuth";
import {supabase} from "@/integrations/supabase/client";
import {Button} from "@/components/ui/button";
import {brl} from "@/lib/format";
import {hrefSei,linkValido} from "@/lib/sei";
import {toast} from "sonner";
import type {CtxPiso} from "@/lib/piso/regras";
export function ConciliacaoReservaPiso({ctx,onChange}:{ctx:CtxPiso;onChange:()=>void}){
 const {roles}=useAuth();
 const r=ctx.execucaoAfc?.reserva, baixas=ctx.execucaoAfc?.baixas;
 const pendentes=(ctx.execucaoAfc?.eventos??[]).filter(e=>e.pago_em&&!e.baixa_id);
 const [ids,setIds]=useState<string[]>([]),[residual,setResidual]=useState(false),[saldo,setSaldo]=useState(""),[sei,setSei]=useState(""),[link,setLink]=useState(""),[data,setData]=useState(""),[just,setJust]=useState(""),[confirmados,setConfirmados]=useState<string[]>([]),[busy,setBusy]=useState(false);
 if(!r||!baixas)return null;
 const ativos=ids.filter(id=>pendentes.some(e=>e.id===id));
 const deb=pendentes.filter(e=>ativos.includes(e.id)).reduce((a,e)=>a+Math.round(Number(e.valor)*100),0)/100;
 const esperado=r.saldo_extrato==null?null:(Math.round(r.saldo_extrato*100)-Math.round(deb*100))/100;
 const podeResidual=ctx.comp.status==="encerrada"&&r.reserva_acima_da_autorizacao>0&&pendentes.every(e=>ativos.includes(e.id));
 const podePropor=roles.includes("admin")&&(pendentes.length>0||podeResidual);
 const podeConfirmar=roles.includes("aco");
 const operar=async(tipo:"propor"|"confirmar"|"cancelar",id?:string)=>{setBusy(true);try{
 const result=tipo==="propor"?await supabase.rpc("piso_p4_propor_baixa",{p_comp:ctx.comp.id,p_eventos:ativos,p_residual:residual&&podeResidual,p_saldo:Number(saldo),p_sei:sei.trim(),p_link:hrefSei(link),p_data:data,p_justificativa:just}):tipo==="confirmar"?await supabase.rpc("piso_p4_confirmar_baixa",{p_baixa:id!,p_confirmo:confirmados.includes(id!)}):await supabase.rpc("piso_p4_cancelar_baixa",{p_baixa:id!});
 if(result.error)throw result.error;
 setIds([]);setResidual(false);setSaldo("");setSei("");setLink("");setData("");setJust("");setConfirmados([]);onChange();
 toast.success(tipo==="propor"?"Proposta registrada, sem movimentação de saldo.":tipo==="confirmar"?"Extrato e reserva conciliados.":"Proposta cancelada.");
 }catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 const field=(l:string,v:string,f:(v:string)=>void,t="text")=><label className="block text-xs">{l}<input className="block w-full rounded border bg-background p-2" type={t} step={t==="number"?"0.01":undefined} value={v} onChange={e=>f(e.target.value)}/></label>;
 return <div className="rounded-lg border p-3 space-y-3 text-sm">
 <h4 className="font-semibold">Conciliação bancária dos pagamentos</h4>
 <p className="text-xs text-muted-foreground">O Admin registra o extrato posterior e a ACO confirma a baixa. O débito comprovado reduz simultaneamente saldo bancário e reserva, sem criar nova disponibilidade. Esta versão exige extrato sem outros movimentos no intervalo selecionado.</p>
 {baixas.map(b=><div className="rounded border p-2 space-y-1 text-xs" key={b.id}><p><b>{b.aprovado_em?"Conciliada":b.cancelado_em?"Cancelada":"Aguardando ACO"}</b> · SEI {b.posterior.documento_sei} · {b.posterior.data_saldo}</p>
 <p>Débito {brl(b.debito)} · residual {brl(b.residual)} · reserva {brl(b.reserva_anterior)} → {brl(b.reserva_posterior)}</p><p>Saldo do extrato: {brl(b.anterior.saldo_bancario)} → {brl(b.posterior.saldo_bancario)}</p><p>{b.justificativa}</p>
 {!b.aprovado_em&&!b.cancelado_em&&<><a href={b.posterior.documento_link} target="_blank" rel="noreferrer" className="underline">Consultar evidência</a>{podeConfirmar&&<><label className="flex gap-2"><input type="checkbox" checked={confirmados.includes(b.id)} onChange={e=>setConfirmados(old=>e.target.checked?[...old,b.id]:old.filter(x=>x!==b.id))}/>Conferi os débitos, o extrato e os compromissos; confirmo a conciliação formal.</label><Button size="sm" disabled={busy||!confirmados.includes(b.id)} onClick={()=>void operar("confirmar",b.id)}>Confirmar baixa</Button></>}{(podeConfirmar||roles.includes("admin"))&&<Button variant="ghost" size="sm" disabled={busy} onClick={()=>void operar("cancelar",b.id)}>Cancelar proposta</Button>}</>}
 </div>)}
 {podePropor&&<div className="space-y-2 rounded border p-3">
 <p className="font-medium">Novo extrato de conciliação</p>
 {pendentes.map(e=><label className="flex gap-2 text-xs" key={e.id}><input type="checkbox" checked={ativos.includes(e.id)} onChange={x=>setIds(old=>x.target.checked?[...old,e.id]:old.filter(id=>id!==e.id))}/>Comprovante {e.comprovante_sei} · {e.data_pagamento} · {brl(e.valor)}</label>)}
 {podeResidual&&<label className="flex gap-2 text-xs"><input type="checkbox" checked={residual} onChange={e=>setResidual(e.target.checked)}/>Propor liberação formal do saldo residual da competência encerrada.</label>}
 <p className="text-xs">Débitos selecionados: {brl(deb)} · saldo esperado no novo extrato: {esperado==null?"A conferir":brl(esperado)}.</p>
 {field("Saldo efetivo do novo extrato (R$)",saldo,setSaldo,"number")}{field("Número SEI",sei,setSei)}{field("Link SEI",link,setLink)}{field("Data do extrato",data,setData,"date")}
 <label className="block text-xs">Justificativa<textarea className="block w-full rounded border bg-background p-2" value={just} onChange={e=>setJust(e.target.value)}/></label>
 <Button disabled={busy||(!ativos.length&&!(residual&&podeResidual))||!saldo.trim()||esperado==null||Math.round(Number(saldo)*100)!==Math.round(esperado*100)||!/^\d{1,20}$/.test(sei.trim())||!linkValido(link)||!data||just.trim().length<20} onClick={()=>void operar("propor")}>Registrar proposta de conciliação</Button>
 </div>}
 </div>;
}
