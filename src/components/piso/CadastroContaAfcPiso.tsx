import {useState} from "react";
import {supabase} from "@/integrations/supabase/client";
import {Button} from "@/components/ui/button";
import {toast} from "sonner";
import {contaAfcCanonica} from "@/lib/piso/autorizacao-afc";
import type {Database} from "@/integrations/supabase/types";
type Conta=Database["public"]["Tables"]["piso_afc_contas_fms"]["Row"];
export function CadastroContaAfcPiso({contas,pode,onChange}:{contas:Conta[];pode:boolean;onChange:()=>void}){
 const [aberto,setAberto]=useState(false),[id,setId]=useState(""),[ident,setIdent]=useState(""),[data,setData]=useState(""),[saldo,setSaldo]=useState(""),[comp,setComp]=useState(""),[sei,setSei]=useState(""),[link,setLink]=useState(""),[busy,setBusy]=useState(false);
 if(!pode)return null;
 const escolher=(v:string)=>{const a=contas.find(c=>c.id===v);setId(v);setIdent(a?.identificacao??"");setData(a?.data_saldo??"");setSaldo(a?.saldo_bancario==null?"":String(a.saldo_bancario));setComp(a?.compromissos_preexistentes==null?"":String(a.compromissos_preexistentes));setSei(a?.documento_sei??"");setLink(a?.documento_link??"");};
 const valido=contaAfcCanonica(ident)&&!!data&&/^[0-9]+(\.[0-9]{1,2})?$/.test(saldo)&&/^[0-9]+(\.[0-9]{1,2})?$/.test(comp)&&!!sei.trim()&&/^https:\/\/[^\s]+$/.test(link);
 const salvar=async()=>{setBusy(true);try{const dados={data_saldo:data,saldo_bancario:Number(saldo),compromissos_preexistentes:Number(comp),documento_sei:sei.trim(),documento_link:link.trim()};const {data:gravada,error}=id?await supabase.from("piso_afc_contas_fms").update(dados).eq("id",id).select("id").single():await supabase.from("piso_afc_contas_fms").insert({...dados,identificacao:ident}).select("id").single();if(error||!gravada)throw error??new Error("Gravação não confirmada");toast.success("Conta e extrato registrados.");onChange();setAberto(false);}catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 return <div className="space-y-2 rounded border p-3"><Button variant="outline" size="sm" onClick={()=>setAberto(x=>!x)}>{aberto?"Fechar":"Gerenciar conta AFC (Admin)"}</Button>{aberto&&<>
 <label className="block text-xs">Conta<select className="block w-full rounded border bg-background p-2" value={id} onChange={e=>escolher(e.target.value)}><option value="">Nova conta</option>{contas.map(a=><option key={a.id} value={a.id}>{a.identificacao}</option>)}</select></label>
 <p className="text-xs">Use o identificador bancário canônico (banco/agência/conta-dígito), sem zeros de preenchimento na agência e conta. Não cadastre a mesma conta novamente. Extratos vinculados a reservas não podem ser sobrescritos.</p>
 <label className="block text-xs">Identificação<input className="block w-full rounded border bg-background p-2" placeholder="001/1234/123456-7" disabled={!!id} value={ident} onChange={e=>setIdent(e.target.value.toUpperCase())}/></label>
 {[[ "Data do extrato",data,setData,"date"],["Saldo bancário",saldo,setSaldo,"number"],["Compromissos anteriores (sem duplicar reservas PACTO)",comp,setComp,"number"],["Número SEI do extrato",sei,setSei,"text"],["Link SEI do extrato",link,setLink,"text"]].map(([l,v,f,t])=><label className="block text-xs" key={String(l)}>{String(l)}<input className="block w-full rounded border bg-background p-2" type={String(t)} step={t==="number"?"0.01":undefined} value={String(v)} onChange={e=>(f as (s:string)=>void)(e.target.value)}/></label>)}
 <Button disabled={busy||!valido} onClick={()=>void salvar()}>Salvar evidência bancária</Button>
 </>}</div>;
}
