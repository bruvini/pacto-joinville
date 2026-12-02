import {describe,it,expect} from "vitest";
import {readFileSync} from "node:fs";
const ler=(p:string)=>readFileSync(new URL("../../../"+p,import.meta.url),"utf8");
describe("L4 — conciliação vigente e histórico",()=>{
 it("mantém as fotografias originais, distingue vigência e protege a transição",()=>{
  const s=ler("scripts/emendas-fase-l4-reabertura-ne.sql");
  expect(s).toContain("WHERE r.conciliacao_id=c.id");
  expect(s).toContain("guard_l4_reabertura_imutavel");
  expect(s).toContain("guard_l4_evento");
  expect(s).toContain("conciliacao_vigente_id");
  expect(s).toContain("public.emenda_l2b_pendente(p_lancamento)");
  expect(s).not.toMatch(/UPDATE public\.emenda_conciliacoes_ne\s+SET/i);
 });
 it("usa a fotografia vigente para bloquear a interface, sem ocultar histórico",()=>{
  const s=ler("src/routes/_authenticated/emendas.$id_.lancamentos.$lancamentoId.tsx");
  expect(s).toContain("emenda_n_lancamento_v2");
  const sql=ler("scripts/emendas-fase-n-leituras.sql");
  expect(sql).toContain("public.emenda_l4_conciliacoes_vigentes");
  expect(s).toContain("conciliacoes={q.data.conciliacoes}");
 });
});