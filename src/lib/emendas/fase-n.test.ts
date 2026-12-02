import {describe,it,expect} from "vitest";
import {lerContextoNe,lerContextoCadeia,paginaHistorico,exportarHistoricoCompleto,type EventoN} from "./leitura-n";
const evento=(i:number)=>({id:String(i),ocorrido_em:"2026-12-01T10:00:00Z"} as EventoN);
const contexto={lan:{id:"l",emenda_id:"e",status:"emitido"},emenda:{id:"e"},resumo:{id:"e"},meses:[],competencias:[],etapas:[],assinaturas:[],notas:[],pareceres:[],documentosFluxo:[],assinaturasFluxo:[],conciliacoes:[],fechamentoNE:{lancamento_id:"l",ne_liquida:510000,compromissos_novos:510000,conciliada:false},fechamentoMeses:[],programado:0};
describe("Fase N: leitura e auditoria",()=>{
 it("preserva a projeção financeira e rejeita contexto cruzado",()=>{expect(lerContextoNe(contexto,"e","l").fechamentoNE?.ne_liquida).toBe(510000);expect(()=>lerContextoNe(contexto,"outra","l")).toThrow();});
 it("não converte ausência de projeção ou conciliação divergente em estado válido",()=>{expect(()=>lerContextoNe({...contexto,fechamentoNE:null},"e","l")).toThrow();expect(()=>lerContextoNe({...contexto,conciliacao:{id:"c"}},"e","l")).toThrow();});
 it("rejeita coleção truncada e resposta incompleta",()=>{expect(()=>lerContextoCadeia({aloc:[],sub:Array(5001).fill({}),docs:[],ass:[],pol:[]})).toThrow();expect(()=>lerContextoCadeia({})).toThrow();});
 it("cursor usa a última linha exibida, não a sentinela",()=>{const p=paginaHistorico(Array.from({length:101},(_,i)=>evento(i)));expect(p.items.length).toBe(100);expect(p.proximo?.id).toBe("99");});
 it("exporta toda a paginação, inclusive empates de timestamp",async()=>{const a=Array.from({length:205},(_,i)=>evento(i));const r=await exportarHistoricoCompleto(async c=>paginaHistorico(a.slice(c?Number(c.id)+1:0,(c?Number(c.id)+1:0)+101)));expect(r).toEqual(a);});
 it("interrompe exportação em caso de página duplicada",async()=>{const a=Array.from({length:101},(_,i)=>evento(i));await expect(exportarHistoricoCompleto(async()=>paginaHistorico(a))).rejects.toThrow("duplicada");});
});
