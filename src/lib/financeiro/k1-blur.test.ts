import {describe,it,expect} from "vitest";
import {readFileSync} from "node:fs";
import {patchAutosaveSubempenhoPvh,type FormAutosaveSubempenhoPvh} from "@/lib/pvh/subempenhos";
const read=(p:string)=>readFileSync(new URL("../../"+p,import.meta.url),"utf8");
describe("K1 — gravação documental por blur",()=>{
 it("PVH grava a diferença na fila, não por temporizador",()=>{
  const s=read("components/pvh/CadeiaSubempenhoPvh.tsx");
  expect(s).not.toContain("timerAutosaveRef");
  expect(s).not.toContain("setTimeout(");
  expect(s.indexOf("const tarefa = filaPersistenciaRef.current.then")).toBeLessThan(s.indexOf("const patch = patchAutosaveSubempenhoPvh(snapshot"));
  expect(s).toContain("onBlur={()=>void persistirAgora()}");
  expect(s).toContain("encaminharDepoisDePersistir(persistirAgora");
  expect(s).toContain("...persistidoRef.current,");
  expect(s).toContain("Tentar novamente");
 });
 it("uma reversão feita durante a primeira gravação gera o patch correto",()=>{
  const vazio:FormAutosaveSubempenhoPvh={solicitacao_sei_numero:"",solicitacao_sei_link:"",movimento_liquidacao_sei_numero:"",movimento_liquidacao_sei_link:"",movimento_subempenho_sei_numero:"",movimento_subempenho_sei_link:"",movimento_subempenho_data:""};
  const primeiro={...vazio,solicitacao_sei_numero:"123"};
  expect(patchAutosaveSubempenhoPvh(primeiro,vazio)).toEqual({solicitacao_sei_numero:"123"});
  expect(patchAutosaveSubempenhoPvh(vazio,primeiro)).toEqual({solicitacao_sei_numero:null});
 });
 it("Piso permanece com blur e link composto não grava na troca interna de foco",()=>{
  expect(read("components/piso/DocumentoCard.tsx")).toContain("onBlur={salvar}");
  expect(read("components/financeiro/PrimitivasFinanceiras.tsx")).toContain("!event.currentTarget.contains(event.relatedTarget");
 });
});