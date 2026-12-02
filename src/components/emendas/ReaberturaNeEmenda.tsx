import {useState} from "react";
import {useQuery,useMutation,useQueryClient} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import type {Tables} from "@/integrations/supabase/types";
import {Button} from "@/components/ui/button";
import {Input} from "@/components/ui/input";
import {Textarea} from "@/components/ui/textarea";
import {Label} from "@/components/ui/label";
import {SeiLink} from "@/components/inputs/SeiLink";
import {brl} from "@/lib/format";
import {toast} from "sonner";
type Conc=Tables<"emenda_conciliacoes_ne">;
export function ReaberturaNeEmenda({lancamentoId,conciliacoes,vigente,podeAdministrar,onAtualizar}:{lancamentoId:string;conciliacoes:Conc[];vigente?:Conc;podeAdministrar:boolean;onAtualizar:()=>Promise<void>}){
 const [aberto,setAberto]=useState(false),[form,setForm]=useState(false),[motivo,setMotivo]=useState(""),[numero,setNumero]=useState(""),[link,setLink]=useState(""),[data,setData]=useState(""),[confirmado,setConfirmado]=useState(false),[chave,setChave]=useState(()=>crypto.randomUUID());
 const qc=useQueryClient(),key=["emendas","reaberturas-ne",lancamentoId];
 const q=useQuery({queryKey:key,enabled:aberto&&conciliacoes.length>0,retry:false,queryFn:async()=>{
  const r=await supabase.from("emenda_l4_reaberturas").select("*").eq("lancamento_id",lancamentoId).order("registrado_em",{ascending:false});
  if(r.error){if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,rows:[]};throw r.error;}
  return {disponivel:true,rows:r.data??[]};
 }});
 const m=useMutation({mutationFn:async()=>{
  if(!vigente||!confirmado)throw Error("Confirme a autorização de reabertura.");
  const r=await supabase.rpc("emenda_l4_reabrir_ne",{p_conciliacao:vigente.id,p_motivo:motivo.trim(),p_numero:numero.trim(),p_link:link.trim(),p_data:data,p_confirmado:confirmado,p_chave:chave});
  if(r.error)throw r.error;
 },onSuccess:async()=>{setForm(false);setConfirmado(false);await qc.invalidateQueries({queryKey:key});await onAtualizar();toast.success("NE reaberta. Conciliação anterior preservada.");},onError:(e:Error)=>toast.error(e.message)});
 if(!conciliacoes.length)return null;
 const elegivel=vigente&&["novo_subempenho","sem_movimentacao"].includes(vigente.modelo_financeiro??"")&&vigente.total_liberado===0;
 return <details className="rounded-lg border p-3" open={aberto} onToggle={e=>setAberto(e.currentTarget.open)}>
  <summary className="cursor-pointer text-sm font-medium">Conciliações e reabertura da NE · {conciliacoes.length} registro(s)</summary>
  {aberto&&<div className="space-y-3 pt-3">
   {q.isPending?<p className="text-xs">Consultando histórico…</p>:q.error?<p role="alert" className="text-xs text-destructive">{q.error.message}</p>:!q.data?.disponivel?<p className="text-xs text-muted-foreground">Aguardando implantação SQL da Fase L4.</p>:<>
    {conciliacoes.map(c=>{const r=q.data.rows.find(x=>x.conciliacao_id===c.id);return <div key={c.id} className="space-y-1 rounded border p-2 text-xs">
     <p className="font-medium">{c.id===vigente?.id?"Conciliação vigente":"Conciliação histórica"} · {new Date(c.conferido_em).toLocaleString("pt-BR")}</p>
     <p><a href={c.link_sei} target="_blank" rel="noopener noreferrer" className="underline">SEI {c.numero_sei}</a> · NE {brl(c.valor_ne)} · anulado {brl(c.total_anulado)} · pago {brl(c.total_pago_liquido??c.total_pago)}</p>
     {r&&<p>Reaberta em {new Date(r.registrado_em).toLocaleString("pt-BR")} · <a className="underline" href={r.link_sei} target="_blank" rel="noopener noreferrer">SEI {r.numero_sei}</a> · {r.motivo}</p>}
    </div>})}
    {!vigente&&<p className="text-xs">NE aberta para regularização. Nova conciliação exigirá novamente todas as verificações financeiras e documentais.</p>}
    {vigente&&!elegivel&&<p className="text-xs text-muted-foreground">Reabertura de fechamento legado ou sem fotografia financeira estruturada não é elegível.</p>}
    {podeAdministrar&&elegivel&&!form&&<Button variant="outline" size="sm" onClick={()=>{setForm(true);setChave(crypto.randomUUID());setConfirmado(false);}}>Registrar reabertura formal</Button>}
    {podeAdministrar&&elegivel&&form&&<div className="space-y-2 rounded border p-3">
     <p className="text-xs">A reabertura não restaura valores anulados, não desfaz pagamentos, não reabre automaticamente conciliações de subempenhos e não cancela competências sem execução. A nova conciliação terá outra fotografia.</p>
     <div><Label>Justificativa</Label><Textarea value={motivo} onChange={e=>setMotivo(e.target.value)} maxLength={2000}/></div>
     <div><Label>Número SEI da autorização</Label><Input value={numero} onChange={e=>setNumero(e.target.value)} maxLength={100}/></div>
     <div><Label>Link da autorização</Label><SeiLink value={link} onChange={setLink}/></div>
     <div><Label>Data da autorização</Label><Input type="date" value={data} onChange={e=>setData(e.target.value)}/></div>
     <label className="flex gap-2 text-xs"><input type="checkbox" checked={confirmado} onChange={e=>setConfirmado(e.target.checked)}/>Confirmo que existe autorização formal para reabrir esta conciliação, sem modificar atos externos automaticamente.</label>
     <div className="flex gap-2"><Button size="sm" disabled={m.isPending||!confirmado||motivo.trim().length<10||!numero.trim()||!/^https:\/\/\S+$/i.test(link.trim())||!data} onClick={()=>m.mutate()}>Confirmar reabertura</Button><Button variant="ghost" size="sm" disabled={m.isPending} onClick={()=>setForm(false)}>Voltar</Button></div>
    </div>}
   </>}
  </div>}
 </details>;
}
