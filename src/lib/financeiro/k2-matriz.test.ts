import {describe,it,expect} from "vitest";
import {readFileSync} from "node:fs";
const ler=(p:string)=>readFileSync(new URL("../../"+p,import.meta.url),"utf8");
describe("K2 — matriz existente e confirmação consciente",()=>{
 it("os três módulos usam o mesmo seletor do cadastro existente",()=>{
  for(const p of ["components/BlocoAssinaturas.tsx","components/pvh/AssinaturasSubempenhoPvh.tsx","components/pvh/AssinaturasDocumentoPvh.tsx","components/pvh/AssinaturasSolicitacaoEmpenhoPvh.tsx","components/emendas/AssinaturasSubempenhoEmenda.tsx"]){
   const s=ler(p);expect(s).toContain("<SeletorSignatarioFinanceiro");expect(s).toContain("onConfirmar=");
  }
 });
 it("seleção e nome manual não formalizam assinatura por blur",()=>{
  const s=ler("components/financeiro/PrimitivasFinanceiras.tsx").split("export type SignatarioFinanceiro")[1];
  expect(s).toContain("onValueChange={setId}");expect(s).toContain("await onConfirmar(selecionado)");
  expect(s).not.toContain("onBlur");expect(s).not.toContain("supabase");expect(s).toContain("emCurso.current");
 });
 it("catálogo histórico único deriva nomes dos registros existentes",()=>{
  const s=ler("hooks/useHistoricoAssinaturasManuais.ts");
  for(const t of ["assinaturas_etapa","piso_documento_assinaturas","pvh_subempenho_assinaturas","emenda_subempenho_assinaturas","assinaturas_manual_override"])expect(s).toContain(t);
  expect(ler("components/BlocoAssinaturas.tsx")).toContain("useHistoricoAssinaturasManuais()");
 });
});