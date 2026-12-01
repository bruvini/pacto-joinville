import {useEffect,useRef,useState} from "react";
import {useQuery,useQueryClient} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";

type Campos={numero:string;link:string;data:string;valorAviso:string};
type Rascunho={disponivel:boolean;campos:Campos|null;versao:number};
/** Rascunho editável, não evidência oficial. Fila local + revisão otimista no servidor. */
export function useRascunhoDocumentoEmenda(subempenho:string,tipo:string,editavel:boolean,dataInicial:string){
 const qc=useQueryClient();
 const key=["emendas","rascunho-documento",subempenho,tipo];
 const inicial:Campos={numero:"",link:"",data:dataInicial,valorAviso:""};
 const [campos,setCampos]=useState<Campos>(inicial);
 const atual=useRef(campos),persistido=useRef(campos),versao=useRef(0),hidratado=useRef(false);
 const fila=useRef<Promise<boolean>>(Promise.resolve(true)),pendentes=useRef(0);
 const [salvando,setSalvando]=useState(false),[erro,setErro]=useState<string|null>(null),[sujo,setSujo]=useState(false);
 const consulta=useQuery({queryKey:key,enabled:editavel,staleTime:0,retry:false,refetchOnWindowFocus:false,queryFn:async():Promise<Rascunho>=>{
  const r=await supabase.from("emenda_subempenho_rascunhos").select("campos,versao").eq("subempenho_id",subempenho).eq("tipo",tipo).maybeSingle();
  if(r.error){
   if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,campos:null,versao:0};
   throw r.error;
  }
  return {disponivel:true,campos:r.data?.campos as Campos??null,versao:r.data?.versao??0};
 }});
 useEffect(()=>{
  if(!consulta.data||hidratado.current)return;
  hidratado.current=true;
  if(consulta.data.campos){atual.current=consulta.data.campos;persistido.current=consulta.data.campos;setCampos(consulta.data.campos);}
  versao.current=consulta.data.versao;
 },[consulta.data]);
 const alterar=(campo:keyof Campos,valor:string)=>{
  atual.current={...atual.current,[campo]:valor};setCampos(atual.current);setSujo(true);
 };
 const salvar=(forcar=false)=>{
  if(!editavel||!consulta.data?.disponivel||!hidratado.current)return Promise.resolve(false);
  const snapshot={...atual.current};
  pendentes.current++;setSalvando(true);
  const tarefa=fila.current.then(async()=>{
   if(!forcar&&JSON.stringify(snapshot)===JSON.stringify(persistido.current))return true;
   const r=await supabase.rpc("emenda_k_rascunho_salvar",{p_subempenho:subempenho,p_tipo:tipo,p_versao:versao.current,p_campos:snapshot});
   if(r.error)throw r.error;
   if(r.data==null)throw Error("Versão de rascunho não retornada.");
   versao.current=r.data;persistido.current=snapshot;
   qc.setQueryData<Rascunho>(key,{disponivel:true,campos:snapshot,versao:r.data});
   setSujo(JSON.stringify(atual.current)!==JSON.stringify(snapshot));setErro(null);
   return true;
  }).catch((e:any)=>{setErro(e.message??"Falha ao salvar rascunho.");setSujo(true);return false;}).finally(()=>{
   pendentes.current--;if(!pendentes.current)setSalvando(false);
  });
  fila.current=tarefa;return tarefa;
 };
 return {campos,alterar,salvar,versao,disponivel:consulta.data?.disponivel===true,legado:consulta.data?.disponivel===false,
  carregando:editavel&&(!consulta.data&&!consulta.error),erroConsulta:consulta.error,erro,salvando,sujo};
}
