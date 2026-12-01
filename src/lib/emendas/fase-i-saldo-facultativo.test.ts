import {describe,it,expect} from "vitest";
import {readFileSync} from "node:fs";
import {apurarProtecaoNe,saldoSolicitavel,faseIAtiva} from "./saldo-facultativo";
describe("Emendas Fase I — reservas facultativas",()=>{
 it("permite subempenhar diretamente uma NE sem reservas",()=>{
  expect(saldoSolicitavel({faseI:true,saldoGlobal:510000,reservaAtiva:false,saldoReserva:null})).toBe(510000);
 });
 it("preserva o compromisso e a reserva histórica sem duplicar valores",()=>{
  expect(apurarProtecaoNe(510000,[{reserva:510000,compromisso:510000}])).toEqual({protegido:510000,livre:0,reservasNaoConsumidas:0,comprometido:510000});
 });
 it("protege reservas de outras competências, não apenas o maior total global",()=>{
  expect(apurarProtecaoNe(100,[{reserva:60,compromisso:0},{reserva:0,compromisso:40}])).toMatchObject({livre:0,protegido:100});
 });
 it("mantém teto da reserva ativa, mesmo quando sobra saldo global",()=>{
  expect(saldoSolicitavel({faseI:true,saldoGlobal:60,reservaAtiva:true,saldoReserva:10})).toBe(10);
 });
 it("permite liberar apenas a parcela da reserva ainda não comprometida",()=>{
  const original=apurarProtecaoNe(510000,[{reserva:510000,compromisso:400000}]);
  const revisado=apurarProtecaoNe(510000,[{reserva:400000,compromisso:400000}]);
  expect(original.livre).toBe(0);expect(revisado.livre).toBe(110000);
  expect(original.comprometido).toBe(revisado.comprometido);
 });
 it("não inventa saldo enquanto o SQL novo não estiver aplicado",()=>{
  expect(faseIAtiva({})).toBe(false);expect(faseIAtiva({fase_i_ativa:true})).toBe(true);
  expect(saldoSolicitavel({faseI:false,saldoGlobal:100,reservaAtiva:false,saldoReserva:null})).toBeNull();
  expect(saldoSolicitavel({faseI:true,saldoGlobal:null,reservaAtiva:false,saldoReserva:null})).toBeNull();
 });
 it("preserva centavos, anulações e saldo negativo para diagnóstico",()=>{
  expect(apurarProtecaoNe(0.3,[{reserva:0.1,compromisso:0},{reserva:0,compromisso:0.2}]).livre).toBe(0);
  expect(apurarProtecaoNe(90,[{reserva:60,compromisso:0},{reserva:0,compromisso:40}]).livre).toBe(-10);
  expect(apurarProtecaoNe(100,[],80).livre).toBe(20);
 });
 it("SQL usa precondições, locks e atualização transacional sem alterações de dados",()=>{
  const sql=readFileSync(new URL("../../../scripts/emendas-fase-i-saldo-facultativo.sql",import.meta.url),"utf8");
  expect(sql).toMatch(/^BEGIN;/m);expect(sql).toMatch(/^COMMIT;/m);
  expect(sql).toContain("FOR UPDATE");expect(sql).toContain("teto IS NOT NULL");
  expect(sql).toContain("sum(greatest(x.valor_distribuido,x.compromissos_novos))");
  expect(sql).toContain("security_invoker=true");expect(sql).toContain("fase_i_ativa");
  expect(sql).not.toMatch(/(?:DELETE\s+FROM|INSERT\s+INTO|UPDATE\s+public\.emenda_|DROP\s+TABLE|TRUNCATE)/i);
 });
});
