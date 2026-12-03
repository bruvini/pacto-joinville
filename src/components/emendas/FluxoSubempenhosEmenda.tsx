import {lerContextoCadeia} from "@/lib/emendas/leitura-n";
import type {AlvoCentral} from "@/lib/emendas/central-operacional";
import {CancelamentoFormalEmenda} from "@/components/emendas/CancelamentoFormalEmenda";
import {RevisaoDocumentoEmenda} from "@/components/emendas/RevisaoDocumentoEmenda";
import {RetificacaoLinkDocumentoEmenda} from "@/components/emendas/RetificacaoLinkDocumentoEmenda";
import {useMatrizInstitucionalEmenda} from '@/hooks/useMatrizInstitucionalEmenda';
import {useRascunhoDocumentoEmenda} from "@/hooks/useRascunhoDocumentoEmenda";
import {CampoNumeroSei,CampoLinkSei,CabecalhoEtapaFinanceira,EstadoDocumentoFinanceiro} from "@/components/financeiro/PrimitivasFinanceiras";
import {useEffect,useState} from "react";
import {useMutation,useQuery,useQueryClient} from "@tanstack/react-query";
import {toast} from "sonner";
import {CheckCircle2,ChevronDown,ChevronRight,FileText,LockKeyhole,Plus,Send,Settings2} from "lucide-react";
import {supabase} from "@/integrations/supabase/client";
import type {Tables} from "@/integrations/supabase/types";
import {brl} from "@/lib/format";
import {faseIAtiva,saldoSolicitavel} from "@/lib/emendas/saldo-facultativo";
import {valorMoedaDistribuicao} from "@/lib/emendas/distribuicao-ne";
import {exibirCompetenciaISO} from "@/lib/emendas/competencias";
import {PainelPagamentosEmenda} from "@/components/emendas/PainelPagamentosEmenda";
import {MatrizSubempenhosEmenda,TIPOS_SUBEMENDA,type TipoDocumentoEmenda}
 from "@/components/emendas/MatrizSubempenhosEmenda";
import {AssinaturasSubempenhoEmenda} from "@/components/emendas/AssinaturasSubempenhoEmenda";
import {GRUPO_COMISSAO_SUBEMPENHO} from "@/components/emendas/MatrizSubempenhosEmenda";
import {Button} from "@/components/ui/button";
import {Accordion,AccordionContent,AccordionItem,AccordionTrigger} from "@/components/ui/accordion";
import {Input} from "@/components/ui/input";
import {Label} from "@/components/ui/label";
import {Badge} from "@/components/ui/badge";


