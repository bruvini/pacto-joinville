import {describe,it,expect} from "vitest";
import {indicadoresCentral,pendenciasCentral,recortarCentral,intervalosCentral,validarAlvoCentral,csvCentralPendencias,type FontesCentral,type CadastroCentral} from "./central-operacional";
import {gruposSolicitacaoCompletos,assinaturaNeCompleta} from "./assinaturas-formalizacao";
import type {Tables} from "@/integrations/supabase/types";
const ids={e:"10000000-0000-0000-0000-000000000001",l:"20000000-0000-0000-0000-000000000001",s:"30000000-0000-0000-0000-000000000001",n:"40000000-0000-0000-0000-000000000001",c:"50000000-0000-0000-0000-000000000001",d:"60000000-0000-0000-0000-000000000001"};
const cad=(extra:Partial<CadastroCentral>={}):CadastroCentral=>({id:ids.e,numero:"EM-01",situacao:"ativa",prestador_id:"p",...extra} as CadastroCentral);
const resumo=(extra:Partial<Tables<"emendas_resumo">>={})=>({id:ids.e,valor_autorizado_vigente:510000,valor_empenhado:510000,valor_reservado:0,...extra} as Tables<"emendas_resumo">);
const ne=(extra:Partial<Tables<"emenda_f_ne_painel">>={})=>({emenda_id:ids.e,lancamento_id:ids.l,solicitacao_id:ids.n,numero_ne:"123",exercicio_ne:2026,status_ne:"emitida",modelo_financeiro:"novo_subempenho",valor_ne_emitida:510000,ne_liquida:510000,compromissos_novos:510000,subempenhos_confirmados_valor:0,distribuido_competencias:510000,pago_liquido_novo:0,pago_legado:0,liberacoes_legadas:0,saldo_disponivel_anular:0,saldo_a_anular_fechamento:0,conciliada:false,...extra} as Tables<"emenda_f_ne_painel">);
const sub=(extra:Partial<Tables<"emenda_subempenhos">>={})=>({id:ids.s,emenda_id:ids.e,lancamento_id:ids.l,solicitacao_id:ids.n,competencia_id:ids.c,sequencia:1,status:"rascunho",valor_solicitado:510000,...extra} as Tables<"emenda_subempenhos">);
const doc=(extra:Partial<Tables<"emenda_subempenho_documentos_painel">>={})=>({id:ids.d,emenda_id:ids.e,subempenho_id:ids.s,tipo:"solicitacao_liquidacao",status_documental:"aguardando_assinaturas",grupos_pendentes:["Comissão"],...extra} as Tables<"emenda_subempenho_documentos_painel">);
const base=():FontesCentral=>({lancamentos:[{id:ids.l,emenda_id:ids.e,solicitacao_id:ids.n,status:"emitido",competencia_inicial:"2026-12-01",excluido_em:null} as Tables<"emenda_lancamentos">],nes:[ne()],subempenhos:[sub()],pagamentos:[],parcelas:[],documentos:[],competencias:[],solicitacoes:[{id:ids.n,emenda_id:ids.e,numero_ne:"123",status:"emitida",data_solicitacao:"2026-11-01",data_emissao:"2026-11-10"} as Tables<"emenda_solicitacoes">],etapas:[],pareceres:[],assinaturas:[],fluxos:[{id:"doc-ne",lancamento_id:ids.l,contexto:"ne",reaberto_em:null,enviado_em:null,anulacao_id:null}],assinaturasFluxo:[{id:"a",documento_id:"doc-ne",papel:"sefaz"},{id:"b",documento_id:"doc-ne",papel:"secretaria"}],matrizes:[],institucionalAtiva:true});
describe("Fase M: indicadores da central",()=>{
 it("reconcilia a fotografia I/L sem confundir compromisso com pagamento ou reserva de solicitação",()=>{
  const m=indicadoresCentral(base(),[cad()],[resumo()]);
  expect(m).toMatchObject({autoriz:510000,empenhado:510000,compromisso:510000,efetivo:0,pagoNovo:0,pagoTotal:0,disponivel:0,reservado:0,residual:0,percentual:0,divergencia:false});
 });
 it("segrega conflito e não soma duas representações do mesmo ato",()=>{
  const f=base();f.nes=[ne({modelo_financeiro:"conflito_entre_modelos",pago_legado:10,pago_liquido_novo:10})];
  expect(indicadoresCentral(f,[cad()],[resumo()])).toMatchObject({conflitos:1,pagoTotal:null,percentual:null,disponivel:null});
  expect(pendenciasCentral(f,[cad()]).map(x=>x.tipo)).toEqual(["integridade"]);
 });
 it("não converte ausência de resumo/NE em zero",()=>{
  const f=base();f.nes=[];
  const m=indicadoresCentral(f,[cad()],[]);
  expect(m.autoriz).toBeNull();expect(m.empenhado).toBeNull();expect(m.pagoTotal).toBeNull();expect(m.percentual).toBeNull();
 });
 it("separa legado sem rotulá-lo como subempenho",()=>{
  const f=base();f.nes=[ne({modelo_financeiro:"modelo_legado",compromissos_novos:0,liberacoes_legadas:100,pago_legado:80})];
  expect(indicadoresCentral(f,[cad()],[resumo()])).toMatchObject({efetivo:0,liberadoLegado:100,pagoLegado:80,pagoNovo:0,pagoTotal:80});
 });
 it("conta apenas a conciliação vigente",()=>{
  const f=base();f.nes=[ne({conciliada:true,status_ne:"encerrada"})];
  expect(indicadoresCentral(f,[cad()],[resumo()]).conciliadas).toBe(1);
  expect(pendenciasCentral(f,[cad()])).toHaveLength(0);
  f.nes=[ne({conciliada:false,status_ne:"emitida"})];expect(indicadoresCentral(f,[cad()],[resumo()]).conciliadas).toBe(0);
 });
 it("recorte combinado exclui todas as fontes de outra emenda",()=>{
  const f=base();expect(recortarCentral(f,new Set())).toEqual({lancamentos:[],nes:[],subempenhos:[],pagamentos:[],parcelas:[],documentos:[],competencias:[],solicitacoes:[],etapas:[],pareceres:[],assinaturas:[],fluxos:[],assinaturasFluxo:[],matrizes:[],institucionalAtiva:true});
  expect(recortarCentral(f,new Set([ids.e])).nes).toHaveLength(1);
 });
});
describe("Fase M: pendências derivadas e atalhos",()=>{
 it("gera a próxima etapa sem duplicar alertas do mesmo subempenho",()=>{
  const f=base();let p=pendenciasCentral(f,[cad()]);expect(p).toHaveLength(1);expect(p[0]).toMatchObject({tipo:"documento",alvo:{subempenho:ids.s,competencia:ids.c,etapa:"solicitacao_liquidacao"}});
  f.documentos=[doc()];p=pendenciasCentral(f,[cad()]);expect(p[0].tipo).toBe("assinaturas");
  expect(p[0].id).toContain(ids.s);
 });
 it("matriz ausente encaminha para homologação antes da criação documental",()=>{
  const f=base();f.institucionalAtiva=false;
  expect(pendenciasCentral(f,[cad()]).map(x=>x.tipo)).toEqual(["matriz"]);
  f.matrizes=[{id:"m",emenda_id:ids.e,tipo:"solicitacao_liquidacao",ativa:true}];
  expect(pendenciasCentral(f,[cad()])[0].tipo).toBe("documento");
 });
 it("não presume zero de pagamento bruto ou programação sem projeção de um subempenho",()=>{
  const m=indicadoresCentral(base(),[cad()],[resumo()]);expect(m.programado).toBeNull();expect(m.pagoBruto).toBeNull();
 });
 it("reconferência bloqueia outras ações da NE",()=>{
  const f=base();f.documentos=[doc({reconferencia_pendente:true})];f.subempenhos=[sub({status:"subempenhado"})];
  const p=pendenciasCentral(f,[cad()]);expect(p.map(x=>x.tipo)).toEqual(["reconferencia"]);expect(p[0].prioridade).toBe("critico");
 });
 it("após conclusão das assinaturas, indica encaminhamento e depois conclusão",()=>{
  const f=base();f.subempenhos=[sub({status:"solicitado"})];f.documentos=[doc({tipo:"movimento_liquidacao",grupos_pendentes:[],exige_encaminhamento:true,encaminhamento_id:null})];
  expect(pendenciasCentral(f,[cad()])[0].tipo).toBe("encaminhamento");
  f.documentos[0].encaminhamento_id="ok";expect(pendenciasCentral(f,[cad()])[0].tipo).toBe("conclusao_documental");
 });
 it("usa alternativas das matrizes em vez de exigir ambos os cargos",()=>{
  expect(gruposSolicitacaoCompletos(["orcamentos","fiscal","gerencia_acp_coord","diretor_servicos","diretoria_financeira_secretaria"].map(papel=>({papel})))).toBe(5);
  expect(assinaturaNeCompleta([{papel:"sefaz"},{papel:"secretaria"}])).toBe(true);
  expect(assinaturaNeCompleta([{papel:"financeira"},{papel:"secretaria"}])).toBe(false);
 });
 it("descarta alvo não válido e valida UUIDs e etapa permitida",()=>{
  expect(validarAlvoCentral({secao:"javascript:",subempenho:"foo",etapa:"<script>"})).toEqual({});
  expect(validarAlvoCentral({secao:"competencias-subempenhos",subempenho:ids.s,etapa:"pagamento"})).toEqual({secao:"competencias-subempenhos",subempenho:ids.s,etapa:"pagamento"});
 });
 it("não inventa prazo e neutraliza fórmulas na exportação",()=>{
  const f=base(),c=cad({numero:"=CMD()"});
  const p=pendenciasCentral(f,[c]);expect(p[0].prazo).toBeNull();
  expect(csvCentralPendencias(p,[c],new Map([["p","@instituicao"]]))).toContain("'=CMD()");
  expect(csvCentralPendencias([],[],new Map())).not.toContain(ids.s);
 });
 it("exclui intervalos negativos e registra o tamanho da amostra",()=>{
  const f=base();expect(intervalosCentral(f)[0]).toMatchObject({n:1,media:9,excluidos:0});
  f.solicitacoes[0].data_emissao="2026-10-01";expect(intervalosCentral(f)[0]).toMatchObject({n:0,media:null,excluidos:1});
 });
});