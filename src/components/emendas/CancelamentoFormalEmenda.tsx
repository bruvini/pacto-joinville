import {useState} from "react";
import {useMutation,useQuery,useQueryClient} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import type {Tables} from "@/integrations/supabase/types";
import {Button} from "@/components/ui/button";
import {Input} from "@/components/ui/input";
import {Label} from "@/components/ui/label";
import {SeiLink} from "@/components/inputs/SeiLink";
import {valorMoedaDistribuicao} from "@/lib/emendas/distribuicao-ne";
import {brl} from "@/lib/format";
import {toast} from "sonner";
type Sub=Tables<"emenda_subempenhos">;
export function CancelamentoFormalEmenda({sub,podeAdministrar,onAtualizar}:{sub:Sub;podeAdministrar:boolean;onAtualizar:()=>Promise<void>}){
 const qc=useQueryClient(),key=["emendas","cancelamento-formal",sub.id];
 const [aberto,setAberto]=useState(false),[form,setForm]=useState(false),[modo,setModo]=useState<"cancelar"|"substituir">("cancelar");
 const [motivo,setMotivo]=useState(""),[numero,setNumero]=useState(""),[link,setLink]=useState(""),[data,setData]=useState(""),[valor,setValor]=useState(""),[confirmado,setConfirmado]=useState(false),[chave,setChave]=useState(()=>crypto.randomUUID());
 const q=useQuery({queryKey:key,enabled:aberto,retry:false,queryFn:async()=>{
  const r=await supabase.from("emenda_l3_cancelamentos_painel").select("*").eq("subempenho_id",sub.id).maybeSingle();
  if(r.error){if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,event:null,diagnostico:null};throw r.error;}
  const d=await supabase.from("emenda_l3b_recuperacao_painel").select("*").eq("subempenho_id",sub.id).maybeSingle();
  if(d.error&&!["42P01","PGRST205"].includes(d.error.code))throw d.error;
  return {disponivel:true,event:r.data,diagnostico:d.data??null};
 }});
 const diag=q.data?.diagnostico;
 const recuperacao=diag?.historico===true;
 const elegivel=(!recuperacao||diag?.apto===true)&&!q.isFetching;
 const quantia=modo==="substituir"?valorMoedaDistribuicao(valor):null;
 const valido=elegivel&&motivo.trim().length>=10&&numero.trim().length>0&&/^https:\/\/\S+$/i.test(link.trim())&&!!data&&confirmado&&(modo==="cancelar"||quantia!==null&&quantia>0);
 const m=useMutation({mutationFn:async()=>{
  if(!valido)throw Error("Preencha e confirme a evidência do ato.");
  const r=await supabase.rpc(recuperacao?"emenda_l3b_cancelar_formal":"emenda_l3_cancelar_formal",{p_subempenho:sub.id,p_motivo:motivo.trim(),p_numero:numero.trim(),p_link:link.trim(),p_data:data,p_valor_substituto:quantia as number,p_confirmado:confirmado,p_chave:chave});
  if(r.error)throw r.error;
 },onSuccess:async()=>{setForm(false);await qc.invalidateQueries({queryKey:key});await onAtualizar();toast.success(modo==="substituir"?"Ato cancelado e nova solicitação criada em rascunho.":"Cancelamento formal registrado.");},onError:(e:Error)=>toast.error(e.message)});
 return <details className="rounded border p-2" open={aberto} onToggle={e=>setAberto(e.currentTarget.open)}>
  <summary className="cursor-pointer text-xs font-medium">Cancelamento formal / correção de valor</summary>
  {aberto&&<div className="space-y-2 pt-2">
   {q.isPending?<p className="text-xs">Consultando histórico…</p>:q.error?<p role="alert" className="text-xs text-destructive">{q.error.message}</p>:!q.data?.disponivel?<p className="text-xs text-muted-foreground">Aguardando implantação SQL da L3a.</p>:q.data.event?<div className="space-y-1 text-xs">
    <p className="font-medium">Ato cancelado · {q.data.event.tipo==="substituicao_financeira"?"Substituição financeira":"Cancelamento formal"}</p>
    <p>Compromisso anterior: {brl(q.data.event.valor_anterior)} · <a href={q.data.event.link_sei ?? undefined} target="_blank" rel="noopener noreferrer" className="underline">SEI {q.data.event.numero_sei}</a> · {q.data.event.data_documento}</p>
    <p>{q.data.event.motivo}</p>
    {q.data.event.substituto_id&&<p>Substituição: <a href={"#subempenho-"+q.data.event.substituto_id} className="underline">Solicitação #{q.data.event.substituto_sequencia}</a> · {brl(q.data.event.valor_substituto??0)}</p>}
   </div>:sub.status==="cancelado"?<p className="text-xs">Cancelamento simples, sem evento formal L3a.</p>:<>
    <p className="text-xs text-muted-foreground">Somente para atos já cancelados externamente. A reserva facultativa não é alterada; o cancelamento não anula a NE.</p>
    {recuperacao&&<div role="status" className="space-y-1 rounded border p-2 text-xs">
     <p className="font-medium">{diag?.apto?"Histórico financeiro regularizado":"Regularização financeira necessária"}</p>
     <p>Pago bruto: {brl(diag?.valor_pago_bruto??0)} · Pago líquido: {brl(diag?.valor_pago_liquido??0)} · Programado vigente: {brl(diag?.valor_programado??0)}</p>
     {diag?.legado?<p>Execução legada: não elegível para este procedimento.</p>:<>
      {diag?.conciliado&&<p>Reabra a conciliação no painel de pagamentos, com evidência SEI.</p>}
      {!!diag?.parcelas_pendentes&&<p>Regularize {diag.parcelas_pendentes} parcela(s) no painel de pagamentos, mediante devolução/estorno e cancelamento das programações efetivamente realizados.</p>}
      {diag?.apto&&<p>As parcelas estão zeradas. Comprovantes, ajustes e conciliações anteriores permanecem no histórico.</p>}
     </>}
    </div>}
    {podeAdministrar&&elegivel&&!form&&<Button size="sm" variant="outline" onClick={()=>{setForm(true);setChave(crypto.randomUUID());}}>Registrar ato de cancelamento</Button>}
    {!podeAdministrar&&<p className="text-xs text-muted-foreground">Registro restrito ao administrador, em NE aberta e sem reconferência pendente.</p>}
    {podeAdministrar&&form&&<div className="space-y-2 rounded border p-3">
     <div className="flex flex-wrap gap-2"><Button size="sm" variant={modo==="cancelar"?"default":"outline"} onClick={()=>{setModo("cancelar");setConfirmado(false);}}>Cancelar</Button><Button size="sm" variant={modo==="substituir"?"default":"outline"} onClick={()=>{setModo("substituir");setConfirmado(false);}}>Cancelar e substituir</Button></div>
     {modo==="substituir"&&<div><Label>Valor da nova solicitação (R$)</Label><Input value={valor} inputMode="decimal" onChange={e=>setValor(e.target.value)} /><p className="text-xs">Nova cadeia em rascunho; o documento e as assinaturas anteriores não são copiados.</p></div>}
     <div><Label>Número SEI do ato de cancelamento</Label><Input value={numero} maxLength={100} onChange={e=>setNumero(e.target.value)}/></div>
     <div><Label>Link SEI do ato</Label><SeiLink value={link} onChange={setLink}/></div>
     <div><Label>Data do ato</Label><Input type="date" value={data} onChange={e=>setData(e.target.value)}/></div>
     <div><Label>Justificativa</Label><Input value={motivo} maxLength={2000} onChange={e=>setMotivo(e.target.value)}/></div>
     <label className="flex gap-2 text-xs"><input type="checkbox" checked={confirmado} onChange={e=>setConfirmado(e.target.checked)}/>Confirmo que o ato anterior foi cancelado no SEI/e-Pública, conforme aplicável, e {recuperacao?"que todas as parcelas foram regularizadas por atos reais de devolução/estorno e cancelamento de programação, quando aplicáveis.":"que não há parcelas nem pagamentos associados."} O PACTO apenas registra o fato.</label>
     <div className="flex gap-2"><Button size="sm" disabled={!valido||m.isPending} onClick={()=>m.mutate()}>Confirmar {modo==="substituir"?"cancelamento e substituição":"cancelamento formal"}</Button><Button size="sm" variant="ghost" disabled={m.isPending} onClick={()=>setForm(false)}>Voltar</Button></div>
    </div>}
   </>}
  </div>}
 </details>;
}
