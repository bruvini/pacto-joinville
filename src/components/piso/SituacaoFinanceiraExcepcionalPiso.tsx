import { ConciliacaoReservaPiso } from "./ConciliacaoReservaPiso";
import { ResumoCoberturaAfcPiso } from "./ResumoCoberturaAfcPiso";
import { AutorizacaoSaldoAfcPiso } from "./AutorizacaoSaldoAfcPiso";
import { CadastroContaAfcPiso } from "./CadastroContaAfcPiso";
import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";
import { useAuth } from "@/hooks/useAuth";
import { Button } from "@/components/ui/button";
import { brl } from "@/lib/format";
import { toast } from "sonner";
import type { CtxPiso } from "@/lib/piso/regras";
const rotulos:Record<string,string>={em_analise:"Em análise",sem_saldo:"Sem saldo disponível — informado pela ACO",saldo_em_avaliacao:"Saldo anterior em avaliação"};
export function SituacaoFinanceiraExcepcionalPiso({ctx,canEdit,onChange}:{ctx:CtxPiso;canEdit:boolean;onChange:()=>void}) {
 const c=ctx.comp, atual=c.manifestacao_financeira_afc;
 const {roles}=useAuth();
 const pode=canEdit && roles.includes("aco") && c.status!=="encerrada";
 const contas=useQuery({queryKey:["piso_contas_afc"],queryFn:async()=>{const {data,error}=await supabase.from("piso_afc_contas_fms").select("*").order("identificacao");if(error)throw error;return data??[];}});
 const [situacao,setSituacao]=useState("em_analise"),[conta,setConta]=useState(""),[valor,setValor]=useState(""),[sei,setSei]=useState(""),[link,setLink]=useState(""),[just,setJust]=useState(""),[norma,setNorma]=useState(""),[orc,setOrc]=useState(""),[busy,setBusy]=useState(false);
 const saldo=situacao==="saldo_em_avaliacao";
 const enviar=async()=>{setBusy(true);try{const pedido={situacao,conta_id:saldo?conta:null,valor_proposto:saldo?Number(valor):null,numero_sei:sei,link_sei:link,justificativa:just,fundamentacao:norma,referencia_orcamentaria:orc};const {data,error}=await supabase.from("piso_competencias").update({manifestacao_financeira_afc:pedido}).eq("id",c.id).select("id").single();if(error||!data)throw error??new Error("Registro não confirmado.");toast.success("Manifestação registrada; execução permanece bloqueada.");onChange();}catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 return <section className="space-y-4 rounded-lg border p-4">
 <h3 className="font-semibold">Disponibilidade financeira — situação excepcional</h3>
 <p className="text-sm text-muted-foreground">A ausência no anexo não comprova saldo nem crédito. A ACO registra a manifestação documental. A autorização de cobertura e a reserva são registradas pela ACO abaixo. A execução depende de cobertura vigente e dos atos municipais e financeiros concluídos.</p>
 <div className="grid gap-2 sm:grid-cols-3">{[["Apurado InvestSUS",c.valor_apurado_investsus],["Crédito efetivo registrado",c.credito_fms_valor],["Valor em avaliação",atual?.valor_proposto]].map(([l,v])=><div key={String(l)} className="rounded border p-3"><p className="text-xs">{l}</p><b>{v==null?"Não informado":brl(Number(v))}</b></div>)}</div>
 <p className="rounded bg-muted p-3 text-sm">Manifestação atual: <b>{rotulos[atual?.situacao]??"Em análise"}</b>. A manifestação isolada não autoriza execução.{atual?.registrado_em&&<> Registro: {new Date(atual.registrado_em).toLocaleString("pt-BR")}. SEI: {atual.numero_sei}.</>}</p>
 {atual && <div className="rounded border p-3 text-xs space-y-1"><p>Justificativa: {atual.justificativa}</p><p>Fundamentação: {atual.fundamentacao || "Não informada"}</p><p>Referência orçamentária: {atual.referencia_orcamentaria || "Não informada"}</p><p>Documento SEI: {atual.numero_sei}</p></div>}
 {atual?.extrato && <p className="text-xs">Fotografia registrada: {atual.extrato.identificacao} · {atual.extrato.data_saldo} · saldo {brl(atual.extrato.saldo_bancario)} · compromissos {brl(atual.extrato.compromissos_preexistentes)} · outras reservas {brl(atual.extrato.outras_reservas)} · disponibilidade aritmética {brl(atual.extrato.disponibilidade)}. A manifestação isolada não constitui reserva.</p>}
 {!pode ? <p className="text-xs text-muted-foreground">Registro da manifestação reservado à ACO. A ACP pode acompanhar a decisão.</p> : <div className="space-y-2">
 <label className="block text-xs">Situação<select className="block w-full rounded border bg-background p-2" value={situacao} onChange={e=>setSituacao(e.target.value)}>{Object.entries(rotulos).map(([v,l])=><option key={v} value={v}>{l}</option>)}</select></label>
 {saldo&&<><label className="block text-xs">Conta AFC existente<select className="block w-full rounded border bg-background p-2" value={conta} onChange={e=>setConta(e.target.value)}><option value="">Selecione</option>{(contas.data??[]).map(a=><option key={a.id} value={a.id}>{a.identificacao}</option>)}</select></label><label className="block text-xs">Valor proposto (R$), não autorizado<input className="block w-full rounded border bg-background p-2" type="number" min="0.01" step="0.01" value={valor} onChange={e=>setValor(e.target.value)}/></label></>}
 {[[ "Número SEI",sei,setSei],["Link SEI",link,setLink],["Justificativa",just,setJust],["Fundamentação normativa",norma,setNorma],["Referência orçamentária",orc,setOrc]].map(([l,v,f])=><label key={String(l)} className="block text-xs">{String(l)}<input className="block w-full rounded border bg-background p-2" value={String(v)} onChange={e=>(f as (s:string)=>void)(e.target.value)}/></label>)}
 <Button type="button" disabled={busy||!sei.trim()||!link.trim()||just.trim().length<20||(saldo&&(!conta||!(Number(valor)>0)||!norma.trim()||!orc.trim()))} onClick={()=>void enviar()}>Registrar manifestação financeira</Button>
 </div>}
 <CadastroContaAfcPiso contas={contas.data??[]} pode={canEdit && roles.includes("admin")} onChange={()=>void contas.refetch()} />
 <AutorizacaoSaldoAfcPiso ctx={ctx} pode={pode} onChange={onChange}/>
 <ResumoCoberturaAfcPiso ctx={ctx}/>
 <ConciliacaoReservaPiso ctx={ctx} onChange={()=>{void contas.refetch();onChange();}}/>
 </section>;
}
