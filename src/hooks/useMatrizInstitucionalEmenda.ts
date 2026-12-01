import {useQuery} from "@tanstack/react-query";
import {supabase} from "@/integrations/supabase/client";
export const CHAVE_MATRIZ_INSTITUCIONAL=["emendas","politica-institucional"];
export function useMatrizInstitucionalEmenda(){
 return useQuery({queryKey:CHAVE_MATRIZ_INSTITUCIONAL,queryFn:async()=>{
  const r=await supabase.from("emenda_sub_matriz_institucional").select("*").order("versao",{ascending:false});
  if(r.error){
   if(["42P01","PGRST205"].includes(r.error.code))return {disponivel:false,versoes:[]};
   throw r.error;
  }
  return {disponivel:true,versoes:r.data??[]};
 }});
}
