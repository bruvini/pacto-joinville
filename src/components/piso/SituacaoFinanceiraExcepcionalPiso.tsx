import {useState} from "react";
import {useAuth} from "@/hooks/useAuth";
import {supabase} from "@/integrations/supabase/client";
import {Button} from "@/components/ui/button";
import {toast} from "sonner";
import {brl} from "@/lib/format";
import {conferenciaVigentePiso,travaExcepcionalPiso,situacaoDisponibilidadePiso,rotuloDisponibilidadePiso,rotuloMotivoReconferenciaPiso,type SituacaoDisponibilidadePiso} from "@/lib/piso/conferencia-federal";
import type {CtxPiso} from "@/lib/piso/regras";
export function SituacaoFinanceiraExcepcionalPiso({ctx,canEdit,onChange}:{ctx:CtxPiso;canEdit:boolean;onChange:()=>void}){
 const c=ctx.comp,{roles}=useAuth();
 const vigente=conferenciaVigentePiso(c,ctx.arquivos)&&travaExcepcionalPiso(c);
 const atual=situacaoDisponibilidadePiso(c,ctx.execucaoAfc?.disponibilidade_vigente);
 const [situacao,setSituacao]=useState<SituacaoDisponibilidadePiso>(atual??"em_analise"),[referencia,setReferencia]=useState(atual?c.manifestacao_financeira_afc?.referencia??"":""),[busy,setBusy]=useState(false);
 const pode=canEdit&&c.status!=="encerrada"&&roles.some(r=>r==="acp"||r==="admin")&&vigente;
 const salvar=async()=>{if(!pode||busy)return;setBusy(true);try{
 const {data,error}=await supabase.from("piso_competencias").update({manifestacao_financeira_afc:{situacao,referencia:referencia.trim()||null}}).eq("id",c.id).select("id").single();
 if(error||!data)throw error??new Error("Registro não confirmado.");
 toast.success("Disponibilidade registrada para acompanhamento.");onChange();
 }catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 return <section className="space-y-3 rounded-lg border p-4">
 <h3 className="font-semibold">4. Disponibilidade financeira</h3>
 <p className="text-xs text-muted-foreground">Registre a informação recebida da área financeira para cobrir a apuração de {c.valor_apurado_investsus==null?"valor a conferir":brl(c.valor_apurado_investsus)}. Não é necessário cadastrar conta, extrato, saldo bancário ou reserva. Este registro não constitui autorização de despesa.</p>
 <p className="rounded bg-muted p-2 text-sm">Situação: <b>{rotuloDisponibilidadePiso(atual)}</b>{atual&&c.manifestacao_financeira_afc?.referencia&&<> · {c.manifestacao_financeira_afc.referencia}</>}</p>
 {c.manifestacao_financeira_afc?.registrado_em&&<p className="text-xs text-muted-foreground">Último registro: {new Date(c.manifestacao_financeira_afc.registrado_em).toLocaleString("pt-BR")}{!atual?" · requer reconferência":""}</p>}
 {(ctx.execucaoAfc?.motivos_reconferencia??[]).length>0&&<ul className="list-disc pl-5 text-xs text-muted-foreground">{ctx.execucaoAfc?.motivos_reconferencia?.map(m=><li key={m}>{rotuloMotivoReconferenciaPiso(m)}</li>)}</ul>}
 {!vigente?<p className="text-xs">Confirme primeiro a situação de Joinville na publicação federal vigente.</p>:pode?<div className="space-y-2">
 <label className="block text-sm">Há recursos suficientes para pagar a competência?<select className="block w-full rounded border bg-background p-2" value={situacao} onChange={e=>setSituacao(e.target.value as SituacaoDisponibilidadePiso)}><option value="em_analise">Aguardando informação</option><option value="saldo_confirmado">Sim — saldo suficiente confirmado</option><option value="sem_saldo">Não — indisponível ou insuficiente</option></select></label>
 <label className="block text-sm">Referência da informação {situacao==="saldo_confirmado"?"(obrigatória)":"(opcional)"}<input className="block w-full rounded border bg-background p-2" value={referencia} maxLength={2000} placeholder="Ex.: confirmação recebida da área financeira, data ou referência SEI" onChange={e=>setReferencia(e.target.value)}/></label>
 <Button size="sm" disabled={busy||(situacao==="saldo_confirmado"&&!referencia.trim())} onClick={()=>void salvar()}>Registrar disponibilidade</Button>
 </div>:<p className="text-xs">Somente ACP/Admin podem registrar a informação recebida.</p>}
 </section>;
}