type Sub=Tables<"emenda_subempenhos">;
type Doc=Tables<"emenda_subempenho_documentos_painel">;
type Ass=Tables<"emenda_subempenho_assinaturas">;
type Aloc=Tables<"emenda_ne_competencias_painel">;
type Politica=Tables<"emenda_subempenho_matrizes">;
type Competencia=Tables<"emenda_f_competencias_painel">;
const hoje=()=>{
 const d=new Date();
 return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-");
};
const rotulosStatus:Record<string,string>={
 rascunho:"Rascunho",solicitado:"Solicitação concluída",
 em_liquidacao:"Empenho em liquidação",subempenhado:"Subempenho confirmado",cancelado:"Cancelado",
};
const avancos:Record<TipoDocumentoEmenda,{antes:string;depois:string}>={
 solicitacao_liquidacao:{antes:"rascunho",depois:"solicitado"},
 movimento_liquidacao:{antes:"solicitado",depois:"em_liquidacao"},
 aviso_subempenho:{antes:"em_liquidacao",depois:"subempenhado"},
};
export function FluxoSubempenhosEmenda({emendaId,lancamentoId,numeroNe,ne,competenciasFinanceiras,podeEditar,podeAdministrar,onAtualizar,onAbrirLimites,alvo}:{
 emendaId:string;lancamentoId:string;numeroNe:string;ne?:Tables<"emenda_f_ne_painel">;competenciasFinanceiras:Competencia[];podeEditar:boolean;
 podeAdministrar:boolean;onAtualizar:()=>Promise<void>;onAbrirLimites:()=>void;alvo?:AlvoCentral;
}){
 const qc=useQueryClient();
 const institucional=useMatrizInstitucionalEmenda();
 const vigente=institucional.data?.versoes.find(v=>v.ativa);
 const [competencia,setCompetencia]=useState("");
 const [abertas,setAbertas]=useState<string[]>(()=>competenciasFinanceiras[0]?.competencia_id?[competenciasFinanceiras[0].competencia_id!]:[]);
 const [valor,setValor]=useState("");
 const [configAberta,setConfigAberta]=useState(alvo?.secao==="configuracao-assinaturas-emenda");
 const abrirConfiguracao=()=>{
  setConfigAberta(true);
  window.setTimeout(()=>document.getElementById("configuracao-assinaturas-emenda")
   ?.scrollIntoView({behavior:"smooth",block:"start"}),0);
 };
 const [chave,setChave]=useState(()=>crypto.randomUUID());
 const dados=useQuery({queryKey:["emendas","cadeias-subempenho",emendaId,lancamentoId],
  queryFn:async()=>{
   const r=await supabase.rpc("emenda_n_cadeia_v2",{p_emenda:emendaId,p_lancamento:lancamentoId});
   if(r.error)throw r.error;
   return lerContextoCadeia(r.data);
  },
 });
 useEffect(()=>{if(!dados.data)return;
  if(alvo?.secao==="configuracao-assinaturas-emenda"){setConfigAberta(true);const frame=requestAnimationFrame(()=>document.getElementById("configuracao-assinaturas-emenda")?.scrollIntoView({block:"start"}));return ()=>cancelAnimationFrame(frame);}
  if(alvo?.secao!=="competencias-subempenhos")return;
  const comp=dados.data.sub.find(s=>s.id===alvo.subempenho)?.competencia_id??alvo.competencia;
  if(comp&&competenciasFinanceiras.some(c=>c.competencia_id===comp)){setAbertas(a=>a.includes(comp)?a:[...a,comp]);if(!alvo.subempenho){const frame=requestAnimationFrame(()=>document.getElementById("competencia-"+comp)?.scrollIntoView({block:"start"}));return ()=>cancelAnimationFrame(frame);}}
 },[dados.data?.sub,alvo?.secao,alvo?.subempenho,alvo?.competencia]);
 const atualizar=async()=>{
  await qc.invalidateQueries({queryKey:["emendas","cadeias-subempenho",emendaId,lancamentoId]});
  await qc.invalidateQueries({queryKey:["emendas","fase-c-ne-distribuicao",emendaId]});
  await onAtualizar();
 };
 const alocacoes=(dados.data?.aloc??[]).filter(a=>a.status==="ativa");
 const faseI=faseIAtiva(ne);
 const disponivel=(id:string)=>{const a=alocacoes.find(x=>x.competencia_id===id);return saldoSolicitavel({faseI,saldoGlobal:ne?.saldo_disponivel_anular,reservaAtiva:!!a,saldoReserva:a?.saldo_competencia});};
 const subIds=new Set((dados.data?.sub??[]).map(s=>s.id));
 const reconferencia=(dados.data?.docs??[]).find(d=>d.reconferencia_pendente&&d.subempenho_id&&subIds.has(d.subempenho_id));
 const neDisponivel=!reconferencia&&ne?.status_ne==="emitida"&&!ne.conciliada&&ne.modelo_financeiro!=="modelo_legado"&&ne.modelo_financeiro!=="conflito_entre_modelos"&&Number(ne.saldo_disponivel_anular??-1)>=0;
 const grupos=[...competenciasFinanceiras].sort((a,b)=>
  String(a.competencia??"").localeCompare(String(b.competencia??"")));
 const alternar=(id:string)=>setAbertas(a=>a.includes(id)?a.filter(x=>x!==id):[...a,id]);
 const criar=useMutation({mutationFn:async()=>{
  const quantia=valorMoedaDistribuicao(valor);
  if(!competencia||quantia===null)throw Error("Escolha uma competência e informe o valor solicitado.");
  const limite=disponivel(competencia);
  if(!neDisponivel||limite===null||quantia>limite)throw Error("Valor superior ao saldo disponível ou NE indisponível. Atualize os dados.");
  const r=await supabase.rpc("emenda_subempenho_criar",{
   p_lancamento:lancamentoId,p_competencia:competencia,p_valor_solicitado:quantia,p_chave:chave,
  });
  if(r.error)throw r.error;
 },onSuccess:async()=>{
  setValor("");setCompetencia("");setChave(crypto.randomUUID());await atualizar();
  toast.success("Solicitação individual criada como rascunho.");
 },onError:(e:Error)=>toast.error(e.message)});
 const matrizPronta=!!vigente||TIPOS_SUBEMENDA.every(([t])=>dados.data?.pol.some(p=>p.tipo===t&&p.ativa));
 return <section className="space-y-4 rounded-lg border p-4" aria-label="Cadeias de subempenho da emenda">
  <header>
   <h2 className="text-sm font-semibold">Subempenhos no e-Pública · NE {numeroNe}</h2>
   <p className="text-xs text-muted-foreground">
    Escolha a competência e registre uma solicitação pelo valor a executar.
    Depois avance pelos três documentos SEI, na mesma sequência operacional do PVH.
    Após confirmar o Aviso de Subempenho, registre as parcelas de pagamento.
    O PACTO não emite documentos automaticamente no e-Pública nem no SEI.
   </p>
  </header>
  {dados.isPending&&<p className="text-xs">Carregando subempenhos e matrizes de assinaturas...</p>}
  {dados.error&&<p role="alert" className="text-xs text-destructive">
   Falha na leitura da cadeia. Confirme a implantação de D1, D2 e D3: {dados.error.message}
  </p>}
  {dados.data&&<>
   {reconferencia&&<div role="alert" className="rounded-md border border-amber-400/50 bg-muted/20 p-3 text-xs"><strong>Reconferência documental pendente nesta NE.</strong> Novas movimentações financeiras estão bloqueadas até concluir a versão vigente. Os valores e pagamentos já registrados permanecem preservados.</div>}
   {!matrizPronta&&<div role="note" className="space-y-2 rounded-md border border-amber-400/40 p-3">
    <p className="text-xs font-medium">Regras de assinatura ainda não homologadas</p>
    <p className="text-xs text-muted-foreground">
     Você pode criar a solicitação em rascunho. Para registrar os documentos SEI,
     a administração precisa homologar as regras de assinatura próprias de Emendas.
     Essa configuração vale para todas as solicitações da versão.
    </p>
    {podeAdministrar?<Button size="sm" variant="outline"
     onClick={abrirConfiguracao}>Configurar regras documentais</Button>:
     <p className="text-xs text-muted-foreground">Solicite a configuração ao administrador.</p>}
   </div>}
   {!grupos.length&&<p className="rounded border border-dashed p-4 text-xs text-muted-foreground">
    Nenhuma competência vinculada à NE. Registre primeiro a abrangência do lançamento.
   </p>}
   <div className="space-y-3" aria-label="Competências da NE e solicitações de subempenho">
    {grupos.map(g=>{
     const id=g.competencia_id??"";
     const aloc=alocacoes.find(a=>a.competencia_id===id);
     const subs=dados.data!.sub.filter(sub=>sub.competencia_id===id);
     const aberta=abertas.includes(id);
     const criando=competencia===id;
     const saldo=disponivel(id);
     const podeCriar=podeEditar&&neDisponivel&&!g.declarada_sem_execucao&&saldo!==null&&saldo>0;
     return <section key={id} id={"competencia-"+id}
      className="scroll-mt-24 overflow-hidden rounded-lg border bg-card">
      <header className="flex flex-wrap items-center justify-between gap-2 bg-muted/30 p-3">
       <button type="button" aria-expanded={aberta} className="flex min-w-0 flex-1 items-center gap-2 text-left"
        onClick={()=>alternar(id)}>
        {aberta?<ChevronDown className="h-4 w-4 shrink-0"/>:<ChevronRight className="h-4 w-4 shrink-0"/>}
        <span>
         <span className="block text-sm font-semibold">Competência {exibirCompetenciaISO(g.competencia??"")}
          {" · "}Parcela {g.parcela_convenio}
         </span>
         <span className="block text-[11px] text-muted-foreground">
          {subs.filter(x=>x.status!=="cancelado").length} solicitação(ões) ·
          Reservado {brl(Number(g.compromissos_novos??0))} ·
          Pago {brl(Number(g.pago_liquido_novo??0))}
         </span>
        </span>
       </button>
       <div className="flex flex-wrap items-center gap-2">
        <Badge variant="outline">{subs.filter(sub=>sub.status!=="cancelado").length}
         {" "}subempenho(s)</Badge>
        <Badge variant={g.situacao_competencia==="inconsistente"?"destructive":"secondary"}>
         {g.situacao_competencia==="sem_execucao"?"Sem execução":
          g.situacao_competencia==="executada_novo"?"Executada e conciliada":
          g.situacao_competencia==="executada_legado"?"Execução legada":
          g.situacao_competencia==="inconsistente"?"Inconsistente":"Pendente"}
        </Badge>
       </div>
      </header>
      {aberta&&<div className="space-y-3 p-3">
       <p className="text-xs text-muted-foreground">
        Saldo para novas solicitações: <strong className="text-foreground">
         {saldo===null?"Indisponível":brl(saldo)}</strong>
        {aloc?" · reserva ativa desta competência":faseI?" · saldo global livre da NE":""}
       </p>
       {!faseI&&!aloc&&<p className="text-xs text-muted-foreground">
        A simplificação ainda não está ativada no banco. Definir limite da competência pelo fluxo anterior.
       </p>}
       {podeEditar&&(!faseI&&!aloc||aloc&&saldo!==null&&saldo<=0)&&
        <Button size="sm" variant="link" onClick={onAbrirLimites}>Revisar reserva ou limite</Button>}
       {podeCriar&&<div className="space-y-2">
        {!criando?<Button size="sm" onClick={()=>{setCompetencia(id);setValor("");}}>
         <Plus className="mr-1 h-4 w-4"/>Nova solicitação de subempenho</Button>:
        <div className="flex flex-wrap items-end gap-2 rounded-md border bg-muted/10 p-3">
         <div className="min-w-[170px] flex-1 space-y-1">
          <Label htmlFor={"subem-valor-"+id} className="text-xs">Valor desta solicitação (R$)</Label>
          <Input id={"subem-valor-"+id} value={valor}
           onChange={e=>setValor(e.target.value)} inputMode="decimal" placeholder="0,00"/>
         </div>
         <Button size="sm" disabled={criar.isPending||valorMoedaDistribuicao(valor)===null||Number(valorMoedaDistribuicao(valor))>saldo!} onClick={()=>criar.mutate()}>
          Criar solicitação
         </Button>
         <Button size="sm" variant="ghost" disabled={criar.isPending}
          onClick={()=>{setCompetencia("");setValor("");}}>Cancelar</Button>
        </div>}
       </div>}
       {!subs.length&&<p className="rounded border border-dashed p-3 text-xs text-muted-foreground">
        Nenhuma solicitação de subempenho para esta competência.
       </p>}
       {subs.map(sub=><SubempenhoCard key={sub.id} sub={sub}
        alvo={alvo?.subempenho===sub.id?alvo:undefined} aloc={aloc} matrizes={dados.data!.pol} institucionalAtiva={!!vigente} podeAdministrar={podeAdministrar}
        onConfigurar={abrirConfiguracao}
        docs={dados.data!.docs.filter(d=>d.subempenho_id===sub.id)}
        assinaturas={dados.data!.ass.filter(a=>a.subempenho_id===sub.id)}
        podeEditar={podeEditar} reconferenciaId={reconferencia?.id??undefined} onAtualizar={atualizar}/>)}
      </div>}
     </section>;
    })}
   </div>
  <details open={configAberta} onToggle={e=>setConfigAberta(e.currentTarget.open)}
    id="configuracao-assinaturas-emenda" className="rounded-md border">
    <summary className="flex cursor-pointer items-center gap-2 p-3 text-xs font-semibold">
     <Settings2 className="h-4 w-4"/>Configuração administrativa de documentos e assinaturas
     <Badge variant={matrizPronta?"secondary":"outline"}>{matrizPronta?"Homologada":"Pendente"}</Badge>
    </summary>
    {configAberta&&<div className="border-t p-3">
     <MatrizSubempenhosEmenda emendaId={emendaId} matrizes={dados.data.pol} institucional={vigente} institucionalDisponivel={!!institucional.data?.disponivel}
      podeAdministrar={podeAdministrar} onAtualizar={atualizar}/>
    </div>}
   </details>
  </>}
 </section>;
}

