import {describe,it,expect} from "vitest";
import {contaAfcCanonica,validarDistribuicaoAfc} from "./autorizacao-afc";
const parts=[{id:"a",valor_devido:10099.68},{id:"b",valor_devido:0},{id:"c",valor_devido:null,sem_elegiveis:true}];
describe("autorização de cobertura AFC",()=>{
 it("aceita distribuição parcial explícita e zero informado",()=>expect(validarDistribuicaoAfc(parts,{a:"6000.12",b:"0"},6000.12)).toEqual({a:6000.12,b:0}));
 it("não infere zeros nem aceita instituição estranha",()=>{expect(validarDistribuicaoAfc(parts,{a:"6000.12"},6000.12)).toBeNull();expect(validarDistribuicaoAfc(parts,{a:"6000.12",b:"0",c:"0"},6000.12)).toBeNull();});
 it("rejeita excesso, divergência e valor desconhecido",()=>{expect(validarDistribuicaoAfc(parts,{a:"11000",b:"0"},11000)).toBeNull();expect(validarDistribuicaoAfc(parts,{a:"6000",b:"0"},6001)).toBeNull();expect(validarDistribuicaoAfc([{id:"a",valor_devido:null}],{a:"1"},1)).toBeNull();});
 it("identifica formato canônico sem aliases de zeros",()=>{expect(contaAfcCanonica("001/1234/12345-X")).toBe(true);expect(contaAfcCanonica("001/01234/12345-X")).toBe(false);expect(contaAfcCanonica("Conta AFC")).toBe(false);});
});
