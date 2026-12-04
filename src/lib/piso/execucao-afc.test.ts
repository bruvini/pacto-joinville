import {describe,expect,it} from "vitest";
import {coberturaAfcP4,execucaoAfcDisponivel,valorAlvoP4} from "./execucao-afc";
const ctx:any={comp:{manifestacao_financeira_afc:{situacao:"saldo_confirmado",id:"d"},portaria_conferencia:{bloqueio_financeiro:true},etapas_concluidas:{"5":true,"6":true}},parts:[{id:"h",valor_devido:10099.68}],execucaoAfc:{integrada:true,vigente:true,disponibilidade_vigente:true,cobertura:{decisao_id:"d",autorizado:10099.68,reservado:null,apurado:10099.68,saldo_nao_coberto:0,municipal_vigente:true,credito_documentado:true,etapa4_vigente:true,distribuicao:{h:{autorizado:10099.68,devido:10099.68,subempenhado:10099.68,pago:8000}}}}};
describe("P4 — acompanhamento documental",()=>{
 it("mantém a trava sem integração instalada",()=>expect(execucaoAfcDisponivel({...ctx,execucaoAfc:null},6)).toBe(false));
 it("rejeita informação desatualizada",()=>expect(coberturaAfcP4({...ctx,execucaoAfc:{...ctx.execucaoAfc,disponibilidade_vigente:false}})).toBeNull());
 it("usa o devido integral sem reserva nem conta",()=>{expect(valorAlvoP4(ctx,"h")).toBe(10099.68);expect(ctx.execucaoAfc.cobertura.reservado).toBeNull();expect(execucaoAfcDisponivel(ctx,7)).toBe(true)});
 it.each(["sem_saldo","em_analise"])("bloqueia execução no estado %s",(situacao)=>expect(execucaoAfcDisponivel({...ctx,comp:{...ctx.comp,manifestacao_financeira_afc:{id:"d",situacao}}},7)).toBe(false));
 it("não substitui crédito novo por disponibilidade",()=>expect(execucaoAfcDisponivel({...ctx,execucaoAfc:{...ctx.execucaoAfc,cobertura:{...ctx.execucaoAfc.cobertura,credito_documentado:false}}},4)).toBe(false));
 it("exige etapas anteriores vigentes",()=>expect(execucaoAfcDisponivel({...ctx,comp:{...ctx.comp,etapas_reconferir:[6]}},7)).toBe(false));
 it("não altera execução regular",()=>{const regular={...ctx,comp:{}};expect(execucaoAfcDisponivel(regular,7)).toBe(true);expect(valorAlvoP4(regular,"h")).toBe(10099.68)});
});
