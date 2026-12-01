import {describe,it,expect} from "vitest";
import {renderToStaticMarkup} from "react-dom/server";
import {readFileSync} from "node:fs";
import {CampoNumeroSei,EstadoDocumentoFinanceiro,MatrizFinanceira,LinhaRequisitoAssinatura,AssinaturaConferidaFinanceira,CabecalhoEtapaFinanceira,SecaoPagamentoFinanceiro} from "./PrimitivasFinanceiras";
describe("Fase J — apresentação financeira compartilhada",()=>{
 it("mantém o valor controlado e o bloqueio do módulo no campo SEI",()=>{
  const html=renderToStaticMarkup(<CampoNumeroSei value="123456" disabled onChange={()=>{}}/>);
  expect(html).toContain('value="123456"');expect(html).toContain("disabled");expect(html).toContain("Número SEI");
 });
 it("apresenta estados distintos fornecidos pelo módulo",()=>{
  const html=renderToStaticMarkup(<><EstadoDocumentoFinanceiro estado="completo"/><EstadoDocumentoFinanceiro estado="bloqueado"/><EstadoDocumentoFinanceiro estado="pendente" rotulo="Assinaturas pendentes"/></>);
  for(const label of ["Concluída","Aguardando anterior","Assinaturas pendentes"])expect(html).toContain(label);
 });
 it("exibe requisito opcional sem presumir assinatura e preserva o conteúdo histórico",()=>{
  const html=renderToStaticMarkup(<MatrizFinanceira estado={<span>Comissão pendente</span>}>
   <LinhaRequisitoAssinatura titulo="Fiscal" descricao="Opcional"><span>Não informado</span></LinhaRequisitoAssinatura>
   <AssinaturaConferidaFinanceira nome="Fiscal de teste" cargo="Fiscal · 2026-12-01" evidencia={<a href="https://example.org">SEI 123</a>}/>
  </MatrizFinanceira>);
  for(const label of ["Matriz de assinaturas","Comissão pendente","Opcional","Não informado","Fiscal de teste","SEI 123"])expect(html).toContain(label);
  expect(html).not.toContain("Retirar assinatura");
 });
 it("só apresenta retirada quando o módulo fornece a ação",()=>{
  const html=renderToStaticMarkup(<AssinaturaConferidaFinanceira nome="Teste" cargo="Fiscal" onRetirar={()=>{}} retirando/>);
  expect(html).toContain("Retirar assinatura de Teste");expect(html).toContain("disabled");
 });
 it("mantém a ordem documental dos pagamentos sem presumir quitação",()=>{
  const html=renderToStaticMarkup(<><SecaoPagamentoFinanceiro tipo="programacao">Programado</SecaoPagamentoFinanceiro><SecaoPagamentoFinanceiro tipo="comprovante">Não pago</SecaoPagamentoFinanceiro></>);
  expect(html.indexOf("1. Programação")).toBeLessThan(html.indexOf("2. Comprovante"));expect(html).toContain("Não pago");
 });
 it("renderiza o estado e a descrição de uma etapa sem decidir seu avanço",()=>{
  const html=renderToStaticMarkup(<CabecalhoEtapaFinanceira titulo="Aviso" descricao="Encaminhamento" estado={<EstadoDocumentoFinanceiro estado="bloqueado"/>}/>);
  expect(html).toContain("Aviso");expect(html).toContain("Encaminhamento");expect(html).toContain("Aguardando anterior");
 });
 it("mantém a persistência, o autosave e os gates nos adaptadores de origem",()=>{
  const read=(p:string)=>readFileSync(new URL("../../"+p,import.meta.url),"utf8");
  const piso=read("components/piso/DocumentoCard.tsx");
  const pvh=read("components/pvh/CadeiaSubempenhoPvh.tsx");
  const emendas=read("components/emendas/FluxoSubempenhosEmenda.tsx");
  expect(piso).toContain("onBlur={salvar}");expect(piso).toContain('from("piso_documentos")');
  expect(pvh).toContain("encaminharDepoisDePersistir(persistirAgora");expect(pvh).toContain("pvh_confirmar_movimento_liquidacao_sefaz");
  expect(emendas).toContain("emenda_subempenho_documentar");expect(emendas).toContain("documento.status_documental!==");
  expect(emendas).toContain("faseIAtiva(ne)");
  const shared=read("components/financeiro/PrimitivasFinanceiras.tsx");
  expect(shared).not.toMatch(/supabase|useMutation|useQuery|\.rpc\(/);
 });
});
