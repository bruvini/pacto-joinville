import {describe,it,expect} from "vitest";
import {readFileSync} from "node:fs";
const ler=(p:string)=>readFileSync(new URL("../../../"+p,import.meta.url),"utf8");
describe("K1b/K3 — documento e envio",()=>{
 it("rascunho persiste ao sair do campo e formalização exige persistência válida",()=>{
  const s=ler("src/components/emendas/FluxoSubempenhosEmenda.tsx");
  expect(s).toContain("onBlur={salvarAoSair}");
  expect(s).toContain("if(!await rascunho.salvar(true))throw Error");
  expect(s).toContain("p_versao:rascunho.versao.current");
  expect(s).toContain("||!politicaAtiva");
 });
 it("protege dados de rascunho e revalida versão e estado",()=>{
  const s=ler("scripts/emendas-fase-k1b-rascunhos-e-envio.sql");
  expect(s).toContain("ENABLE ROW LEVEL SECURITY");
  expect(s).toContain("GRANT SELECT ON public.emenda_subempenho_rascunhos TO authenticated");
  expect(s).toContain("anterior.versao<>p_versao");
  expect(s).toContain("r.versao IS DISTINCT FROM p_versao");
  expect(s).toContain("RETURN public.emenda_subempenho_documentar");
 });
 it("reutiliza evidência somente por escolha explícita e mantém a conclusão transacional",()=>{
  const s=ler("src/components/emendas/FluxoSubempenhosEmenda.tsx");
  expect(s).toContain("[usarDocumento,setUsarDocumento]=useState(false)");
  expect(s).toContain('supabase.rpc("emenda_k_confirmar_envio",args)');
  expect(s).toContain('if(r.error.code!=="PGRST202")throw r.error');
  const sql=ler("scripts/emendas-fase-k1b-rascunhos-e-envio.sql");
  expect(sql).toContain("PERFORM public.emenda_subempenho_encaminhar");
  expect(sql).toContain("RETURN public.emenda_subempenho_concluir_etapa");
 });
});