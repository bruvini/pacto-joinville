import {useQuery} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
import {lerContextoDashboard,unirContextosDashboard,type ContextoDashboard} from "@/lib/emendas/leitura-n";
export async function carregarPaginasCentral<T>(fn:(a:number,b:number)=>PromiseLike<{data:T[]|null;error:{message:string}|null}>):Promise<T[]>{
 const rows:T[]=[];
 for(let i=0;i<10000;i+=500){const r=await fn(i,i+499);if(r.error)throw new Error(r.error.message);if(!r.data)throw new Error("Consulta retornou dados indisponíveis.");rows.push(...r.data);if(r.data.length<500)return rows;}
 throw new Error("Consulta excedeu 10.000 registros por grupo. Reduza o recorte; dados parciais não serão exibidos.");
}
export function useCentralOperacionalEmendas(ids:string[],enabled:boolean){
 const ordenados=[...new Set(ids)].sort();
 return useQuery({queryKey:["emendas","central-operacional",ordenados],enabled,staleTime:15000,queryFn:async():Promise<ContextoDashboard>=>{
  const lotes:ContextoDashboard[]=[];
  for(let i=0;i<ordenados.length;i+=40){
   const ids=ordenados.slice(i,i+40),r=await supabase.rpc("emenda_n_dashboard_v2",{p_emendas:ids});
   if(r.error)throw r.error;lotes.push(lerContextoDashboard(r.data,ids));
  }
  return unirContextosDashboard(lotes);
 }});
}
