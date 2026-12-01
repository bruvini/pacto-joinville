import {useState} from "react";
import {useMutation,useQueryClient} from "@tanstack/react-query";
import {toast} from "sonner";
import {supabase} from "@/integrations/supabase/client";
import {useMatrizInstitucionalEmenda,CHAVE_MATRIZ_INSTITUCIONAL} from "@/hooks/useMatrizInstitucionalEmenda";
import {Button} from "@/components/ui/button";
import {Input} from "@/components/ui/input";
import {Label} from "@/components/ui/label";
import {SeiLink} from "@/components/inputs/SeiLink";
export function PoliticaInstitucionalEmenda(){
 const q=useMatrizInstitucionalEmenda(),qc=useQueryClient();
 const [numero,setNumero]=useState(""),[link,setLink]=useState(""),[motivo,setMotivo]=useState(""),[confirmada,setConfirmada]=useState(false);
 const homologar=useMutation({mutationFn:async()=>{
  if(!confirmada)throw Error("Confirme a aprovação administrativa.");
  const r=await supabase.rpc("emenda_k_matriz_institucional_homologar",{p_numero_sei:numero.trim(),p_link_sei:link.trim(),p_justificativa:motivo.trim()});
  if(r.error)throw r.error;return r.data;
 },onSuccess:async v=>{setConfirmada(false);setNumero("");setLink("");setMotivo("");await qc.invalidateQueries({queryKey:CHAVE_MATRIZ_INSTITUCIONAL});toast.success("Política institucional homologada · versão "+v);},onError:(e:Error)=>toast.error(e.message)});
 return <section id="politica-emendas" className="space-y-3 rounded-lg border p-4">
  <h3 className="font-semibold">Emendas · política de assinatura e encaminhamento</h3>
  {q.isPending?<p className="text-sm text-muted-foreground">Consultando política…</p>:q.error?<p role="alert" className="text-sm text-destructive">Falha na consulta: {q.error.message}</p>:!q.data?.disponivel?<p className="text-sm text-muted-foreground">Aguardando implantação SQL da Fase K4.</p>:<>
   <p className="text-sm">A aprovação institucional vale para novos documentos de todas as emendas, salvo regra específica já homologada. Não registra assinaturas nem altera documentos anteriores.</p>
   <div className="rounded-md bg-muted/40 p-3 text-sm space-y-1">
    <p><strong>Solicitação de subempenho:</strong> Comissão obrigatória e fiscal opcional.</p>
    <p><strong>Empenho em liquidação:</strong> mesma matriz e envio à SEFAZ.UAF.ADE.</p>
    <p><strong>Aviso de subempenho:</strong> documento e valor efetivo, sem conferência adicional.</p>
   </div>
   <p className="text-sm font-medium">{q.data.versoes.find(v=>v.ativa)? "Versão vigente: "+q.data.versoes.find(v=>v.ativa)!.versao:"Nenhuma versão homologada"}</p>
   <div className="grid gap-2 sm:grid-cols-2">
    <div><Label>Número SEI da aprovação</Label><Input value={numero} onChange={e=>setNumero(e.target.value)}/></div>
    <div><Label>Link SEI da aprovação</Label><SeiLink value={link} onChange={setLink}/></div>
   </div>
   <div><Label>Justificativa da aprovação</Label><Input value={motivo} onChange={e=>setMotivo(e.target.value)}/></div>
   <label className="flex items-start gap-2 text-sm"><input type="checkbox" checked={confirmada} onChange={e=>setConfirmada(e.target.checked)}/>Confirmo que existe aprovação administrativa formal destas regras para Emendas.</label>
   <Button disabled={homologar.isPending||!confirmada||!numero.trim()||!/^https:\/\/\S+$/i.test(link.trim())||motivo.trim().length<10} onClick={()=>homologar.mutate()}>Homologar versão institucional</Button>
   {q.data.versoes.map(v=><div key={v.id} className="rounded border p-2 text-xs">Versão {v.versao} · {v.ativa?"Vigente":"Histórica"} · <a href={v.referencia_link_sei} target="_blank" rel="noopener noreferrer" className="underline">SEI {v.referencia_sei}</a> · {v.justificativa}</div>)}
  </>}
 </section>;
}