function SubempenhoCard({sub,aloc,docs,assinaturas,matrizes,institucionalAtiva,onConfigurar,podeEditar,podeAdministrar,reconferenciaId,onAtualizar,alvo}:{
 sub:Sub;aloc?:Aloc;docs:Doc[];assinaturas:Ass[];matrizes:Politica[];institucionalAtiva:boolean;
 onConfigurar:()=>void;podeEditar:boolean;podeAdministrar:boolean;reconferenciaId?:string;onAtualizar:()=>Promise<void>;alvo?:AlvoCentral;
}){
 const [motivo,setMotivo]=useState("");
 const [historicoCancelado,setHistoricoCancelado]=useState(false);
 const [pagamentosAbertos,setPagamentosAbertos]=useState(alvo?.etapa==="pagamento");
 const pendente=docs.find(d=>d.reconferencia_pendente);
 const [aberto,setAberto]=useState(sub.status!=="subempenhado"||!!pendente||!!alvo);
 const etapaPendente=():TipoDocumentoEmenda=>sub.status==="rascunho"?"solicitacao_liquidacao":
  sub.status==="solicitado"?"movimento_liquidacao":"aviso_subempenho";
 const [etapaAberta,setEtapaAberta]=useState<string>(etapaPendente);
 useEffect(()=>{if(pendente?.tipo){setAberto(true);setEtapaAberta(pendente.tipo);}else if(sub.status!=="cancelado")setEtapaAberta(etapaPendente());},[sub.status,pendente?.tipo]);
 useEffect(()=>{if(!alvo)return;setAberto(true);if(alvo.etapa==="pagamento")setPagamentosAbertos(true);if(alvo.etapa&&alvo.etapa!=="pagamento")setEtapaAberta(alvo.etapa);
  const frame=requestAnimationFrame(()=>document.getElementById(alvo.etapa==="pagamento"?"pagamentos-"+sub.id:"subempenho-"+sub.id)?.scrollIntoView({block:"start"}));return ()=>cancelAnimationFrame(frame);
 },[alvo?.subempenho,alvo?.etapa]);
 const cancelar=useMutation({mutationFn:async()=>{
  if(motivo.trim().length<10)throw Error("Informe justificativa de pelo menos 10 caracteres.");
  const r=await supabase.rpc("emenda_subempenho_cancelar_rascunho",{
   p_subempenho:sub.id,p_motivo:motivo.trim()});
  if(r.error)throw r.error;
 },onSuccess:async()=>{setMotivo("");await onAtualizar();toast.success("Rascunho cancelado com histórico.");},
 onError:(e:Error)=>toast.error(e.message)});
 return <article id={"subempenho-"+sub.id}
  className="scroll-mt-24 overflow-hidden rounded-lg border bg-card">
  <button type="button" aria-expanded={aberto}
   onClick={()=>setAberto(v=>!v)}
   className="flex w-full flex-wrap items-center justify-between gap-3 bg-muted/20 p-3 text-left">
   <span className="flex min-w-0 items-center gap-2">
    {aberto?<ChevronDown className="h-4 w-4 shrink-0"/>:<ChevronRight className="h-4 w-4 shrink-0"/>}
    <span>
     <span className="block text-sm font-semibold">Solicitação de subempenho #{sub.sequencia}</span>
     <span className="block text-xs text-muted-foreground">
      Solicitado {brl(Number(sub.valor_solicitado))} ·
      Aviso efetivo {sub.status==="cancelado"?"cancelado":sub.valor_subempenhado===null?"pendente":brl(Number(sub.valor_subempenhado))}
     </span>
    </span>
   </span>
   <Badge variant={sub.status==="subempenhado"?"default":"outline"}>
    {rotulosStatus[sub.status]??sub.status}
   </Badge>
  </button>
  {aberto&&<div className="space-y-3 p-3">
   {(docs.length>0||sub.status!=="rascunho")&&<CancelamentoFormalEmenda sub={sub} podeAdministrar={podeAdministrar&&podeEditar&&!reconferenciaId} onAtualizar={onAtualizar}/>}
   {sub.status==="cancelado"?<div className="space-y-2 text-xs text-muted-foreground">
    <p>Cancelamento registrado: {sub.motivo_cancelamento}</p>
    {docs.length>0&&<details className="rounded border p-2"><summary className="cursor-pointer">Documentos anteriores preservados</summary>
    {docs.map(d=><div key={d.id} className="pt-2"><a className="underline" href={d.link_sei??"#"} target="_blank" rel="noopener noreferrer">{d.tipo} · SEI {d.numero_sei}</a> · {d.data_documento}{d.valor_documentado!=null&&" · "+brl(d.valor_documentado)}
    <RevisaoDocumentoEmenda documento={d} podeRevisar={false} onAtualizar={onAtualizar}/></div>)}</details>}
    <details className="rounded border p-2" open={historicoCancelado} onToggle={e=>setHistoricoCancelado(e.currentTarget.open)}><summary className="cursor-pointer">Histórico financeiro preservado</summary>
     {historicoCancelado&&<PainelPagamentosEmenda subempenhoId={sub.id} emendaId={sub.emenda_id} podeEditar={false} onAtualizar={onAtualizar}/>}
    </details>
   </div>:<>
    <p className="text-xs text-muted-foreground">
     Abra a subetapa em andamento, registre número e link SEI, confira as assinaturas
     e o encaminhamento exigível, e só então conclua para liberar a seguinte.
    </p>
    <Accordion type="single" collapsible value={etapaAberta}
     onValueChange={setEtapaAberta}
     className="overflow-hidden rounded-lg border">
     {TIPOS_SUBEMENDA.map(([tipo,titulo])=><SubetapaEmenda
      key={tipo+":"+(docs.find(d=>d.tipo===tipo)?.id??"rascunho")} sub={sub} tipo={tipo} titulo={titulo}
      politicaAtiva={institucionalAtiva||matrizes.some(m=>m.tipo===tipo&&m.ativa)}
      matriz={docs.find(d=>d.tipo===tipo)?matrizes.find(m=>m.id===docs.find(d=>d.tipo===tipo)?.politica_id):matrizes.find(m=>m.tipo===tipo&&m.ativa)}
      onConfigurar={onConfigurar}
      documento={docs.find(d=>d.tipo===tipo)}
      assinaturas={assinaturas.filter(a=>a.documento_id===docs.find(d=>d.tipo===tipo)?.id)}
      podeEditar={podeEditar&&(!reconferenciaId||docs.find(d=>d.tipo===tipo)?.id===reconferenciaId)} podeAdministrar={podeAdministrar} onAtualizar={onAtualizar}/>)}
    </Accordion>
    {sub.status==="subempenhado"&&<section id={"pagamentos-"+sub.id} className="scroll-mt-24"><details open={pagamentosAbertos} onToggle={e=>setPagamentosAbertos(e.currentTarget.open)} className="rounded border p-2"><summary className="cursor-pointer text-sm font-medium">Programação e pagamentos</summary>{pagamentosAbertos&&<PainelPagamentosEmenda
     subempenhoId={sub.id} emendaId={sub.emenda_id}
     podeEditar={podeEditar&&!reconferenciaId} onAtualizar={onAtualizar}/>}</details></section>}
    {sub.status==="rascunho"&&!docs.length&&podeEditar&&!reconferenciaId&&
     <details className="rounded-md border border-dashed p-3">
      <summary className="cursor-pointer text-xs text-muted-foreground">
       Cancelar esta solicitação em rascunho
      </summary>
      <div className="mt-2 flex flex-wrap items-end gap-2">
       <div className="min-w-[250px] flex-1 space-y-1">
        <Label className="text-xs" htmlFor={"canc-sub-"+sub.id}>Motivo do cancelamento</Label>
        <Input id={"canc-sub-"+sub.id} value={motivo} onChange={e=>setMotivo(e.target.value)}/>
       </div>
       <Button size="sm" variant="outline" disabled={cancelar.isPending}
        onClick={()=>cancelar.mutate()}>Cancelar rascunho</Button>
      </div>
     </details>}
   </>}
  </div>}
 </article>;
}

