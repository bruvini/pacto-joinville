import { describe, it, expect } from "vitest";
import { acessosCompetenciaPvh, pagamentoEfetivoLiberadoPvh } from "./acesso";
const comp = { portaria_estadual_numero: "2881/2026", portaria_estadual_data: "2026-08-24", portaria_estadual_url: "https://doe.sc.gov.br" };
const participantes = [
  { id: "a", valor_estadual: 1240000 },
  { id: "b", valor_estadual: 1775502.09 },
];
const alocacoes = participantes.map((p) => ({
  participante_id: p.id, valor_alocado: p.valor_estadual,
  pvh_empenhos: { numero_ne: "4083/2026", status: "ativo" },
}));
const acesso = (patch: any = {}) => acessosCompetenciaPvh({
  competencia: comp, participantes, alocacoes: [], concluidas: {}, reconferir: [], ...patch,
});

describe("liberação dinâmica das sete etapas PVH", () => {
  it("abre Etapas 1 e 3 ao criar a competência", () => {
    expect(acesso({ competencia: {}, participantes: [] })).toMatchObject({
      1: true, 2: false, 3: true, 4: false, 5: false, 6: false, 7: false,
    });
  });
  it("libera Etapa 2 só com os dados completos e válidos da Etapa 1", () => {
    expect(acesso()[2]).toBe(true);
    expect(acesso({ participantes: [{ id: "a", valor_estadual: 0 }] })[2]).toBe(false);
    expect(acesso({ competencia: { ...comp, portaria_estadual_url: "" } })[2]).toBe(false);
  });
  it("Etapa 4 exige NE emitida vinculada em cada instituição, sem exigir a conclusão da 3", () => {
    expect(acesso({ alocacoes })[4]).toBe(true);
    expect(acesso({ alocacoes: alocacoes.slice(0, 1) })[4]).toBe(false);
    expect(acesso({ alocacoes: [{ ...alocacoes[0], pvh_empenhos: { status: "ativo", numero_ne: "" } }, alocacoes[1]] })[4]).toBe(false);
  });
  it("reproduz outubro: NEs emitidas sem alocação ainda bloqueiam, após vincular liberam a 4 sem crédito FMS", () => {
    const competenciaSemFms = { ...comp, recurso_fms_valor: null, recurso_fms_data: null };
    expect(acesso({ competencia: competenciaSemFms, alocacoes: [] })[4]).toBe(false);
    expect(acesso({ competencia: competenciaSemFms, alocacoes })[4]).toBe(true);
    // A conclusão administrativa da etapa 4 continua validada pela RPC no banco.
    expect(acesso({ competencia: competenciaSemFms, alocacoes, concluidas: { "2": false } })[4]).toBe(true);
  });
  it("Etapa 5 permite programação antecipada, sem liberar comunicação", () => {
    expect(acesso({ alocacoes, concluidas: { 4: true } })).toMatchObject({ 5: true, 6: true });
    expect(acesso({ alocacoes, concluidas: { 4: true }, reconferir: [4] })).toMatchObject({ 5: true, 6: false });
    expect(acesso({ alocacoes, concluidas: {} })).toMatchObject({ 5: true, 6: false, 7: false });
  });
  it("Etapa 7 exige todas as anteriores concluídas e sem reconferência", () => {
    const todas = { 1: true, 2: true, 3: true, 4: true, 5: true, 6: true };
    expect(acesso({ alocacoes, concluidas: todas })[7]).toBe(true);
    expect(acesso({ alocacoes, concluidas: todas, reconferir: [2] })[7]).toBe(false);
  });
  it("mantém consulta histórica disponível quando a competência está encerrada", () => {
    expect(acesso({ competencia: { status: "encerrada" } })[7]).toBe(true);
    expect(acesso({ competencia: { status: "encerrada" } })[4]).toBe(true);
  });
});

describe("autorização de pagamento efetivo PVH", () => {
  const pronta = { ...comp, status: "ativa", recurso_fms_data: "2026-11-30",
    recurso_fms_valor: 3015502.09, recurso_fms_referencia: "123",
    recurso_fms_link: "https://sei.joinville.sc.gov.br/credito" };
  const concluidas = { "2": true, "3": true, "4": true };
  const efetivo = (patch: any = {}) => pagamentoEfetivoLiberadoPvh({
    competencia: pronta, participantes, concluidas, reconferir: [], ...patch,
  });
  it("libera efetivo somente com crédito conciliado e etapas 2, 3 e 4 válidas", () => {
    expect(efetivo()).toBe(true);
    expect(efetivo({ competencia: {...pronta, recurso_fms_data: null} })).toBe(false);
    expect(efetivo({ competencia: {...pronta, recurso_fms_valor: 100} })).toBe(false);
    expect(efetivo({ competencia: {...pronta, recurso_fms_link: ""} })).toBe(false);
    expect(efetivo({ concluidas: {"2": true, "3": true} })).toBe(false);
  });
  it("bloqueia efetivo em reconferência antecedente, mas permite reconferir a própria etapa 5", () => {
    for (const n of [2,3,4]) expect(efetivo({reconferir: [n]})).toBe(false);
    expect(efetivo({reconferir: [5]})).toBe(true);
    expect(efetivo({competencia: {...pronta, status: "encerrada"}})).toBe(false);
  });
});
