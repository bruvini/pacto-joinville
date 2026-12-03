import {lerContextoNe,paginaHistorico,exportarHistoricoCompleto,type CursorN} from "@/lib/emendas/leitura-n";
import {carregarPaginasCentral} from "@/hooks/useCentralOperacionalEmendas";
import {validarAlvoCentral} from "@/lib/emendas/central-operacional";
import {ReaberturaNeEmenda} from "@/components/emendas/ReaberturaNeEmenda";
import {createFileRoute,Link} from "@tanstack/react-router";
import {useInfiniteQuery,useQuery,useQueryClient} from "@tanstack/react-query";
import {ArrowLeft,History,Landmark,LockKeyhole,CheckCircle2} from "lucide-react";
import {Dialog,DialogContent,DialogHeader,DialogTitle,DialogDescription} from "@/components/ui/dialog";
import {useEffect,useState} from "react";
import {supabase} from "@/integrations/supabase/client";
import {useAuth,hasRole} from "@/hooks/useAuth";
import {invalidarEmendas} from "@/hooks/useEmendas";
import {EtapasLancamento} from "@/components/emendas/EtapasLancamento";
import {ConsultaLegadoEmenda} from "@/components/emendas/ConsultaLegadoEmenda";
import {PainelDistribuicaoNeEmenda} from "@/components/emendas/PainelDistribuicaoNeEmenda";
import {FluxoSubempenhosEmenda} from "@/components/emendas/FluxoSubempenhosEmenda";
import {FluxoAnulacaoEmenda} from "@/components/emendas/FluxoAnulacaoEmenda";
import {PainelResumoNeEmenda} from "@/components/emendas/PainelResumoNeEmenda";
import {assinaturasFluxoCompletas} from "@/components/emendas/FluxoAssinaturasEmenda";
import {exibirCompetenciaISO} from "@/lib/emendas/competencias";
import {csvExcelSeguro} from "@/lib/emendas/gerencial";
import {brl} from "@/lib/format";
import {Badge} from "@/components/ui/badge";
import {Button} from "@/components/ui/button";
export const Route=createFileRoute("/_authenticated/emendas/$id_/lancamentos/$lancamentoId")({
 head:()=>({meta:[{title:"Lançamento de Emenda | PACTO Joinville"}]}),
 validateSearch:validarAlvoCentral,
 component:PaginaLancamento,
});
function PaginaLancamento(){
 const {id,lancamentoId}=Route.useParams();
 const alvo=Route.useSearch();
 const {roles}=useAuth();const podeEditar=hasRole(roles,"acp")||hasRole(roles,"admin");
  const podeAdministrar=hasRole(roles,"admin");
 const [historicoAberto,setHistoricoAberto]=useState(false);
 const [limitesAbertos,setLimitesAbertos]=useState(alvo.secao==="distribuicao-ne");
 const [filtroHistorico,setFiltroHistorico]=useState("todos");
 const [escopoHistorico,setEscopoHistorico]=useState<"ne"|"emenda">("ne");
 const [exportando,setExportando]=useState(false);
 const [erroExportacao,setErroExportacao]=useState("");
 const [legadoAberto,setLegadoAberto]=useState(false);
 const [formalAberta,setFormalAberta]=useState(alvo.secao==="formalizacao-ne");
 const qc=useQueryClient();
 const q=useQuery({
  queryKey:["emendas","pagina-lancamento",lancamentoId,id],
  queryFn:async()=>{
   const res=await supabase.rpc("emenda_n_lancamento_v2",{p_emenda:id,p_lancamento:lancamentoId});
   if(res.error)throw res.error;
   return lerContextoNe(res.data,id,lancamentoId);
  },
  refetchOnWindowFocus:"always",staleTime:0,
 });
 const legado=useQuery({queryKey:["emendas","legado-ne",lancamentoId,id],enabled:legadoAberto&&!!q.data,
  queryFn:async()=>{
   const [documentos,liberacoes,pagamentos]=await Promise.all([
    carregarPaginasCentral((a,b)=>supabase.from("emenda_fluxo_documentos").select("*").eq("lancamento_id",lancamentoId).eq("emenda_id",id).or("contexto.like.lib:*,contexto.like.pag:*").order("id").range(a,b)),
    carregarPaginasCentral((a,b)=>supabase.from("emenda_liberacoes").select("*").eq("lancamento_id",lancamentoId).eq("emenda_id",id).order("id").range(a,b)),
    carregarPaginasCentral((a,b)=>supabase.from("emenda_blocos_pagamento").select("*").eq("lancamento_id",lancamentoId).eq("emenda_id",id).order("id").range(a,b)),
   ]);return {documentos,liberacoes,pagamentos};
  }});
 const carregarHistorico=async(cursor:CursorN)=>{
  const res=await supabase.rpc("emenda_n_historico_paginado",{p_emenda:id,p_lancamento:(escopoHistorico==="ne"?lancamentoId:null) as string,p_antes_em:(cursor?.em??null) as string,p_antes_id:(cursor?.id??null) as string,p_limite:101});
  if(res.error)throw res.error;
  return paginaHistorico(res.data??[]);
 };
 const hist=useInfiniteQuery({queryKey:["emendas","historico-ne",id,lancamentoId,escopoHistorico],enabled:historicoAberto&&!!q.data,initialPageParam:null as CursorN,queryFn:({pageParam})=>carregarHistorico(pageParam),getNextPageParam:p=>p.proximo??undefined});
 const refresh=async()=>{await invalidarEmendas(qc);};
 const lan=q.data?.lan,emenda=q.data?.emenda;
 const nota=q.data?.notas.find(n=>n.id===lan?.solicitacao_id);
 const documentoNE=q.data?.documentosFluxo.find(d=>d.contexto==="ne");
 const neAssinada=!!nota?.numero_ne&&!!documentoNE&&!documentoNE.reaberto_em&&assinaturasFluxoCompletas("ne",
  (q.data?.assinaturasFluxo??[]).filter(a=>a.documento_id===documentoNE.id));
 const neFormalizada=lan?.status==="emitido"&&neAssinada;
 useEffect(()=>{if(!q.data||!alvo.secao||alvo.subempenho&&alvo.secao==="competencias-subempenhos")return;
  if(alvo.secao==="distribuicao-ne")setLimitesAbertos(true);
  if(alvo.secao==="formalizacao-ne")setFormalAberta(true);
  const frame=requestAnimationFrame(()=>{const id=alvo.secao==="fechamento-ne"&&alvo.competencia?"fechamento-competencia-"+alvo.competencia:alvo.secao!;(document.getElementById(id)??document.getElementById(alvo.secao!))?.scrollIntoView({block:"start"});});return ()=>cancelAnimationFrame(frame);
 },[q.data,alvo.secao,alvo.subempenho,alvo.competencia]);
 const map=new Map((q.data?.competencias??[]).map(c=>[c.id,c.competencia]));
 const logs=hist.data?.pages.flatMap(p=>p.items)??[];
 const autores=useQuery({
  queryKey:["emendas","autores-historico",id,logs.map(h=>h.usuario_id).filter(Boolean).sort().join(",")],
  enabled:historicoAberto&&logs.some(h=>h.usuario_id),
  queryFn:async()=>{
   const idsUsuarios=[...new Set(logs.map(h=>h.usuario_id).filter((v):v is string=>!!v))];
   const r=await supabase.from("profiles").select("id,nome").in("id",idsUsuarios);
   if(r.error)throw r.error;
   return new Map((r.data??[]).map(p=>[p.id,p.nome]));
  },staleTime:300000,
 });
 const detalhar=(h:(typeof logs)[number])=>{
  const fonte=h.acao==="DELETE"?h.anterior:h.novo;
  if(!fonte||typeof fonte!=="object"||Array.isArray(fonte))return "";
  const campos=["etapa","papel","nome_signatario","cargo_signatario","desfecho",
    "status","numero_sei","numero_ne","tipo","evento","grupo","versao","sequencia",
     "valor_solicitado","valor_subempenhado","valor_programado","valor_pago","valor_pago_liquido_snapshot",
     "valor_alocado","valor","motivo","parcela_convenio","dotacao","fonte"];
  return campos.filter(c=>fonte[c]!==undefined&&fonte[c]!==null&&String(fonte[c]).length>0)
   .slice(0,4).map(c=>c.replaceAll("_"," ")+": "+String(fonte[c]).slice(0,115)).join(" · ");
 };
 const tabelasFinanceiras=["emenda_liberacoes","emenda_blocos_pagamento","emenda_anulacoes",
  "emenda_conciliacoes_ne","emenda_encerramentos_sem_execucao","emenda_solicitacoes",
   "emenda_subempenhos","emenda_ne_competencias",
    "emenda_subempenho_documentos","emenda_subempenho_assinaturas",
    "emenda_subempenho_encaminhamentos","emenda_subempenho_conclusoes",
    "emenda_fluxo_documentos","emenda_fluxo_assinaturas",
    "emenda_pagamento_parcelas","emenda_pagamento_programacoes",
    "emenda_pagamento_comprovantes","emenda_pagamento_ajustes",
    "emenda_pagamento_retificacoes","emenda_pagamento_conciliacoes"];
 const labelsHistorico:Record<string,string>={
  emenda_lancamentos:"Cadastro e andamento",emenda_lancamento_meses:"Parcelas previstas",
  emenda_etapas_documentais:"Etapa documental",emenda_assinaturas_conferidas:"Conferência de assinatura",
  emenda_pareceres_financeiros:"Parecer financeiro",emenda_envios_sefaz:"Envio à SEFAZ",
  emenda_fluxo_documentos:"Etapa do fluxo documental",emenda_fluxo_assinaturas:"Conferência de assinatura",
  emenda_solicitacoes:"Solicitação / NE",emenda_comprovantes:"Documento comprobatório",
  emenda_liberacoes:"Liberação de recurso",emenda_blocos_pagamento:"Bloco de pagamento",
  emenda_anulacoes:"Anulação residual",emenda_conciliacoes_ne:"Conciliação da NE",
  emenda_encerramentos_sem_execucao:"Encerramento sem execução",
   emenda_ne_competencias:"Distribuição da NE",
   emenda_subempenhos:"Solicitação / Subempenho",
   emenda_subempenho_matrizes:"Matriz de assinaturas homologada",
   emenda_subempenho_documentos:"Documento da cadeia de subempenho",
   emenda_subempenho_assinaturas:"Assinatura conferida do subempenho",
   emenda_subempenho_encaminhamentos:"Encaminhamento à SEFAZ",
   emenda_subempenho_conclusoes:"Conclusão da subetapa",
    emenda_pagamento_parcelas:"Parcela do subempenho",
    emenda_pagamento_programacoes:"Programação / Reprogramação",
    emenda_pagamento_comprovantes:"Comprovante de pagamento",
    emenda_pagamento_ajustes:"Devolução / Estorno",
    emenda_pagamento_retificacoes:"Retificação documental",
    emenda_pagamento_conciliacoes:"Conciliação / Reabertura",
 };
 const logsFiltrados=logs.filter(h=>filtroHistorico==="todos"||
  (filtroHistorico==="financeiro"?tabelasFinanceiras.includes(h.tabela):
   !tabelasFinanceiras.includes(h.tabela)));
 const logsFinanceiros=logs.filter(h=>tabelasFinanceiras.includes(h.tabela));
 const evidencia=(h:(typeof logs)[number])=>{
  const extrair=(v:unknown)=>{
   if(!v||typeof v!=="object"||Array.isArray(v))return null;
   const d=v as Record<string,unknown>;
   const json=d.dados&&typeof d.dados==="object"&&!Array.isArray(d.dados)?
    d.dados as Record<string,unknown>:null;
   for(const obj of [d,json]){
    if(!obj)continue;
    for(const par of [["numero_sei","link_sei"],["aviso_numero","aviso_link"],
     ["pagamento_numero","pagamento_link"],["programacao_numero","programacao_link"]]){
     const link=obj[par[1]],numero=obj[par[0]];
     if(typeof link==="string"&&/^https:\/\/\S+$/i.test(link))
      return {numero:typeof numero==="string"?numero:"Documento SEI",link};
    }
   }
   return null;
  };
  return extrair(h.novo)??extrair(h.anterior);
 };
 const exportarLinhaTempo=async()=>{
  setExportando(true);setErroExportacao("");
  try{const completos=await exportarHistoricoCompleto(carregarHistorico);
  const conteudo=csvExcelSeguro(
   ["Data e hora","Tipo de evento","Ação","Responsável ID","Registro ID","Detalhes","Documento SEI","Link SEI"],
   completos.filter(h=>filtroHistorico==="todos"||(filtroHistorico==="financeiro"?tabelasFinanceiras.includes(h.tabela):!tabelasFinanceiras.includes(h.tabela))).map(h=>[h.ocorrido_em,labelsHistorico[h.tabela]??h.tabela,h.acao,
    h.usuario_id,h.registro_id,detalhar(h),evidencia(h)?.numero,evidencia(h)?.link])
  );
  const blob=new Blob([conteudo],{type:"text/csv;charset=utf-8"});
  const url=URL.createObjectURL(blob);const a=document.createElement("a");
  a.href=url;a.download="emenda-"+String(emenda?.numero??"sem-numero").replace(/[^0-9A-Za-z_-]/g,"-")+"-timeline-ne.csv";
  document.body.appendChild(a);a.click();a.remove();
  window.setTimeout(()=>URL.revokeObjectURL(url),1000);
  }catch(e){setErroExportacao(e instanceof Error?e.message:String(e));}finally{setExportando(false);}
 };
 if(q.isPending)return <div className="p-6 text-sm text-muted-foreground">Carregando lançamento...</div>;
 if(q.error)return <div role="alert" className="rounded-lg border border-destructive p-4 text-sm text-destructive">
  Não foi possível carregar a gestão do lançamento. Verifique se as migrations das Fases A–F foram aplicadas no banco: {String(q.error?.message)}</div>;
 if(!lan||!emenda||lan.excluido_em)return <p className="p-5">Lançamento indisponível ou excluído.</p>;
 return <div className="space-y-4">
  <Link to="/emendas/$id" params={{id}} className="inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-primary">
   <ArrowLeft className="h-4 w-4"/>Voltar à emenda {emenda.numero}</Link>
  <div className="flex flex-wrap items-start justify-between gap-2">
   <div><h1 className="flex items-center gap-2 text-xl font-bold text-primary">
    <Landmark className="h-5 w-5"/>{nota?.numero_ne?"NE "+nota.numero_ne:"Lançamento em preparação"}</h1>
    <p className="text-sm text-muted-foreground">
     Emenda {emenda.numero} · {lan.periodicidade} · parcela inicial {lan.parcela_inicial}</p>
   </div>
   <div className="flex flex-wrap items-center gap-2">
    <Button size="sm" variant="outline" onClick={()=>setHistoricoAberto(true)}>
     <History className="mr-2 h-4 w-4"/>Linha do tempo
    </Button>
    <Badge variant="secondary">{q.data.conciliacao?"Conciliado e encerrado":lan.status==="rascunho"?"Em preparação":lan.status==="formalizado"?"Aguardando NE":"NE registrada"}</Badge>
   </div>
  </div>
  <PainelResumoNeEmenda lancamentoId={lan.id} ne={q.data.fechamentoNE}
   solicitacao={nota} resumo={q.data?.resumo}
   competencias={q.data.fechamentoMeses} periodicidade={lan.periodicidade} programado={q.data.programado}/>
  <details id="formalizacao-ne" className="scroll-mt-24 rounded-lg border"
   open={!nota?.numero_ne||formalAberta} onToggle={e=>setFormalAberta(e.currentTarget.open)}>
   <summary className="cursor-pointer px-4 py-3 text-sm font-semibold">
    Formalização, assinatura e registro da Nota de Empenho
   </summary>
   {(!nota?.numero_ne||formalAberta)&&<div className="border-t p-3">
    <EtapasLancamento lancamento={lan} etapas={q.data.etapas}
     assinaturas={q.data.assinaturas} nota={nota} pareceres={q.data.pareceres}
     envio={q.data.envio} saldoDisponivel={Number(q.data?.resumo?.saldo_disponivel??0)}
     podeEditar={podeEditar&&!q.data.conciliacao} onAtualizar={refresh}
     documentosFluxo={q.data.documentosFluxo} assinaturasFluxo={q.data.assinaturasFluxo}/>
   </div>}
  </details>
  <section id="competencias-subempenhos" className="scroll-mt-24">
   {nota?.numero_ne&&<FluxoSubempenhosEmenda
    emendaId={id} lancamentoId={lan.id} numeroNe={nota.numero_ne} ne={q.data.fechamentoNE}
    competenciasFinanceiras={q.data.fechamentoMeses} alvo={alvo}
    podeEditar={podeEditar&&!q.data.conciliacao}
    podeAdministrar={podeAdministrar} onAtualizar={refresh}
    onAbrirLimites={()=>{
     setLimitesAbertos(true);
     window.setTimeout(()=>document.getElementById("distribuicao-ne")
      ?.scrollIntoView({behavior:"smooth",block:"start"}),0);
    }}/>}
  </section>
  {nota?.numero_ne&&<details id="distribuicao-ne" className="scroll-mt-24 rounded-lg border"
   open={limitesAbertos} onToggle={e=>setLimitesAbertos(e.currentTarget.open)}>
   <summary className="cursor-pointer px-4 py-3 text-xs font-semibold">
    Configurações avançadas · limite da NE por competência
   </summary>
   {limitesAbertos&&<div className="border-t p-3">
    <p className="mb-3 text-xs text-muted-foreground">
     Controle interno facultativo quando a Fase I estiver ativa. Reservas existentes continuam
     protegidas; não há rateio automático nem etapa adicional do e-Pública.
    </p>
    <PainelDistribuicaoNeEmenda emendaId={id} lancamentoId={lan.id}
     notaId={nota.id} meses={q.data.meses} competencias={map}
     fechamento={q.data.fechamentoNE} competenciasFinanceiras={q.data.fechamentoMeses}
     podeEditar={podeEditar&&!q.data.conciliacao} onAtualizar={refresh}/>
   </div>}
  </details>}
  <section id="fechamento-ne" className="scroll-mt-24">
  {neFormalizada&&<FluxoAnulacaoEmenda lancamentoId={lan.id}
    documentos={q.data.documentosFluxo} assinaturas={q.data.assinaturasFluxo}
    conciliacao={q.data.conciliacao} ne={q.data.fechamentoNE}
    competencias={q.data.fechamentoMeses}
    podeEditar={podeEditar&&!q.data.conciliacao}
    onAbrirLimites={()=>{setLimitesAbertos(true);window.setTimeout(()=>document.getElementById("distribuicao-ne")?.scrollIntoView({behavior:"smooth",block:"start"}),0);}}
    onAtualizar={refresh}/>}
  </section>
  {neFormalizada&&<ReaberturaNeEmenda lancamentoId={lan.id} conciliacoes={q.data.conciliacoes} vigente={q.data.conciliacao} podeAdministrar={podeAdministrar} onAtualizar={refresh}/>}
  <details className="rounded border" open={legadoAberto} onToggle={e=>setLegadoAberto(e.currentTarget.open)}><summary className="cursor-pointer p-3 text-xs font-medium">Consultar registros legados</summary>{legadoAberto&&<div className="p-3">{legado.isPending?<p>Consultando registros...</p>:legado.error?<p role="alert">{legado.error.message}</p>:legado.data&&<><ConsultaLegadoEmenda {...legado.data}/>{!legado.data.documentos.length&&!legado.data.liberacoes.length&&!legado.data.pagamentos.length&&<p className="text-xs">Nenhum registro legado encontrado.</p>}</>}</div>}</details>
  <Dialog open={historicoAberto} onOpenChange={setHistoricoAberto}>
   <DialogContent className="flex max-h-[90vh] w-[min(95vw,850px)] max-w-4xl flex-col overflow-hidden">
    <DialogHeader><DialogTitle className="flex items-center gap-2">
     <History className="h-5 w-5"/>Linha do tempo do lançamento
    </DialogTitle><DialogDescription>
     Histórico cronológico de operações, decisões, conferências e movimentações do lançamento.
     Retiradas e correções permanecem registradas como eventos de auditoria.
    </DialogDescription></DialogHeader>
    <div className="flex flex-wrap items-center justify-between gap-2 border-b pb-3">
     <span className="text-xs text-muted-foreground">
      {logs.length} eventos carregados {hist.hasNextPage?"· há registros anteriores":""}
     </span>
     <select aria-label="Escopo do histórico" className="h-9 rounded border px-2 text-xs" value={escopoHistorico} disabled={exportando} onChange={e=>setEscopoHistorico(e.target.value==="emenda"?"emenda":"ne")}><option value="ne">Vínculos da NE</option><option value="emenda">Toda a emenda</option></select>
     <select className="h-9 rounded-md border bg-background px-3 text-xs"
      value={filtroHistorico} onChange={e=>setFiltroHistorico(e.target.value)}
      aria-label="Filtrar linha do tempo">
      <option value="todos">Todos</option>
      <option value="documental">Documentais</option>
      <option value="financeiro">Financeiros</option>
     </select>
     <Button size="sm" variant="outline" disabled={exportando||hist.isPending||!!hist.error}
      onClick={exportarLinhaTempo}>{exportando?"Exportando histórico completo…":"Exportar eventos CSV"}</Button>
    </div>
    {hist.error&&<p role="alert" className="text-xs text-destructive">{hist.error.message}</p>}{erroExportacao&&<p role="alert" className="text-xs text-destructive">{erroExportacao}</p>}{hist.isPending&&<p className="text-xs">Consultando auditoria...</p>}
    <ol className="min-h-0 flex-1 space-y-0 overflow-y-auto border-l-2 border-muted px-5">
     {[...logsFiltrados].reverse().map(h=><li key={h.id}
      className="relative border-b border-dashed py-3 last:border-0">
      <span className="absolute -left-[26px] top-4 flex h-3 w-3 items-center justify-center rounded-full border-2 border-primary bg-background"/>
      <div className="flex flex-wrap items-center justify-between gap-2">
       <p className="flex items-center gap-2 text-xs font-semibold">
        {h.acao==="DELETE"?<LockKeyhole className="h-3.5 w-3.5 text-destructive"/>:
         <CheckCircle2 className="h-3.5 w-3.5 text-primary"/>}
        {labelsHistorico[h.tabela]??h.tabela}
       </p>
       <time className="text-[11px] text-muted-foreground">
        {new Date(h.ocorrido_em).toLocaleString("pt-BR")}
       </time>
      </div>
      <p className="mt-1 text-xs text-muted-foreground">
       {h.acao==="INSERT"?"Registro criado":h.acao==="UPDATE"?"Registro atualizado":
        h.acao==="DELETE"?"Registro retirado":h.acao}
       {" · "}{h.usuario_id?(autores.data?.get(h.usuario_id)??"Usuário "+h.usuario_id.slice(0,8)+"…"):"Autor não identificado"}
      </p>
      {detalhar(h)&&<p className="mt-2 break-words rounded-md bg-muted/30 px-3 py-2 text-xs">
       {detalhar(h)}</p>}
     </li>)}
     {hist.hasNextPage&&<li className="py-4"><Button size="sm" variant="outline" disabled={hist.isFetchingNextPage} onClick={()=>hist.fetchNextPage()}>Carregar mais 100 eventos anteriores</Button><p className="text-xs text-muted-foreground">Cursor por data e ID; exportação percorre todas as páginas do escopo escolhido. Para registros sem vínculo recuperável, escolha Toda a emenda.</p></li>}
     {!hist.isPending&&!hist.error&&logsFiltrados.length===0&&<li className="p-4 text-sm text-muted-foreground">
      Nenhum evento encontrado para o filtro.</li>}
    </ol>
   </DialogContent>
  </Dialog>
 </div>;
}