function SubetapaEmenda({sub,tipo,titulo,documento,assinaturas,podeEditar,podeAdministrar,onAtualizar,politicaAtiva,onConfigurar,matriz}:{
 sub:Sub;tipo:TipoDocumentoEmenda;titulo:string;documento?:Doc;
 assinaturas:Ass[];podeEditar:boolean;podeAdministrar:boolean;onAtualizar:()=>Promise<void>;
 politicaAtiva:boolean;onConfigurar:()=>void;matriz?:Politica;
}){
 const rascunho=useRascunhoDocumentoEmenda(sub.id,tipo,podeEditar&&sub.status===avancos[tipo].antes&&!documento,hoje());
 const {numero,link,data,valorAviso}=rascunho.campos;
 const setNumero=(v:string)=>rascunho.alterar("numero",v);
 const setLink=(v:string)=>rascunho.alterar("link",v);
 const setData=(v:string)=>rascunho.alterar("data",v);
 const setValorAviso=(v:string)=>rascunho.alterar("valorAviso",v);
 const salvarAoSair=()=>{if(rascunho.disponivel)void rascunho.salvar();};
 const [envNumero,setEnvNumero]=useState("");
 const [envLink,setEnvLink]=useState("");
 const [envData,setEnvData]=useState(hoje);
 const [usarDocumento,setUsarDocumento]=useState(false);
 const exigeValor=tipo==="aviso_subempenho";
 const reconferindo=!!documento?.reconferencia_pendente;
 const habilitada=sub.status===avancos[tipo].antes||reconferindo;
 const concluida=!!documento?.conclusao_id;
 const podeRegistrar=podeEditar&&habilitada&&!documento&&(politicaAtiva||rascunho.disponivel);
 const registrar=useMutation({mutationFn:async()=>{
  if(!numero.trim()||!/^https:\/\/\S+$/i.test(link.trim())||!data)
   throw Error("Informe número, link HTTPS e data do documento.");
  const quantia=exigeValor?valorMoedaDistribuicao(valorAviso):null;
  if(exigeValor&&quantia===null)throw Error("Informe o valor efetivo do Aviso de Subempenho.");
  if(rascunho.disponivel){
   if(!await rascunho.salvar(true))throw Error("Não foi possível persistir o rascunho. Nenhum documento foi formalizado.");
   const r=await supabase.rpc("emenda_k_documentar_rascunho",{p_subempenho:sub.id,p_tipo:tipo,p_versao:rascunho.versao.current});
   if(r.error)throw r.error;
   return;
  }
  if(!rascunho.legado)throw Error("Não foi possível verificar o contrato de rascunhos.");
  const r=await supabase.rpc("emenda_subempenho_documentar",{
   p_subempenho:sub.id,p_tipo:tipo,p_numero:numero.trim(),p_link:link.trim(),
   p_data:data,p_valor_aviso:quantia as number,
  });
  if(r.error)throw r.error;
 },onSuccess:async()=>{await onAtualizar();toast.success("Documento registrado. Assinaturas e encaminhamento continuam pendentes.");},
 onError:(e:Error)=>toast.error(e.message)});
 const encaminhar=useMutation({mutationFn:async()=>{
  if(!documento?.id)throw Error("Registre primeiro o documento.");
  const numeroEnvio=usarDocumento?documento.numero_sei??"":envNumero;
  const linkEnvio=usarDocumento?documento.link_sei??"":envLink;
  if(!numeroEnvio.trim()||!/^https:\/\/\S+$/i.test(linkEnvio.trim())||!envData)
   throw Error("Informe a evidência SEI do encaminhamento.");
  const args={p_documento:documento.id,p_numero_sei:numeroEnvio.trim(),p_link_sei:linkEnvio.trim(),p_data:envData};
  if(tipo==="movimento_liquidacao"){
   const r=await supabase.rpc("emenda_k_confirmar_envio",args);
   if(!r.error)return;
   // Compatibilidade pré-implantação, somente quando a RPC nova está ausente.
   if(r.error.code!=="PGRST202")throw r.error;
  }
  const r=await supabase.rpc("emenda_subempenho_encaminhar",args);
  if(r.error)throw r.error;
 },onSuccess:async()=>{await onAtualizar();toast.success("Encaminhamento real confirmado no PACTO.");},
 onError:(e:Error)=>toast.error(e.message)});
 const concluir=useMutation({mutationFn:async()=>{
  if(!documento?.id)throw Error("Registre o documento vigente.");
  const atual=await supabase.rpc("emenda_l_concluir_documento",{p_documento:documento.id});
  if(!atual.error)return;
  if(atual.error.code!=="PGRST202"||(documento.revisao_documental??1)>1)throw atual.error;
  const r=await supabase.rpc("emenda_subempenho_concluir_etapa",{p_subempenho:sub.id,p_tipo:tipo});
  if(r.error)throw r.error;
 },onSuccess:async()=>{await onAtualizar();toast.success("Subetapa concluída com evidências conferidas.");},
 onError:(e:Error)=>toast.error(e.message)});
 return <AccordionItem value={tipo} className="border-b last:border-0">
  <AccordionTrigger disabled={!habilitada&&!concluida}
   className="px-3 py-3 hover:no-underline disabled:cursor-not-allowed disabled:opacity-60">
   <CabecalhoEtapaFinanceira titulo={titulo}
    descricao={tipo==="solicitacao_liquidacao"?"Registre a solicitação e confira assinaturas":
     tipo==="movimento_liquidacao"?"Emita no e-Pública e registre documento/encaminhamento":
     "Registre o Aviso de Subempenho com o valor efetivo"}
    estado={<EstadoDocumentoFinanceiro estado={concluida?"completo":habilitada?"pendente":"bloqueado"}
     rotulo={concluida?"Concluída":reconferindo?"Reconferência pendente":documento?.status_documental==="pronto_concluir"?"Pronta para concluir":
       documento?.status_documental==="aguardando_encaminhamento"?"Aguardando encaminhamento":
       documento?.status_documental==="aguardando_assinaturas"?"Assinaturas pendentes":
       habilitada?politicaAtiva?"Aguardando documento":"Configuração pendente":"Bloqueada"}/>}/>

  </AccordionTrigger>
  <AccordionContent className="space-y-3 border-t px-3 pt-3">
   {!politicaAtiva&&!documento&&habilitada&&<div className="space-y-2 rounded-md border border-amber-400/40 p-3">
    <p className="text-xs text-muted-foreground">
     O registro deste documento exige matriz de assinaturas homologada para Emendas.
     A solicitação em rascunho permanece preservada.
    </p>
    <Button size="sm" variant="outline" onClick={onConfigurar}>
     Ver configuração administrativa
    </Button>
   </div>}
  {documento?<div className="space-y-1 text-xs">
   <p>Documento SEI: <a className="text-primary underline" href={documento.link_sei??"#"}
    target="_blank" rel="noopener noreferrer">{documento.numero_sei}</a>
    {" · "}{documento.data_documento}
    {exigeValor&&documento.valor_documentado!=null&&<> · {brl(Number(documento.valor_documentado))}</>}
   </p>
   <p className="text-muted-foreground">Matriz versão {documento.matriz_versao??"—"} ·
    registrado em {documento.registrado_em?new Date(documento.registrado_em).toLocaleString("pt-BR"):"—"}</p>
  </div>:rascunho.carregando?<p className="text-xs">Carregando rascunho…</p>:rascunho.erroConsulta?<p role="alert" className="text-xs text-destructive">Não foi possível ler o rascunho. Reabra a subetapa.</p>:podeRegistrar?<div className="space-y-3">
   <div className="grid gap-2 md:grid-cols-[190px_minmax(280px,1fr)_170px]">
    <CampoNumeroSei value={numero} onChange={e=>setNumero(e.target.value)} onBlur={salvarAoSair} placeholder="Número do documento"/>
    <CampoLinkSei rotulo="Link do documento no SEI" value={link} onChange={setLink} onBlur={salvarAoSair}/>
    <div className="space-y-1">
     <Label className="text-xs">Data do documento</Label>
     <Input type="date" value={data} onChange={e=>setData(e.target.value)} onBlur={salvarAoSair}/>
    </div>
   </div>
   {exigeValor&&<div className="max-w-[260px] space-y-1">
    <Label className="text-xs">Valor efetivo do subempenho (R$)</Label>
    <Input value={valorAviso} onChange={e=>setValorAviso(e.target.value)}
     inputMode="decimal" placeholder="0,00" onBlur={salvarAoSair}/>
   </div>}
   <p className="text-[11px] text-muted-foreground">
    Registre dados de documento já existente no SEI. O PACTO
    não emite Avisos de Movimento automaticamente no e-Pública.
   </p>
   {rascunho.disponivel&&<p aria-live="polite" className="text-xs text-muted-foreground">{rascunho.salvando?"Salvando rascunho…":rascunho.erro?"Erro ao salvar":rascunho.sujo?"Alterações aguardando saída do campo":"Rascunho · salvamento ao sair do campo"}</p>}
   {rascunho.erro&&<div role="alert" className="flex flex-wrap items-center gap-2 text-xs text-destructive">{rascunho.erro}<Button size="sm" variant="outline" disabled={rascunho.salvando} onClick={()=>void rascunho.salvar(true)}>Tentar novamente</Button></div>}
   <Button size="sm" disabled={registrar.isPending||rascunho.salvando||!!rascunho.erro||!politicaAtiva} onClick={()=>registrar.mutate()}>
    {rascunho.disponivel?"Confirmar documento SEI":"Registrar documento SEI"}
   </Button>
  </div>:null}
  {documento&&<div className="space-y-2 border-t pt-3">
   <RetificacaoLinkDocumentoEmenda documento={documento} podeAdministrar={podeAdministrar&&podeEditar} onAtualizar={onAtualizar}/>
   <RevisaoDocumentoEmenda documento={documento} podeRevisar={podeAdministrar&&podeEditar&&!reconferindo&&((habilitada&&!concluida)||(concluida&&documento.revisao_de_concluida!==undefined))} onAtualizar={onAtualizar}/>
   {reconferindo&&<p role="status" className="rounded border border-amber-400/40 p-2 text-xs">A conclusão histórica permanece válida no livro financeiro. Reconfira somente as evidências desta nova versão.</p>}
   <h5 className="text-xs font-semibold">Assinaturas conferidas</h5>
   {matriz?.grupos_obrigatorios.includes(GRUPO_COMISSAO_SUBEMPENHO)?
    <AssinaturasSubempenhoEmenda documento={documento} matriz={matriz}
     assinaturas={assinaturas} podeEditar={podeEditar&&habilitada&&!concluida}
     onAtualizar={onAtualizar}/>:
    <>
     {!documento.grupos_obrigatorios?.length&&<p className="text-xs text-muted-foreground">
      Nenhuma assinatura adicional exigida nesta subetapa.
     </p>}
     {(documento.grupos_obrigatorios??[]).map(grupo=><GrupoAssinaturaEmenda
      key={grupo} grupo={grupo} doc={documento}
      assinatura={assinaturas.find(a=>a.grupo===grupo)}
      podeEditar={podeEditar&&habilitada&&!concluida} onAtualizar={onAtualizar}/>)}
    </>}
   {documento.exige_encaminhamento&&<div className="space-y-2 rounded border bg-muted/10 p-3">
    <h5 className="flex items-center gap-2 text-xs font-semibold">
     <Send className="h-3.5 w-3.5"/>Confirmação de encaminhamento · {documento.destino_encaminhamento}
    </h5>
    {documento.encaminhamento_id?<p className="text-xs">
     Encaminhamento documentado em {documento.data_encaminhamento} ·
     <a className="ml-1 text-primary underline" href={documento.encaminhamento_link_sei??"#"}
      target="_blank" rel="noopener noreferrer">SEI {documento.encaminhamento_numero_sei}</a>
    </p>:podeEditar&&habilitada&&!(documento.grupos_pendentes??[]).length?
     <div className="space-y-2">
      <label className="flex items-start gap-2 text-xs"><input type="checkbox" checked={usarDocumento} onChange={e=>setUsarDocumento(e.target.checked)}/>
       <span>O documento SEI acima comprova também o encaminhamento realizado.</span></label>
      <div className="grid gap-2 sm:grid-cols-3">
       {!usarDocumento&&<>
        <CampoNumeroSei rotulo="Número SEI do encaminhamento" value={envNumero} onChange={e=>setEnvNumero(e.target.value)}/>
        <CampoLinkSei rotulo="Link SEI do encaminhamento" value={envLink} onChange={setEnvLink}/>
       </>}
       <div className="space-y-1"><Label className="text-xs">Data real do envio</Label>
        <Input aria-label="Data do encaminhamento" type="date" value={envData} onChange={e=>setEnvData(e.target.value)}/></div>
      </div>
      <div className="flex flex-wrap items-center justify-between gap-3">
       <p className="text-[11px] text-muted-foreground">Confirme somente após realizar o envio à unidade indicada no SEI.</p>
       <Button size="sm" disabled={encaminhar.isPending} onClick={()=>encaminhar.mutate()}><Send className="mr-1.5 h-3.5 w-3.5"/>Confirmar envio</Button>
      </div>
     </div>:<p className="text-xs text-muted-foreground">
      O encaminhamento só pode ser confirmado após todas as assinaturas exigíveis.
     </p>}
   </div>}
   {concluida?<p className="text-xs text-emerald-700">
    Conclusão registrada em {documento.concluido_em?new Date(documento.concluido_em).toLocaleString("pt-BR"):"—"}.
   </p>:habilitada&&podeEditar&&<Button size="sm" disabled={concluir.isPending||
    documento.status_documental!=="pronto_concluir"}
    onClick={()=>concluir.mutate()}>{reconferindo?"Concluir reconferência":"Concluir subetapa"}</Button>}
  </div>}
 </AccordionContent>
 </AccordionItem>;
}

