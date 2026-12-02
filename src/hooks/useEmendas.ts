import {lerContextoDetalhe} from "@/lib/emendas/leitura-n";
import {carregarPaginasCentral} from "@/hooks/useCentralOperacionalEmendas";
import { useQuery } from "@tanstack/react-query";
import { supabase } from "@/integrations/supabase/client";

const ler = <T,>(dados: T | null, error: {message:string} | null): T => {
  if (error) throw new Error(error.message);
  return dados as T;
};

export function useCatalogosEmendas() {
  const prestadores = useQuery({
    queryKey: ["emendas","prestadores"],
    queryFn: async () => {
      const r=await supabase.from("prestadores").select("id,nome_instituicao,status").order("nome_instituicao");
      return ler(r.data ?? [],r.error);
    },
    staleTime: 60_000,
  });
  const convenios = useQuery({
    queryKey: ["emendas","convenios"],
    queryFn: async () => {
      const r=await supabase.from("convenios").select("id,prestador_id,objeto,link_processo_sei").order("created_at",{ascending:false});
      return ler(r.data ?? [],r.error);
    },
    staleTime: 60_000,
  });
  const termos = useQuery({
    queryKey: ["emendas","termos"],
    queryFn: async () => {
      const r=await supabase.from("termos_aditivos").select("id,convenio_id,identificador,objeto,created_at").order("created_at",{ascending:false});
      return ler(r.data ?? [],r.error);
    },
    staleTime: 60_000,
  });
  return {
    prestadores: prestadores.data ?? [],
    convenios: convenios.data ?? [],
    termos: termos.data ?? [],
    loading: prestadores.isPending || convenios.isPending || termos.isPending,
    error: prestadores.error || convenios.error || termos.error,
  };
}
export function useListaEmendas() {
  return useQuery({
    queryKey: ["emendas","lista"],
    queryFn: async () => {
      const [cadastro,resumo]=await Promise.all([
        carregarPaginasCentral((a,b)=>supabase.from("emendas").select("*").is("excluida_em",null).order("exercicio",{ascending:false}).order("created_at",{ascending:false}).order("id").range(a,b)),
        carregarPaginasCentral((a,b)=>supabase.from("emendas_resumo").select("*").order("id").range(a,b)),
      ]);
      return {
        cadastro,
        resumo,
      };
    },
  });
}
export function useDetalheEmenda(id:string) {
  return useQuery({
    queryKey:["emendas","detalhe",id],
    enabled:!!id,
    queryFn:async()=>{
      const r=await supabase.rpc("emenda_n_detalhe_v2",{p_emenda:id});
      if(r.error)throw r.error;
      return lerContextoDetalhe(r.data,id);
    },
  });
}
export const invalidarEmendas = async (qc:import("@tanstack/react-query").QueryClient) =>
  qc.invalidateQueries({queryKey:["emendas"]});
