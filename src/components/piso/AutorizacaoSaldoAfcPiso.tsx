import {useState} from "react";
import {useQuery} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import {Button} from "@/components/ui/button";
import {brl} from "@/lib/format";
import {toast} from "sonner";
import {validarDistribuicaoAfc} from "@/lib/piso/autorizacao-afc";
import {ausenciaConferidaPiso} from "@/lib/piso/conferencia-federal";
import type {CtxPiso} from "@/lib/piso/regras";
export function AutorizacaoSaldoAfcPiso({ctx,pode,onChange}:{ctx:CtxPiso;pode:boolean;onChange:()=>void}){
 const c=ctx.comp,m=c.manifestacao_financeira_afc,parts=ctx.parts.filter(p=>!p.sem_elegiveis);
 const livro=useQuery({queryKey:["piso-afc-reserva-excepcional",c.id],queryFn:async()=>{const {data,error}=await supabase.from("piso_afc_conciliacoes").select("*").eq("competencia_id",c.id).maybeSingle();if(error)throw error;return data;}});
 const decisao=livro.data?.autorizacao_saldo_anterior as any;
 const vigente=livro.data?.situacao==="confirmada"&&!!decisao;
 const [valores,setValores]=useState<Record<string,string>>({}),[confirmo,setConfirmo]=useState(false),[motivo,setMotivo]=useState(""),[busy,setBusy]=useState(false);
 const distribuicao=validarDistribuicaoAfc(parts,valores,m?.valor_proposto);
 const pronto=ausenciaConferidaPiso(c,ctx.arquivos)&&m?.situacao==="saldo_em_avaliacao"&&c.etapas_concluidas?.["1"]&&c.etapas_concluidas?.["2"]&&!c.etapas_reconferir?.some((n:number)=>n===1||n===2);
 const operar=async(reabrir:boolean)=>{setBusy(true);try{
  const resultado=reabrir?await supabase.rpc("piso_p3_reconferir_saldo",{p_competencia:c.id,p_decisao:decisao.id,p_justificativa:motivo}):await supabase.rpc("piso_p3_autorizar_saldo",{p_competencia:c.id,p_manifestacao_em:m.registrado_em,p_decisao_anterior:decisao?.id??null,p_distribuicao:distribuicao!,p_confirmo:confirmo});
  if(resultado.error)throw resultado.error;
  setConfirmo(false);setMotivo("");setValores({});await livro.refetch();onChange();
  toast.success(reabrir?"Reconferência registrada. Reserva mantida.":"Cobertura autorizada e reservada. Confira as dependências de execução.");
 }catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 return <div className="space-y-3 rounded-lg border p-3">
 <h4 className="font-semibold">Autorização de cobertura por saldo anterior</h4>
 {livro.isError?<p className="text-sm text-destructive">Não foi possível consultar a reserva. Recarregue antes de decidir.</p>:livro.isPending?<p className="text-xs">Consultando reserva…</p>:<>
 {decisao?<><p className="text-sm"><b>{vigente?"Cobertura autorizada":"Reconferência financeira"}</b> · {brl(Number(decisao.valor_autorizado))} · Reserva mantida: {brl(Number(livro.data?.valor_reservado))}</p>
 <p className="text-xs">Saldo da apuração não coberto pela decisão: {brl(Number(decisao.saldo_nao_coberto))}. A reserva não corresponde a novo repasse federal nem a pagamento.</p>
 <p className="text-xs">Decisão {new Date(decisao.autorizado_em).toLocaleString("pt-BR")} · SEI {decisao.manifestacao?.numero_sei} · Conta {decisao.extrato?.identificacao}</p>
 <div className="space-y-1">{Object.entries(decisao.distribuicao??{}).map(([id,v]:[string,any])=><p className="text-xs" key={id}>{parts.find(p=>p.id===id)?.prestadores?.nome_instituicao??id}: {brl(Number(v.autorizado))} de {brl(Number(v.devido))}</p>)}</div>
 </>:<p className="text-sm text-muted-foreground">Nenhuma cobertura autorizada nesta competência.</p>}
 {pode&&vigente&&<><label className="block text-xs">Motivo da reconferência<textarea className="block w-full rounded border bg-background p-2" value={motivo} onChange={e=>setMotivo(e.target.value)}/></label><Button variant="outline" disabled={busy||motivo.trim().length<20} onClick={()=>void operar(true)}>Reabrir para reconferência (manter reserva)</Button></>}
 {pode&&!vigente&&pronto&&<div className="space-y-2">
 <p className="text-xs">Distribua expressamente o valor em avaliação ({brl(Number(m.valor_proposto))}) entre as instituições elegíveis. Informe zero quando não houver cobertura.</p>
 {parts.map(p=><label className="block text-xs" key={p.id}>{p.prestadores?.nome_instituicao??p.id} · Apurado: {p.valor_devido==null?"Não informado":brl(Number(p.valor_devido))}<input className="block w-full rounded border bg-background p-2" type="number" min="0" step="0.01" value={valores[p.id]??""} onChange={e=>{setValores(old=>({...old,[p.id]:e.target.value}));setConfirmo(false);}}/></label>)}
 <label className="flex gap-2 text-xs"><input type="checkbox" checked={confirmo} onChange={e=>setConfirmo(e.target.checked)}/>Confirmo a decisão financeira formal, a fonte, o orçamento e a distribuição documentados no SEI. A cobertura será reservada e a execução ficará condicionada às demais etapas e guardas do sistema.</label>
 <Button disabled={busy||!confirmo||!distribuicao} onClick={()=>void operar(false)}>Autorizar cobertura e reservar saldo</Button>
 </div>}
 {pode&&!vigente&&!pronto&&<p className="text-xs text-muted-foreground">Registre manifestação atual com saldo em avaliação e conclua a conferência da publicação antes de autorizar.</p>}
 </>}
 </div>;
}