function GrupoAssinaturaEmenda({grupo,doc,assinatura,podeEditar,onAtualizar}:{
 grupo:string;doc:Doc;assinatura?:Ass;podeEditar:boolean;onAtualizar:()=>Promise<void>;
}){
 const [nome,setNome]=useState("");
 const [cargo,setCargo]=useState("");
 const [numero,setNumero]=useState("");
 const [link,setLink]=useState("");
 const [data,setData]=useState(hoje);
 const assinar=useMutation({mutationFn:async()=>{
  if(!doc.id)throw Error("Documento inexistente.");
  if(nome.trim().length<3||cargo.trim().length<3||!numero.trim()||
   !/^https:\/\/\S+$/i.test(link.trim())||!data)
   throw Error("Informe signatário, cargo, número, link SEI e data da assinatura.");
  const r=await supabase.rpc("emenda_subempenho_assinar",{
   p_documento:doc.id,p_grupo:grupo,p_signatario:nome.trim(),p_cargo:cargo.trim(),
   p_numero_sei:numero.trim(),p_link_sei:link.trim(),p_data:data,
  });
  if(r.error)throw r.error;
 },onSuccess:async()=>{await onAtualizar();toast.success("Conferência de assinatura registrada.");},
 onError:(e:Error)=>toast.error(e.message)});
 return <div className="rounded border p-2">
  <p className="text-xs font-medium">{grupo} · {assinatura?"Conferida":"Pendente"}</p>
  {assinatura?<p className="text-xs text-muted-foreground">
   {assinatura.signatario_nome} · {assinatura.cargo_signatario} · {assinatura.data_assinatura} ·
   <a className="ml-1 text-primary underline" href={assinatura.link_sei}
    target="_blank" rel="noopener noreferrer">SEI {assinatura.numero_sei}</a>
  </p>:podeEditar?<div className="mt-2 grid gap-2 md:grid-cols-5">
   <Input aria-label={"Signatário "+grupo} placeholder="Nome do signatário" value={nome}
    onChange={e=>setNome(e.target.value)}/>
   <Input aria-label={"Cargo "+grupo} placeholder="Cargo" value={cargo}
    onChange={e=>setCargo(e.target.value)}/>
   <Input aria-label={"Número SEI da assinatura "+grupo} placeholder="Nº SEI" value={numero}
    onChange={e=>setNumero(e.target.value)}/>
   <Input aria-label={"Link SEI da assinatura "+grupo} placeholder="Link SEI" value={link}
    onChange={e=>setLink(e.target.value)}/>
   <Input aria-label={"Data da assinatura "+grupo} type="date" value={data}
    onChange={e=>setData(e.target.value)}/>
   <div className="md:col-span-5"><Button size="sm" variant="outline" disabled={assinar.isPending}
    onClick={()=>assinar.mutate()}>Conferir assinatura</Button></div>
  </div>:<p className="text-xs text-muted-foreground">Conferência não registrada.</p>}
 </div>;
}
