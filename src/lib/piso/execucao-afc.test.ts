import { describe,expect,it } from "vitest";
import { coberturaAfcP4,execucaoAfcDisponivel,valorAlvoP4 } from "./execucao-afc";
const ctx:any={comp:{manifestacao_financeira_afc:{situacao:"saldo_confirmado",id:"d"},portaria_conferencia:{bloqueio_financeiro:true},etapas_concluidas:{"5":true,"6":true}},parts:[{id:"h",valor_devido:10099.68}],conciliacaoAfc:{situacao:"confirmada",autorizacao_saldo_anterior:{id:"d"}},execucaoAfc:{integrada:true,vigente:true,disponibilidade_vigente:true,cobertura:{decisao_id:"d",autorizado:8000,reservado:8000,apurado:10099.68,saldo_nao_coberto:2099.68,municipal_vigente:true,etapa4_vigente:true,distribuicao:{h:{autorizado:8000,devido:10099.68,subempenhado:8000,pago:8000}}}}};
describe("P4 — cobertura excepcional",()=>{
 it("mantém P3 sem execução se a integração não estiver instalada",()=>{expect(execucaoAfcDisponivel({...ctx,execucaoAfc:null},6)).toBe(false);});
 it("rejeita estado desatualizado da informação",()=>{expect(coberturaAfcP4({...ctx,execucaoAfc:{...ctx.execucaoAfc,disponibilidade_vigente:false}})).toBeNull();});
 it("preserva apuração e aplica teto autorizado",()=>{expect(valorAlvoP4(ctx,"h")).toBe(8000);expect(ctx.parts[0].valor_devido).toBe(10099.68);expect(execucaoAfcDisponivel(ctx,7)).toBe(true);});
 it("não encerra nem anula cobertura parcial",()=>{expect(execucaoAfcDisponivel(ctx,9)).toBe(false);expect(execucaoAfcDisponivel(ctx,10)).toBe(false);});
 it("exige etapas anteriores vigentes",()=>{expect(execucaoAfcDisponivel({...ctx,comp:{...ctx.comp,etapas_reconferir:[6]}},7)).toBe(false);});
 it("não altera a execução regular",()=>{const regular={...ctx,comp:{}};expect(execucaoAfcDisponivel(regular,7)).toBe(true);expect(valorAlvoP4(regular,"h")).toBe(10099.68);});
});
