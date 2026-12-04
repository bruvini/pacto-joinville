import {useState} from "react";
import {Button} from "@/components/ui/button";
import {supabase} from "@/integrations/supabase/client";
import {brl} from "@/lib/format";
import {hrefSei,linkValido} from "@/lib/sei";
import {toast} from "sonner";
import {coberturaAfcP4,type EventoPagamentoP4} from "@/lib/piso/execucao-afc";
import type {CtxPiso} from "@/lib/piso/regras";
type Props={ctx:CtxPiso;obrigacaoId?:string;canEdit:boolean;modo:"pagamento"|"comunicacao";onChange:()=>void};
export function EventosPagamentoPiso({ctx,obrigacaoId,canEdit,modo,onChange}:Props){
 const cobertura=coberturaAfcP4(ctx);
 const eventos=(ctx.execucaoAfc?.eventos??[]).filter(e=>!obrigacaoId||e.obrigacao_id===obrigacaoId);
 const cadeias=(ctx.subempenhos??[]).filter(s=>s.obrigacao_id===obrigacaoId&&Number(s.valor)>0);
 const [aberto,setAberto]=useState(false),[alvo,setAlvo]=useState(""),[valor,setValor]=useState(""),[sei,setSei]=useState(""),[link,setLink]=useState(""),[data,setData]=useState(""),[dest,setDest]=useState(""),[assunto,setAssunto]=useState(""),[corpo,setCorpo]=useState(""),[busy,setBusy]=useState(false);
 const iniciar=(id:string)=>{setAlvo(id);setSei("");setLink("");setData("");setValor("");setDest("");setAssunto("");setCorpo("");setAberto(true)};
 const evento=eventos.find(e=>e.id===alvo);const cadeia=cadeias.find(s=>s.id===alvo);
 const livre=cadeia?Math.max(0,Number(cadeia.valor)-eventos.filter(e=>e.subempenho_id===cadeia.id).reduce((a,e)=>a+Number(e.valor),0)):0;
 const camposValidos=/^[0-9]{1,20}$/.test(sei.trim())&&linkValido(link)&&!!data;
 const salvar=async()=>{if(!cobertura||!canEdit||busy||!camposValidos)return;setBusy(true);try{
 const dados={p_decisao:cobertura.decisao_id,p_sei:sei.trim(),p_link:hrefSei(link),p_data:data};
 const result=modo==="comunicacao"?await supabase.rpc("piso_p4_comunicar",{...dados,p_evento:alvo,p_destinatarios:dest.split(/[;,]/).map(x=>x.trim()).filter(Boolean),p_assunto:assunto,p_corpo:corpo}):evento?await supabase.rpc("piso_p4_confirmar_pagamento",{...dados,p_evento:alvo}):await supabase.rpc("piso_p4_programar",{...dados,p_subempenho:alvo,p_valor:Number(valor)});
 if(result.error)throw result.error;
 setAberto(false);onChange();toast.success("Evento registrado.");
 }catch(e){toast.error((e as any)?.message??String(e));}finally{setBusy(false);}};
 const label=(s:string,v:string,f:(x:string)=>void,t="text")=><label className="block text-xs">{s}<input className="block w-full rounded border bg-background p-2" type={t} value={v} onChange={e=>f(e.target.value)}/></label>;
 return <div className="space-y-3">
 <p className="text-xs text-muted-foreground">{modo==="pagamento"?"Cada programação e comprovante pertence a um evento independente. O valor pago da NE é a soma dos eventos confirmados.":"Registre a comunicação realizada no SEI para cada programação. O PACTO não envia o e-mail neste formulário."}</p>
 {eventos.map((e:EventoPagamentoP4)=><div key={e.id} className="rounded border p-3 text-sm space-y-1"><b>{brl(e.valor)}</b> · {ctx.parts.find(p=>p.id===e.participante_id)?.prestadores?.nome_instituicao??"Instituição"}
 <p>Programação: <a className="underline" href={e.programacao_link} target="_blank" rel="noreferrer">{e.programacao_sei}</a> · {e.programacao_data}</p>
 <p>{e.pago_em?"Pago: "+e.data_pagamento+" · comprovante "+e.comprovante_sei:"Pagamento pendente"}</p>
 <p>{e.comunicado_em?"Comunicação: "+e.comunicacao_sei:"Comunicação pendente"}</p>
 {canEdit&&cobertura&&(modo==="pagamento"?!e.pago_em:!e.comunicado_em)&&<Button variant="outline" size="sm" onClick={()=>iniciar(e.id)}>{modo==="pagamento"?"Registrar comprovante":"Registrar comunicação"}</Button>}
 </div>)}
 {modo==="pagamento"&&canEdit&&cobertura&&cadeias.map(s=>{const restante=Number(s.valor)-eventos.filter(e=>e.subempenho_id===s.id).reduce((a,e)=>a+Number(e.valor),0);return restante>0.009?<Button key={s.id} variant="outline" size="sm" onClick={()=>iniciar(s.id)}>Programar solicitação {s.sequencia} · {brl(restante)}</Button>:null;})}
 {aberto&&<div className="rounded border p-3 space-y-2">
 <p className="font-medium text-sm">{modo==="comunicacao"?"Comunicação enviada":evento?"Comprovante de pagamento":"Nova programação"}</p>
 {!evento&&modo==="pagamento"&&label("Valor (R$; use ponto decimal)",valor,setValor,"number")}
 {label("Número SEI do documento",sei,setSei)}{label("Link SEI",link,setLink)}{label("Data",data,setData,"date")}
 {modo==="comunicacao"&&<>{label("Destinatários (separados por ponto e vírgula)",dest,setDest)}{label("Assunto",assunto,setAssunto)}<label className="block text-xs">Conteúdo enviado<textarea className="block w-full rounded border bg-background p-2" value={corpo} onChange={e=>setCorpo(e.target.value)}/></label></>}
 <div className="flex gap-2"><Button disabled={busy||!camposValidos||!canEdit||(!evento&&(!Number.isFinite(Number(valor))||Number(valor)<=0||Number(valor)>livre))||(modo==="comunicacao"&&(!dest.trim()||!assunto.trim()||!corpo.trim()))} onClick={()=>void salvar()}>Registrar</Button><Button variant="ghost" disabled={busy} onClick={()=>setAberto(false)}>Cancelar</Button></div>
 </div>}
 </div>;
}
