import { describe,it,expect } from "vitest";
import { precisaDisponibilidadePiso,situacaoDisponibilidadePiso,ausenciaConferidaPiso,travaExcepcionalPiso,camposPublicacao } from "./conferencia-federal";
const pdf={id:"pdf",categoria:"portaria_gm",sha256:"a".repeat(64),enviado_em:"2026-12-04"};
const c:any={tipo_parcela:"mensal",portaria_gm_numero:"12.600",portaria_gm_data_ato:"2026-12-02",portaria_gm_data_publicacao:"2026-12-03",portaria_gm_url_dou:"https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=03/12/2026",valor_apurado_investsus:10099.68};
c.portaria_conferencia={situacao:"nao_relacionado",bloqueio_financeiro:true,arquivo_id:pdf.id,sha256:pdf.sha256,conferido_por:"u",conferido_em:"2026-12-04",publicacao:Object.fromEntries(camposPublicacao.map(k=>[k,c[k]??null]))};
describe("conferência excepcional",()=>{
 it("permite ausência expressamente conferida sem converter nulos",()=>{expect(ausenciaConferidaPiso(c,[pdf])).toBe(true);expect(travaExcepcionalPiso(c)).toBe(true);});
 it("não presume ausência por extração",()=>expect(ausenciaConferidaPiso({...c,portaria_conferencia:null},[pdf])).toBe(false));
 it("rejeita PDF substituído ou ausente",()=>{expect(ausenciaConferidaPiso(c,[])).toBe(false);expect(ausenciaConferidaPiso(c,[pdf,{...pdf,id:"novo",enviado_em:"2026-12-05"}])).toBe(false);});
 it("rejeita metadados alterados e valores oficiais inclusive zero",()=>{expect(ausenciaConferidaPiso({...c,portaria_gm_numero:"outro"},[pdf])).toBe(false);expect(ausenciaConferidaPiso({...c,valor_homologado:0},[pdf])).toBe(false);});
 it("retificação não libera trava financeira",()=>expect(travaExcepcionalPiso({...c,portaria_conferencia:{...c.portaria_conferencia,situacao:"pendente"}})).toBe(true));
});

it("exige registro documental se o repasse não cobre a apuração ou município está ausente",()=>{expect(precisaDisponibilidadePiso(c)).toBe(true);expect(precisaDisponibilidadePiso({tipo_parcela:"mensal",valor_apurado_investsus:100,valor_transferido:0})).toBe(true);expect(precisaDisponibilidadePiso({tipo_parcela:"mensal",valor_apurado_investsus:100,valor_transferido:100})).toBe(false);expect(precisaDisponibilidadePiso({tipo_parcela:"decimo_terceiro",valor_apurado_investsus:100,valor_transferido:0})).toBe(false);});
it("não trata falta de informação ou registro antigo como confirmação",()=>{const d={manifestacao_financeira_afc:{modo:"acompanhamento_documental",situacao:"saldo_confirmado"}};expect(situacaoDisponibilidadePiso(d,false)).toBeNull();expect(situacaoDisponibilidadePiso(d,true)).toBe("saldo_confirmado");expect(situacaoDisponibilidadePiso({manifestacao_financeira_afc:{situacao:"saldo_em_avaliacao"}},true)).toBeNull();});

it("preserva competências regulares cuja etapa 2 já foi concluída antes do fluxo novo",()=>{const legada={tipo_parcela:"mensal",valor_apurado_investsus:100,valor_transferido:80,etapas_concluidas:{"2":true}};expect(precisaDisponibilidadePiso(legada)).toBe(false);expect(precisaDisponibilidadePiso({...legada,etapas_reconferir:[2]})).toBe(true);});
