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
export function RetificacaoLinkDocumentoEmenda({documento,podeAdministrar,onAtualizar}:{documento:Doc;podeAdministrar:boolean;onAtualizar:()=>Promise<void>}){
 const qc=useQueryClient(),key=["emendas","retificacoes-link",documento.id];
 const [aberto,setAberto]=useState(false),[link,setLink]=useState(""),[motivo,setMotivo]=useState(""),[confirmado,setConfirmado]=useState(false);
 const [chave,setChave]=useState(()=>crypto.randomUUID()),[versao,setVersao]=useState(0);
 const q=useQuery({queryKey:key,enabled:aberto&&!!documento.id,retry:false,queryFn:async()=>{
  const r=await supabase.from("emenda_subempenho_retificacoes").select("*").eq("documento_id",documento.id!).order("versao",{ascending:false});
  if(r.error){if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,historico:[]};throw r.error;}
  return {disponivel:true,historico:r.data??[]};
 }});
 const historico=q.data?.historico??[],vigente=historico[0];
 const [formAberto,setFormAberto]=useState(false);
 const iniciar=()=>{setLink(vigente?.link_novo??documento.link_sei??"");setMotivo("");setConfirmado(false);setVersao(vigente?.versao??0);setChave(crypto.randomUUID());setFormAberto(true);};
 const salvar=useMutation({mutationFn:async()=>{
  if(!documento.id||!documento.numero_sei||!documento.data_documento||!confirmado)throw Error("Confirme que é o mesmo documento.");
  const r=await supabase.rpc("emenda_l_retificar_link",{p_documento:documento.id,p_versao_esperada:versao,p_link_novo:link.trim(),p_motivo:motivo.trim(),p_numero_sei:documento.numero_sei,p_data_documento:documento.data_documento,p_mesmo_documento:confirmado,p_chave:chave});
  if(r.error)throw r.error;
 },onSuccess:async()=>{setFormAberto(false);await qc.invalidateQueries({queryKey:key});await onAtualizar();toast.success("Link retificado. Documento e histórico preservados.");},onError:(e:Error)=>toast.error(e.message)});
 return <details open={aberto} onToggle={e=>setAberto(e.currentTarget.open)} className="rounded border p-2">
  <summary className="cursor-pointer text-xs font-medium">Retificação documental · link e histórico</summary>
  {aberto&&<div className="space-y-2 pt-2">
   {q.isPending?<p className="text-xs">Consultando histórico…</p>:q.error?<p role="alert" className="text-xs text-destructive">{q.error.message}</p>:!q.data?.disponivel?<p className="text-xs text-muted-foreground">Aguardando ativação SQL de L1.</p>:<>
    <p className="text-xs text-muted-foreground">Corrija somente o endereço eletrônico do mesmo documento SEI. Número, data, valor, assinaturas e conclusão não mudam. Substituições e NEs encerradas exigem revisão própria.</p>
    {historico.map(h=><div key={h.id} className="space-y-1 rounded border p-2 text-xs">
     <p className="font-medium">Versão {h.versao} · {h.id===vigente?.id?"Vigente":"Histórica"} · {new Date(h.registrado_em).toLocaleString("pt-BR")}</p>
     <p>Anterior: <a href={h.link_anterior} target="_blank" rel="noopener noreferrer" className="underline break-all">{h.link_anterior}</a></p>
     <p>Novo: <a href={h.link_novo} target="_blank" rel="noopener noreferrer" className="underline break-all">{h.link_novo}</a></p>
     <p>Motivo: {h.motivo}</p>
    </div>)}
    {!historico.length&&<p className="text-xs text-muted-foreground">Nenhuma retificação registrada.</p>}
    {podeAdministrar&&!formAberto&&<Button size="sm" variant="outline" onClick={iniciar}>Corrigir link do mesmo documento</Button>}
    {podeAdministrar&&formAberto&&<div className="space-y-2 rounded border p-3">
     <p className="text-xs">SEI {documento.numero_sei} · {documento.data_documento} · versão atual {versao}</p>
     <div><Label>Novo link SEI</Label><SeiLink value={link} onChange={setLink}/></div>
     <div><Label>Motivo da correção</Label><Input value={motivo} onChange={e=>setMotivo(e.target.value)} maxLength={2000}/></div>
     <label className="flex gap-2 text-xs"><input type="checkbox" checked={confirmado} onChange={e=>setConfirmado(e.target.checked)}/>Conferi no SEI que o novo link abre exatamente o mesmo documento, sem alteração do conteúdo ou das evidências.</label>
     <div className="flex gap-2"><Button size="sm" disabled={salvar.isPending||!confirmado||motivo.trim().length<10||!/^https:\/\/\S+$/i.test(link.trim())||link.trim()===(vigente?.link_novo??documento.link_sei)} onClick={()=>salvar.mutate()}>Registrar retificação</Button>
      <Button size="sm" variant="ghost" disabled={salvar.isPending} onClick={()=>setFormAberto(false)}>Cancelar</Button></div>
    </div>}
   </>}
  </div>}
 </details>;
}
