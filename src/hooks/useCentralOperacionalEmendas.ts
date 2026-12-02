import {useQuery} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import type {FontesCentral} from "@/lib/emendas/central-operacional";
export async function carregarPaginasCentral<T>(fn:(a:number,b:number)=>PromiseLike<{data:T[]|null;error:{message:string}|null}>):Promise<T[]>{
 const rows:T[]=[];
 for(let i=0;i<10000;i+=500){const r=await fn(i,i+499);if(r.error)throw new Error(r.error.message);if(!r.data)throw new Error("Consulta retornou dados indisponíveis.");rows.push(...r.data);if(r.data.length<500)return rows;}
 throw new Error("Consulta excedeu 10.000 registros por grupo. Reduza o recorte; dados parciais não serão exibidos.");
}
export function useCentralOperacionalEmendas(ids:string[],enabled:boolean){
 const ordenados=[...new Set(ids)].sort();
 return useQuery({queryKey:["emendas","central-operacional",ordenados],enabled,staleTime:15000,queryFn:async():Promise<FontesCentral>=>{
  const lotes:string[][]=[];for(let i=0;i<ordenados.length;i+=40)lotes.push(ordenados.slice(i,i+40));
  const carregar=async<T,>(fn:(lote:string[],a:number,b:number)=>PromiseLike<{data:T[]|null;error:{message:string}|null}>)=>{
   const rows:T[]=[];for(const lote of lotes)rows.push(...await carregarPaginasCentral((a,b)=>fn(lote,a,b)));return rows;
  };
  const [nes,subempenhos,pagamentos,parcelas,documentos,competencias,solicitacoes,lancamentos,etapas,pareceres,assinaturas,fluxos,assinaturasFluxo,matrizes,institucional]=await Promise.all([
   carregar<FontesCentral["nes"][number]>((ids,a,b)=>supabase.from("emenda_f_ne_painel").select("*").in("emenda_id",ids).order("lancamento_id").range(a,b)),
   carregar<FontesCentral["subempenhos"][number]>((ids,a,b)=>supabase.from("emenda_subempenhos").select("*").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["pagamentos"][number]>((ids,a,b)=>supabase.from("emenda_pagamento_subempenhos_painel").select("*").in("emenda_id",ids).order("subempenho_id").range(a,b)),
   carregar<FontesCentral["parcelas"][number]>((ids,a,b)=>supabase.from("emenda_pagamento_parcelas_painel").select("*").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["documentos"][number]>((ids,a,b)=>supabase.from("emenda_subempenho_documentos_painel").select("*").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["competencias"][number]>((ids,a,b)=>supabase.from("emenda_f_competencias_painel").select("*").in("emenda_id",ids).order("lancamento_id").order("competencia_id").range(a,b)),
   carregar<FontesCentral["solicitacoes"][number]>((ids,a,b)=>supabase.from("emenda_solicitacoes").select("*").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["lancamentos"][number]>((ids,a,b)=>supabase.from("emenda_lancamentos").select("*").in("emenda_id",ids).is("excluido_em",null).order("id").range(a,b)),
   carregar<FontesCentral["etapas"][number]>((ids,a,b)=>supabase.from("emenda_etapas_documentais").select("id,lancamento_id,etapa,coord_orcamentos_confirmada,dotacao,fonte,conferido_em,numero_sei,link_sei,valor_solicitado").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["pareceres"][number]>((ids,a,b)=>supabase.from("emenda_pareceres_financeiros").select("id,lancamento_id,desfecho,ocorrido_em").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["assinaturas"][number]>((ids,a,b)=>supabase.from("emenda_assinaturas_conferidas").select("id,lancamento_id,papel").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["fluxos"][number]>((ids,a,b)=>supabase.from("emenda_fluxo_documentos").select("id,lancamento_id,contexto,reaberto_em,enviado_em,anulacao_id").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["assinaturasFluxo"][number]>((ids,a,b)=>supabase.from("emenda_fluxo_assinaturas").select("id,documento_id,papel").in("emenda_id",ids).order("id").range(a,b)),
   carregar<FontesCentral["matrizes"][number]>((ids,a,b)=>supabase.from("emenda_subempenho_matrizes").select("id,emenda_id,tipo,ativa").in("emenda_id",ids).eq("ativa",true).order("id").range(a,b)),
   supabase.from("emenda_sub_matriz_institucional").select("id").eq("ativa",true).limit(1),
  ]);
  if(institucional.error)throw institucional.error;
  return {nes,subempenhos,pagamentos,parcelas,documentos,competencias,solicitacoes,lancamentos,etapas,pareceres,assinaturas,fluxos,assinaturasFluxo,matrizes,institucionalAtiva:!!institucional.data?.length};
 }});
}
