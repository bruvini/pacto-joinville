import {useState} from "react";
import {useQuery,useMutation,useQueryClient} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import type {Tables} from "@/integrations/supabase/types";
import {Button} from "@/components/ui/button";
import {Input} from "@/components/ui/input";
import {Label} from "@/components/ui/label";
import {SeiLink} from "@/components/inputs/SeiLink";
import {toast} from "sonner";
type Doc=Tables<"emenda_subempenho_documentos_painel">;
type Snapshot={conclusao?:{concluido_em?:string;status_resultante?:string}|null;documento?:{numero_sei?:string;link_sei?:string;data_documento?:string};link_vigente?:string;assinaturas?:{grupo?:string;signatario_nome?:string;cargo_signatario?:string;numero_sei?:string;data_assinatura?:string}[];encaminhamento?:{numero_sei?:string;destino?:string;data_encaminhamento?:string;link_sei?:string}|null};
export function RevisaoDocumentoEmenda({documento,podeRevisar,onAtualizar}:{documento:Doc;podeRevisar:boolean;onAtualizar:()=>Promise<void>}){
 const qc=useQueryClient(),key=["emendas","revisoes-documentais",documento.subempenho_id,documento.tipo];
 const [aberto,setAberto]=useState(false),[form,setForm]=useState(false),[numero,setNumero]=useState(documento.numero_sei??""),[link,setLink]=useState(documento.link_sei??""),[data,setData]=useState(documento.data_documento??""),[motivo,setMotivo]=useState(""),[referencia,setReferencia]=useState(""),[refLink,setRefLink]=useState(""),[confirmado,setConfirmado]=useState(false),[chave,setChave]=useState(()=>crypto.randomUUID());
 const q=useQuery({queryKey:key,enabled:aberto&&!!documento.subempenho_id&&!!documento.tipo,retry:false,queryFn:async()=>{
  const r=await supabase.from("emenda_subempenho_revisoes").select("*").eq("subempenho_id",documento.subempenho_id!).eq("tipo",documento.tipo!).order("versao",{ascending:false});
  if(r.error){if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,historico:[]};throw r.error;}
  return {disponivel:true,historico:r.data??[]};
 }});
 const m=useMutation({mutationFn:async()=>{
  if(!documento.id||!confirmado)throw Error("Confirme a revisão e a necessidade de reconferência.");
  const r=await supabase.rpc(documento.conclusao_id?"emenda_l_revisar_concluida":"emenda_l_substituir_documento",{p_documento:documento.id,p_numero:numero.trim(),p_link:link.trim(),p_data:data,p_motivo:motivo.trim(),p_referencia_sei:referencia.trim(),p_referencia_link:refLink.trim(),p_confirmado:confirmado,p_chave:chave});
  if(r.error)throw r.error;
 },onSuccess:async()=>{setForm(false);await qc.invalidateQueries({queryKey:key});await onAtualizar();toast.success("Nova versão registrada. Reconfira assinaturas e encaminhamento exigidos.");},onError:(e:Error)=>toast.error(e.message)});
 const valido=numero.trim().length>0&&/^https:\/\/\S+$/i.test(link.trim())&&!!data&&motivo.trim().length>=10&&referencia.trim().length>0&&/^https:\/\/\S+$/i.test(refLink.trim())&&confirmado;
 return <details className="rounded border p-2" open={aberto} onToggle={e=>setAberto(e.currentTarget.open)}>
  <summary className="cursor-pointer text-xs font-medium">Substituição e reconferência · versão {documento.revisao_documental??1}</summary>
  {aberto&&<div className="space-y-2 pt-2">
  {q.isPending?<p className="text-xs">Consultando revisões…</p>:q.error?<p role="alert" className="text-xs text-destructive">{q.error.message}</p>:!q.data?.disponivel?<p className="text-xs text-muted-foreground">Aguardando ativação SQL de L2.</p>:<>
   <p className="text-xs text-muted-foreground">Para substituir documento ou corrigir conferência de assinatura/envio. A versão anterior fica no histórico; o valor e a matriz permanecem. Nenhuma evidência é copiada para a nova versão.</p>
   {q.data.historico.map(r=>{const s=r.snapshot_anterior as Snapshot;return <div key={r.id} className="rounded border p-2 space-y-1 text-xs">
    <p className="font-medium">Versão {r.versao-1} substituída · {new Date(r.registrado_em).toLocaleString("pt-BR")}</p>
    <p>Documento anterior: <a className="underline" target="_blank" rel="noopener noreferrer" href={s.link_vigente??s.documento?.link_sei}>{s.documento?.numero_sei}</a> · {s.documento?.data_documento}</p>
    <p>Motivo: {r.motivo} · <a href={r.referencia_link} className="underline" target="_blank" rel="noopener noreferrer">SEI {r.referencia_sei}</a></p>
    {(s.assinaturas??[]).map(a=><p key={a.grupo}>Assinatura histórica: {a.signatario_nome} · {a.grupo} · SEI {a.numero_sei}</p>)}
    {s.conclusao&&<p>Conclusão histórica preservada: {s.conclusao.concluido_em?new Date(s.conclusao.concluido_em).toLocaleString("pt-BR"):"—"} · {s.conclusao.status_resultante}</p>}
    {s.encaminhamento&&<p>Envio histórico: {s.encaminhamento.destino} · SEI {s.encaminhamento.numero_sei} · {s.encaminhamento.data_encaminhamento}</p>}
   </div>})}
   {!q.data.historico.length&&<p className="text-xs text-muted-foreground">Nenhuma substituição registrada.</p>}
   {podeRevisar&&!form&&<Button variant="outline" size="sm" onClick={()=>{setNumero(documento.numero_sei??"");setLink(documento.link_sei??"");setData(documento.data_documento??"");setMotivo("");setReferencia("");setRefLink("");setConfirmado(false);setChave(crypto.randomUUID());setForm(true);}}>Iniciar nova versão</Button>}
   {!podeRevisar&&<p className="text-xs text-muted-foreground">Substituição disponível ao administrador em NE aberta, sem outra reconferência pendente.</p>}
   {podeRevisar&&form&&<div className="space-y-2 rounded border p-3">
    {documento.conclusao_id&&<p role="alert" className="rounded border border-amber-400/50 p-2 text-xs">Esta etapa já foi concluída. A nova versão exige reconferência; pagamentos, valores e etapas posteriores existentes não serão alterados. Novos movimentos e fechamento da NE ficarão bloqueados até concluir a reconferência. Use apenas para correção documental sem alteração do ato financeiro.</p>}
    <p className="text-xs">Se apenas uma conferência estiver errada, mantenha os dados do documento e explique a necessidade de reconferência no motivo.</p>
    <div><Label>Número do documento</Label><Input value={numero} maxLength={100} onChange={e=>setNumero(e.target.value)}/></div>
    <div><Label>Link do documento</Label><SeiLink value={link} onChange={setLink}/></div>
    <div><Label>Data do documento</Label><Input type="date" value={data} onChange={e=>setData(e.target.value)}/></div>
    <div><Label>Justificativa</Label><Input value={motivo} maxLength={2000} onChange={e=>setMotivo(e.target.value)}/></div>
    <div><Label>Referência SEI da revisão</Label><Input value={referencia} maxLength={100} onChange={e=>setReferencia(e.target.value)}/></div>
    <div><Label>Link da referência</Label><SeiLink value={refLink} onChange={setRefLink}/></div>
    <label className="flex gap-2 text-xs"><input type="checkbox" checked={confirmado} onChange={e=>setConfirmado(e.target.checked)}/>Confirmo que a nova versão mantém o valor e exige reconferir as evidências, sem alterar atos no SEI/e-Pública automaticamente. {documento.conclusao_id&&"Conferi que a correção não invalida os atos financeiros ou documentos posteriores já realizados."}</label>
    <div className="flex gap-2"><Button size="sm" disabled={!valido||m.isPending} onClick={()=>m.mutate()}>Registrar nova versão</Button><Button size="sm" variant="ghost" disabled={m.isPending} onClick={()=>setForm(false)}>Cancelar</Button></div>
   </div>}
  </>}
  </div>}
 </details>;
}
