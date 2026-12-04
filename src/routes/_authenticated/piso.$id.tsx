import { programacaoContextoPiso } from "@/lib/piso/execucao-afc";
import { requerAnulacaoContextoPiso, type EstadoExecucaoP4 } from "@/lib/piso/execucao-afc";
import { rotuloParcelaPiso } from "@/lib/piso/parcelas";
import { createFileRoute, Link } from "@tanstack/react-router";
import { useQuery, useInfiniteQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { useEffect, useRef, useState } from "react";
import { toast } from "sonner";
import { ArrowLeft, Check, Plus, Trash2, AlertTriangle, History, FileDown } from "lucide-react";
import { supabase } from "@/integrations/supabase/client";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { useAuth, hasRole } from "@/hooks/useAuth";
import {
  PISO_ETAPAS,
  etapasApresentadasPiso,
  numeroVisualGrupoPiso,
  grupoVisualEtapaPiso,
  chavesGrupoPiso,
  grupoConcluidoPiso,
  etapaInternaGrupoPiso,
  STATUS_COMPETENCIA,
  etapaAtualPiso,
  etapaLiberadaPiso,
} from "@/lib/piso/etapas";
import { cn } from "@/lib/utils";
import { type CtxPiso } from "@/lib/piso/regras";
import { EtapaPiso } from "@/components/piso/EtapasPiso";
import { gerarRelatorioExecutivoPiso } from "@/lib/piso/relatorio";
import { formatarDataHoraEvento, formatarEventoPiso } from "@/lib/piso/historico";
import { statusParticipantePiso } from "@/lib/piso/status";
import { historicoPendentePiso, resumoListagemPiso, type ProcessoResumoPiso } from "@/lib/piso/listagem";
import { brl } from "@/lib/format";

import { consultarFonte, reunirFontes } from "@/lib/piso/carregamento";
import { pendenciasConclusao, validarConclusao } from "@/lib/piso/conclusao";
import { conclusaoAutomaticaPermitidaPiso, assinaturaTentativaConclusaoPiso } from "@/lib/piso/conclusaoAutomatica";
import { programacaoPagamentoProntaPiso } from "@/lib/piso/anulacao";
import { Skeleton } from "@/components/ui/skeleton";
import { SeiButton } from "@/components/inputs/SeiLink";
import { calcularReconferencia, reconferenciaMudou, reconferenciaAposConclusao } from "@/lib/piso/reconferencia";

const PISO_QUERY_OPTIONS = {
  staleTime: 5 * 60 * 1000,
  refetchOnWindowFocus: false,
} as const;

export const Route = createFileRoute("/_authenticated/piso/$id")({
  head: () => ({
    meta: [
      { title: "Competência — Piso da Enfermagem" },
      {
        name: "description",
        content: "Esteira das 9 etapas da competência do Piso da Enfermagem.",
      },
    ],
  }),
  component: PisoCompetencia,
});

function PisoCompetencia() {
  const { id } = Route.useParams();
  const qc = useQueryClient();
  const { roles, profile } = useAuth();
  const podeEditar = hasRole(roles, "acp") || hasRole(roles, "aco");
  const [novoPrestador, setNovoPrestador] = useState("");
  const [linhaDoTempoAberta, setLinhaDoTempoAberta] = useState(false);

  const comp = useQuery({
    queryKey: ["piso_competencia", id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("piso_competencias")
        .select("*")
        .eq("id", id)
        .single();
      if (error) throw error;
      return data as any;
    },
    ...PISO_QUERY_OPTIONS,
  });
  const parts = useQuery({
    queryKey: ["piso_participantes", id],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("piso_participantes")
        .select("*, prestadores(nome_instituicao, cnpj)")
        .eq("competencia_id", id)
        .order("created_at", { ascending: true })
        .order("id", { ascending: true });
      if (error) throw error;
      return data ?? [];
    },
    ...PISO_QUERY_OPTIONS,
  });
  const prestadores = useQuery({
    queryKey: ["prestadores-piso-inclusao"],
    queryFn: async () => {
      const { data, error } = await supabase
        .from("prestadores")
        .select("id,nome_instituicao,status")
        .eq("status", "ativo")
        .order("nome_instituicao");
      if (error) throw error;
      return data ?? [];
    },
    ...PISO_QUERY_OPTIONS,
  });
  // Paginação incremental: a consulta anterior usava limit(50) e omitia
  // operações de outubro quando novembro ultrapassava cinquenta eventos.
  const TAMANHO_PAGINA_HISTORICO = 100;
  const logs = useInfiniteQuery({
    queryKey: ["piso_logs", id],
    initialPageParam: 0,
    queryFn: async ({ pageParam }) => {
      const { data, error } = await supabase
        .from("historico_logs")
        .select("*")
        .eq("piso_competencia_id", id)
        .order("data_hora", { ascending: false })
        .order("id", { ascending: false })
        .range(pageParam, pageParam + TAMANHO_PAGINA_HISTORICO - 1);
      if (error) throw error;
      return data ?? [];
    },
    getNextPageParam: (ultima, paginas) =>
      ultima.length === TAMANHO_PAGINA_HISTORICO
        ? paginas.length * TAMANHO_PAGINA_HISTORICO
        : undefined,
    ...PISO_QUERY_OPTIONS,
  });
  const eventosHistorico = logs.data?.pages.flat() ?? [];
  const extra = useQuery({
    queryKey: ["piso_extra", id],
    queryFn: async () => {
      const participantes = await consultarFonte(
        "piso_participantes",
        supabase.from("piso_participantes").select("id,prestador_id").eq("competencia_id", id),
      );
      const partIds = participantes.map((p) => p.id);
      const prestadorIds = participantes.map((p) => p.prestador_id);
      const fontes = await reunirFontes({
        // Verifica também o schema usado nas gravações; select('*') sozinho não
        // detecta migrations ausentes e deixa os formulários falharem depois.
        esquema: consultarFonte(
          "piso_competencias (migration operacional v2)",
          supabase
            .from("piso_competencias")
            .select(
              "investsus_ocorrencia,investsus_auditoria,portaria_gm_secao,portaria_gm_pagina,desconto_identificacao,acerto_identificacao,credito_fms_referencia,credito_fms_link,credito_fms_numero_sei,municipal_config,relatorio_gerado_em,conclusao_ocorrencia",
            )
            .eq("id", id)
            .single(),
        ),
        docs: consultarFonte(
          "piso_documentos",
          supabase.from("piso_documentos").select("*").eq("competencia_id", id),
        ),
        subempenhos: consultarFonte(
          "piso_subempenhos",
          supabase.from("piso_subempenhos").select("*").eq("competencia_id", id).order("sequencia"),
        ),
        matriz: consultarFonte(
          "piso_assinatura_matriz",
          supabase.from("piso_assinatura_matriz").select("*"),
        ),
        obrigs: partIds.length
          ? consultarFonte(
              "piso_obrigacoes",
              supabase
                .from("piso_obrigacoes")
                .select(
                  "*,exercicio,cr_dotacao,data_solicitacao_liquidacao,data_movimento_liquidacao,movimento_transmitido,data_programacao",
                )
                .in("participante_id", partIds)
                .order("created_at"),
            )
          : Promise.resolve([]),
        arquivos: consultarFonte(
          "piso_arquivos",
          supabase
            .from("piso_arquivos")
            .select("*")
            .eq("competencia_id", id)
            .order("enviado_em", { ascending: false }),
        ),
        ocorrencias: consultarFonte(
          "piso_ocorrencias",
          supabase
            .from("piso_ocorrencias")
            .select("*,categoria,cpf_mascarado,cnes,instituicao_nome,dados")
            .eq("competencia_id", id)
            .order("created_at", { ascending: false }),
        ),
        cnes: prestadorIds.length
          ? consultarFonte(
              "prestador_cnes",
              supabase.from("prestador_cnes").select("*").in("prestador_id", prestadorIds),
            )
          : Promise.resolve([]),
        emailsPrestador: prestadorIds.length
          ? consultarFonte(
              "prestador_emails",
              supabase
                .from("prestador_emails")
                .select("*")
                .in("prestador_id", prestadorIds)
                .order("email"),
            )
          : Promise.resolve([]),
        conciliacaoAfc: (async () => {
          const { data, error } = await supabase.from("piso_afc_conciliacoes")
            .select("*, piso_afc_contas_fms(*)").eq("competencia_id", id).maybeSingle();
          // Implantação gradual: tabelas novas ainda não publicadas não podem
          // impedir leitura das nove etapas antigas ou da 13ª parcela.
          if (error && (error.code === "42P01" || error.code === "PGRST205" ||
              /could not find.*table|relation .* does not exist/i.test(error.message)))
            return { registro: null, habilitada: false };
          if (error) throw new Error("Conciliação AFC: " + error.message);
          return { registro: data ?? null, habilitada: true };
        })(),
        execucaoAfc: (async () => {
          const { data, error } = await supabase.rpc("piso_p4_estado", { p_competencia:id });
          if (error && ["42883","PGRST202"].includes(error.code)) return null;
          if (error) throw new Error("Execução AFC: "+error.message);
          return data as unknown as EstadoExecucaoP4 | null;
        })(),
        reservasAfc: (async () => {
          const { data, error } = await supabase.from("piso_afc_conciliacoes")
            .select("conta_id,competencia_id,valor_reservado,situacao")
            .in("situacao", ["confirmada","reconferir"]);
          if (error && (error.code === "42P01" || error.code === "PGRST205" ||
              /could not find.*table|relation .* does not exist/i.test(error.message)))
            return [];
          if (error) throw new Error("Reservas AFC: " + error.message);
          return data ?? [];
        })(),
        notificacoesEmail: consultarFonte(
          "piso_notificacoes_email",
          supabase
            .from("piso_notificacoes_email")
            .select("*")
            .eq("competencia_id", id)
            .order("created_at"),
        ),
      });
      // Consulta global das NEs compartilhadas, com RLS das tabelas de origem.
      const notasCompartilhadas = await consultarFonte("piso_ne_compartilhadas",
        (supabase as any).from("piso_ne_compartilhadas").select("*")) as any[];
      const obrigs = fontes.obrigs.map((o:any) => {
        const ne = notasCompartilhadas.find((v:any) => v.origem_id === (o.ne_origem_id ?? o.id));
        return ne ? { ...o, ne_competencias:ne.competencias, ne_saldo_anulavel:ne.competencia_anulacao_id === id ? Number(ne.saldo_bruto) : 0,
          ne_total_subempenhado:Number(ne.total_subempenhado), ne_saldo_disponivel:Number(ne.saldo_disponivel),
          ne_tem_vinculos:ne.qtd_vinculos > 1 } : o;
      });
      const docIds = fontes.docs.map((d) => d.id);
      const documentos = await reunirFontes({
        assinaturas: docIds.length
          ? consultarFonte(
              "piso_documento_assinaturas",
              supabase.from("piso_documento_assinaturas").select("*").in("documento_id", docIds),
            )
          : Promise.resolve([]),
        encaminhamentos: docIds.length
          ? consultarFonte(
              "piso_encaminhamentos",
              supabase.from("piso_encaminhamentos").select("*").in("documento_id", docIds),
            )
          : Promise.resolve([]),
      });
      return {
        ...fontes,
        obrigs, notasCompartilhadas,
        ...documentos,
        docs: fontes.docs.map((doc) => ({
          ...doc,
          dados:
            doc.dados && typeof doc.dados === "object" && !Array.isArray(doc.dados)
              ? doc.dados
              : undefined,
        })),
      };
    },
    ...PISO_QUERY_OPTIONS,
  });
  // Fontes auxiliares têm seus próprios estados: falhas não apagam a etapa.
  const pool = useQuery({
    queryKey: ["piso_pool"],
    queryFn: () =>
      consultarFonte("assinaturas_config", supabase.from("assinaturas_config").select("*")),
    ...PISO_QUERY_OPTIONS,
  });
  const feriados = useQuery({
    queryKey: ["piso_feriados"],
    queryFn: () =>
      consultarFonte("piso_feriados", supabase.from("piso_feriados").select("*").order("data")),
    ...PISO_QUERY_OPTIONS,
  });
  const [aberta, setAberta] = useState<number | null>(null);

  const ctx: CtxPiso | null =
    comp.data &&
    parts.data &&
    extra.data &&
    ![comp, parts, extra].some((q) => q.isLoading || q.isError)
      ? {
          comp: comp.data,
          parts: parts.data,
          obrigs: extra.data.obrigs,
          notasCompartilhadas: extra.data.notasCompartilhadas,
          subempenhos: extra.data.subempenhos,
          docs: extra.data.docs,
          assinaturas: extra.data.assinaturas,
          matriz: extra.data.matriz,
          encaminhamentos: extra.data.encaminhamentos,
          arquivos: extra.data.arquivos,
          ocorrencias: extra.data.ocorrencias,
          cnes: extra.data.cnes,
          emailsPrestador: extra.data.emailsPrestador,
          notificacoesEmail: extra.data.notificacoesEmail,
          conciliacaoAfc: extra.data.conciliacaoAfc.registro,
          afcHabilitada: extra.data.conciliacaoAfc.habilitada,
          execucaoAfc: extra.data.execucaoAfc,
          reservasAfc: extra.data.reservasAfc,
        }
      : null;
  const [scrollPainel, setScrollPainel] = useState(0);
  const selecionarEtapa = (n: number) => {
    setAberta(n);
    setScrollPainel((v) => v + 1);
  };
  useEffect(() => {
    if (scrollPainel)
      document
        .getElementById("piso-etapa-detalhe")
        ?.scrollIntoView({ behavior: "smooth", block: "start" });
  }, [aberta, scrollPainel]);

  const refresh = () => {
    qc.invalidateQueries({ queryKey: ["piso_competencia", id] });
    qc.invalidateQueries({ queryKey: ["piso_participantes", id] });
    qc.invalidateQueries({ queryKey: ["piso_logs", id] });
    qc.invalidateQueries({ queryKey: ["piso_extra"] });
    qc.invalidateQueries({ queryKey: ["piso_contas_afc"] });
    qc.invalidateQueries({ queryKey: ["piso_competencias"] });
  };
  const onErr = (e: any) => toast.error(e.message);

  const reconferenciaCalculada = ctx
    ? calcularReconferencia(ctx)
    : (comp.data?.etapas_reconferir ?? []);
  const precisaSalvarReconferencia =
    ctx && reconferenciaMudou(ctx.comp.etapas_reconferir, reconferenciaCalculada);
  const tentativaReconferencia = useRef<string | null>(null);
  const tentativaConclusaoAutomatica = useRef<string | null>(null);
  const toggleEmAndamento = useRef(false);
  const salvarReconferencia = useMutation({
    mutationFn: async ({ contexto, etapas }: { contexto: CtxPiso; etapas: number[] }) => {
      if (!podeEditar) throw new Error("Você não tem permissão para registrar reconferência.");
      const { data, error } = await supabase
        .from("piso_competencias")
        .update({
          etapas_reconferir: etapas,
          // A guarda do banco exige reabrir uma competência encerrada antes de alterar.
          // Preserva etapas_concluidas e todo o histórico da conclusão anterior.
          ...(contexto.comp.status === "encerrada" ? { status: "em_andamento" } : {}),
        })
        .eq("id", id)
        .eq("updated_at", contexto.comp.updated_at)
        .select("id")
        .maybeSingle();
      if (error) throw error;
      // Sem linha retornada = outro usuário alterou o registro. Recarregue e recalcule.
      return Boolean(data);
    },
    onSuccess: refresh,
    onError: (error) => toast.error("Não foi possível registrar a reconferência", {
      description: error.message, duration: 7000,
    }),
  });
  const { mutate: registrarReconferencia, isPending: registrandoReconferencia } =
    salvarReconferencia;
  // Uma mesma necessidade de reconferência não é reenviada a cada refetch:
  // dataUpdatedAt e updated_at variavam mesmo sem alteração da pendência.
  const assinaturaReconferencia = precisaSalvarReconferencia
    ? JSON.stringify([
        id,
        ctx.comp.etapas_concluidas,
        ctx.comp.etapas_reconferir,
        reconferenciaCalculada,
      ])
    : null;
  useEffect(() => {
    if (
      !ctx ||
      !podeEditar ||
      !assinaturaReconferencia ||
      registrandoReconferencia ||
      toggleEmAndamento.current ||
      tentativaReconferencia.current === assinaturaReconferencia
    )
      return;
    tentativaReconferencia.current = assinaturaReconferencia;
    registrarReconferencia({ contexto: ctx, etapas: calcularReconferencia(ctx) });
  }, [ctx, podeEditar, assinaturaReconferencia, registrandoReconferencia, registrarReconferencia]);

  const addPart = useMutation({
    mutationFn: async () => {
      const { error } = await supabase
        .from("piso_participantes")
        .insert({ competencia_id: id, prestador_id: novoPrestador });
      if (error) throw error.code === "23505" ? new Error("Instituição já incluída.") : error;
    },
    onSuccess: () => {
      setNovoPrestador("");
      refresh();
    },
    onError: onErr,
  });
  const delPart = useMutation({
    mutationFn: async (pid: string) => {
      const { error } = await supabase.from("piso_participantes").delete().eq("id", pid);
      if (error) throw error;
    },
    onSuccess: refresh,
    onError: onErr,
  });
  const toggleEtapa = useMutation({
    mutationFn: async (n: number) => {
      if (!podeEditar) throw new Error("Você não tem permissão para alterar etapas.");
      if (salvarReconferencia.isPending) throw new Error("Aguarde o registro da reconferência.");
      if (!comp.data || comp.isError || comp.isFetching)
        throw new Error("Aguarde o carregamento da competência antes de alterar etapas.");
      const concluindo =
        !comp.data.etapas_concluidas?.[String(n)] ||
        (ctx ? calcularReconferencia(ctx) : (comp.data.etapas_reconferir ?? [])).includes(n);
      let competencia = comp.data;
      let reconferencia = ctx ? calcularReconferencia(ctx) : (competencia.etapas_reconferir ?? []);
      if (concluindo) {
        validarConclusao(n, ctx);
        // Revalida a partir do banco antes de gravar, inclusive quando a mutation
        // for chamada sem passar pelo botão ou quando o cache estiver desatualizado.
        const [novaComp, novosParts, novosExtra] = await Promise.all([
          comp.refetch({ throwOnError: true }),
          parts.refetch({ throwOnError: true }),
          extra.refetch({ throwOnError: true }),
        ]);
        if (!novaComp.data || !novosParts.data || !novosExtra.data)
          throw new Error("Não foi possível carregar o contexto completo para validar a etapa.");
        competencia = novaComp.data;
        const contextoAtualizado: CtxPiso = {
          comp: competencia,
          parts: novosParts.data,
          ...novosExtra.data,
          conciliacaoAfc: novosExtra.data.conciliacaoAfc.registro,
          afcHabilitada: novosExtra.data.conciliacaoAfc.habilitada,
        };
        reconferencia = calcularReconferencia(contextoAtualizado);
        validarConclusao(n, contextoAtualizado);
        if (competencia.etapas_concluidas?.[String(n)] && !reconferencia.includes(n))
          throw new Error("Esta etapa já foi concluída. Atualize a competência.");
      }
      const atual = { ...(competencia.etapas_concluidas ?? {}) };
      atual[String(n)] = concluindo;
      // Apenas a etapa efetivamente confirmada pode sair da reconferência.
      // Preserve marcadores já registrados no banco de outras etapas, inclusive
      // etapas historicamente concluídas, para não acionar a validação da etapa 4
      // durante a conclusão da etapa 2.
      const reconf = reconferenciaAposConclusao(n, competencia.etapas_reconferir, reconferencia);
      const status =
        atual["9"] && reconf.length === 0
          ? "encerrada"
          : Object.values(atual).some(Boolean)
            ? "em_andamento"
            : "aberta";
      const { data: gravada, error } = await supabase
        .from("piso_competencias")
        .update({ etapas_concluidas: atual, etapas_reconferir: reconf, status })
        .eq("id", id)
        .eq("updated_at", competencia.updated_at)
        .select("id").maybeSingle();
      if (error) throw error;
      if (!gravada) throw new Error("Competência alterada por outro usuário; recarregue antes de confirmar.");
      return { n, concluindo };
    },
    onMutate: () => {
      toggleEmAndamento.current = true;
    },
    onSettled: () => {
      toggleEmAndamento.current = false;
    },
    onSuccess: ({ n, concluindo }) => {
      // A completude marca a etapa como concluída, mas não muda a tela do usuário.
      // O avanço passa a ocorrer somente quando ele clicar em "Próxima etapa".
      if (concluindo && n === 2 && comp.data?.tipo_parcela === "decimo_terceiro") {
        // Confirmação explícita do cálculo e da Portaria leva aos atos municipais.
        setAberta(3);
      } else if (concluindo) {
        setAberta((etapaAberta) => etapaAberta ?? n);
      }
      refresh();
    },
    onError: (erro) =>
      toast.error("Não foi possível alterar a etapa", {
        description: erro.message,
        duration: 10000,
      }),
  });
  const etapaAbertaInterna = aberta != null && comp.data
    ? etapaInternaGrupoPiso(aberta, comp.data.etapas_concluidas, reconferenciaCalculada)
    : null;
  const etapaParalelaSelecionada =
    ctx &&
    comp.data &&
    etapaAbertaInterna != null &&
    [3, 4, 5, 6, 7, 8, 10].includes(etapaAbertaInterna) &&
    etapaLiberadaPiso(
      etapaAbertaInterna,
      comp.data.etapas_concluidas,
      calcularReconferencia(ctx),
      comp.data.tipo_parcela,
      requerAnulacaoContextoPiso(ctx),
      programacaoContextoPiso(ctx),
    ) &&
    (!comp.data.etapas_concluidas?.[String(etapaAbertaInterna)] || calcularReconferencia(ctx).includes(etapaAbertaInterna))
      ? etapaAbertaInterna
      : null;
  const alvoConclusaoAutomatica =
    ctx && comp.data
      ? (etapaParalelaSelecionada ??
        calcularReconferencia(ctx).find(n => pendenciasConclusao(n, ctx).length === 0) ??
        etapaAtualPiso(comp.data.etapas_concluidas, comp.data.tipo_parcela,
          requerAnulacaoContextoPiso(ctx)))
      : null;
  const precisaConclusaoAutomatica =
    alvoConclusaoAutomatica != null &&
    Boolean(
      !comp.data?.etapas_concluidas?.[String(alvoConclusaoAutomatica)] ||
        (ctx ? calcularReconferencia(ctx) : []).includes(alvoConclusaoAutomatica),
    );
  const pendenciasConclusaoAutomatica =
    alvoConclusaoAutomatica != null ? pendenciasConclusao(alvoConclusaoAutomatica, ctx) : [];
  const assinaturaConclusaoAutomatica =
    alvoConclusaoAutomatica != null && precisaConclusaoAutomatica && ctx
      ? assinaturaTentativaConclusaoPiso(alvoConclusaoAutomatica, ctx)
      : null;
  useEffect(() => {
    if (
      !podeEditar ||
      !alvoConclusaoAutomatica ||
      !conclusaoAutomaticaPermitidaPiso(alvoConclusaoAutomatica, ctx?.comp?.tipo_parcela, Boolean(ctx?.comp?.portaria_conferencia?.bloqueio_financeiro && reconferenciaCalculada.includes(alvoConclusaoAutomatica))) ||
      !precisaConclusaoAutomatica ||
      pendenciasConclusaoAutomatica.length > 0 ||
      toggleEtapa.isPending ||
      toggleEmAndamento.current ||
      salvarReconferencia.isPending ||
      precisaSalvarReconferencia ||
      comp.isFetching ||
      !assinaturaConclusaoAutomatica ||
      tentativaConclusaoAutomatica.current === assinaturaConclusaoAutomatica
    )
      return;
    tentativaConclusaoAutomatica.current = assinaturaConclusaoAutomatica;
    toggleEtapa.mutate(alvoConclusaoAutomatica);
  }, [
    podeEditar,
    reconferenciaCalculada.join(','),
    alvoConclusaoAutomatica,
    ctx?.comp?.tipo_parcela,
    precisaConclusaoAutomatica,
    assinaturaConclusaoAutomatica,
    pendenciasConclusaoAutomatica.length,
    toggleEtapa.isPending,
    salvarReconferencia.isPending,
    precisaSalvarReconferencia,
    comp.isFetching,
  ]);
  if (comp.isError)
    return (
      <Card role="alert">
        <CardContent className="pt-6">
          Não foi possível carregar a competência. {comp.error.message}
          <Button variant="outline" onClick={() => comp.refetch()}>
            Tentar novamente
          </Button>
        </CardContent>
      </Card>
    );
  if (comp.isLoading) return <p className="text-sm text-muted-foreground">Carregando…</p>;
  if (!comp.data) return <p className="text-sm">Competência não encontrada.</p>;
  const c = comp.data;
  const concl = c.etapas_concluidas ?? {};
  const exigeAnulacao = ctx ? requerAnulacaoContextoPiso(ctx) : false;
  const programacaoPronta = !!ctx && programacaoContextoPiso(ctx);
  const podeAcessar = (n: number) => etapaLiberadaPiso(n, concl, reconferenciaCalculada, c.tipo_parcela, exigeAnulacao, programacaoPronta);
  const atual = etapaAtualPiso(concl, c.tipo_parcela, exigeAnulacao);
  const etapasDisponiveis = etapasApresentadasPiso(c.tipo_parcela, exigeAnulacao);
  const reconf: number[] = reconferenciaCalculada;
  const lista = parts.data ?? [];
  const jaIncluidos = new Set(lista.map((p: any) => p.prestador_id));
  const disponiveis = (prestadores.data ?? []).filter((p: any) => !jaIncluidos.has(p.id));
  const grupoSel = grupoVisualEtapaPiso(aberta != null && (c.tipo_parcela !== "decimo_terceiro" || aberta >= 2)
    ? aberta : (reconf.find((n: number) => c.tipo_parcela !== "decimo_terceiro" || n >= 2) ?? atual));
  const etapaSel = etapaInternaGrupoPiso(grupoSel, concl, reconf);
  const etapaFeitaSel = grupoConcluidoPiso(grupoSel, concl, reconf);
  const etapaReconferirSel = reconf.includes(etapaSel);
  const pendenciasSel = pendenciasConclusao(etapaSel, ctx);

  return (
    <div className="space-y-4">
      <Link
        to="/piso"
        className="text-sm text-muted-foreground hover:text-primary inline-flex items-center gap-1"
      >
        <ArrowLeft className="h-4 w-4" />
        Competências
      </Link>
      <div className="flex flex-wrap items-center gap-3">
        <h1 className="text-2xl font-bold text-primary">Piso da Enfermagem · {rotuloParcelaPiso(c)}</h1>
        <Badge variant="outline">{STATUS_COMPETENCIA[c.status] ?? c.status}</Badge>
        {c.link_processo_sei && (
          <SeiButton
            href={c.link_processo_sei}
            label={c.processo_sei ? `SEI ${c.processo_sei}` : "Abrir processo no SEI"}
          />
        )}
        <Dialog open={linhaDoTempoAberta} onOpenChange={setLinhaDoTempoAberta}>
          <DialogTrigger asChild>
            <Button variant="outline" size="sm" className="ml-auto">
              <History className="mr-2 h-4 w-4" />
              Linha do tempo
            </Button>
          </DialogTrigger>
          <DialogContent className="max-w-2xl max-h-[80vh] overflow-y-auto">
            <DialogHeader>
              <DialogTitle>Linha do tempo · {rotuloParcelaPiso(c)}</DialogTitle>
            </DialogHeader>
            <p className="text-sm text-muted-foreground">
              Registro auditável de data, hora, responsável e ação realizada nesta competência.
            </p>
            {logs.isError ? (
              <div
                role="alert"
                className="my-4 rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive"
              >
                Não foi possível carregar o histórico. {(logs.error as Error).message}
              </div>
            ) : eventosHistorico.length === 0 ? (
              <p className="py-6 text-sm text-muted-foreground text-center">Sem registros ainda.</p>
            ) : (
              <ol className="mt-2 space-y-3 border-l-2 border-primary/20 pl-5">
                {eventosHistorico.map((l: any) => {
                  const evento = formatarEventoPiso(l);
                  return (
                    <li key={l.id} className="relative text-sm">
                      <span className="absolute -left-[1.78rem] top-1 h-3 w-3 rounded-full border-2 border-primary bg-background" />
                      <p className="font-medium">{evento.titulo}</p>
                      <p className="text-muted-foreground">
                        {formatarDataHoraEvento(l.data_hora)} · {l.usuario_nome || "Sistema"}
                      </p>
                      {evento.linhas.length > 0 && (
                        <ul className="mt-1 space-y-1 rounded bg-muted p-2 text-xs text-muted-foreground">
                          {evento.linhas.map((linha) => (
                            <li key={linha}>{linha}</li>
                          ))}
                        </ul>
                      )}
                    </li>
                  );
                })}
              </ol>
            )}
            {eventosHistorico.length > 0 && (
              <div className="mt-4 flex flex-wrap items-center justify-between gap-3 border-t pt-3">
                <p className="text-xs text-muted-foreground">
                  {eventosHistorico.length} registro(s) exibido(s), do mais recente ao mais antigo.
                </p>
                {logs.hasNextPage && (
                  <Button type="button" size="sm" variant="outline"
                    disabled={logs.isFetchingNextPage}
                    onClick={() => void logs.fetchNextPage()}>
                    {logs.isFetchingNextPage ? "Carregando..." : "Carregar registros anteriores"}
                  </Button>
                )}
              </div>
            )}
          </DialogContent>
        </Dialog>
        <Button
          variant="outline"
          size="sm"
          disabled={!ctx || pool.isError || feriados.isError || feriados.isFetching}
          onClick={async () => {
            if (!ctx) return;
            // Abre a janela imediatamente após o clique: browsers bloqueiam popups
            // quando window.open é chamado depois de consultas assíncronas.
            const janelaRelatorio = window.open("", "_blank", "width=1200,height=900");
            if (!janelaRelatorio) {
              toast.error("Autorize a abertura de janelas para emitir o relatório executivo.");
              return;
            }
            janelaRelatorio.document.write(
              '<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>Preparando relatório...</title>' +
              '<body style="font:16px Segoe UI,Arial;padding:32px">Carregando evidências e histórico auditável da competência...</body></html>',
            );
            janelaRelatorio.document.close();
            const historicoCompleto: typeof eventosHistorico = [];
            // Paginação integral, independente da janela de 100 itens da interface.
            // Caso haja mais de 100 mil eventos, aborta em vez de emitir relatório parcial.
            let historicoIntegral = false;
            for (let inicio = 0; inicio < 100000; inicio += 500) {
              const { data: pagina, error } = await supabase.from("historico_logs")
                .select("*").eq("piso_competencia_id", id)
                .order("data_hora", { ascending: false })
                .order("id", { ascending: false })
                .range(inicio, inicio + 499);
              if (error) {
                janelaRelatorio.close();
                toast.error("Falha ao carregar histórico completo: " + error.message);
                return;
              }
              historicoCompleto.push(...(pagina ?? []));
              if ((pagina ?? []).length < 500) { historicoIntegral = true; break; }
            }
            if (!historicoIntegral) {
              janelaRelatorio.close();
              toast.error("O histórico excede o limite de segurança. Não foi emitido relatório parcial.");
              return;
            }
            const ok = gerarRelatorioExecutivoPiso(
              c,
              lista,
              extra.data?.obrigs ?? [],
              extra.data?.docs ?? [],
              historicoCompleto,
              profile?.nome,
              {
                arquivos: extra.data?.arquivos ?? [],
                ocorrencias: extra.data?.ocorrencias ?? [],
                feriados: feriados.data ?? [],
                encaminhamentos: extra.data?.encaminhamentos ?? [],
                notificacoesEmail: extra.data?.notificacoesEmail ?? [],
                conciliacaoAfc: extra.data?.conciliacaoAfc.registro ?? null,
                execucaoAfc: extra.data?.execucaoAfc ?? null,
                reservasAfc: extra.data?.reservasAfc ?? [],
                assinaturas: extra.data?.assinaturas ?? [],
                matriz: extra.data?.matriz ?? [],
                subempenhos: extra.data?.subempenhos ?? [],
              },
              janelaRelatorio,
            );
            if (!ok) {
              janelaRelatorio.close();
              toast.error("Não foi possível gerar o relatório executivo.");
            }
            if (ok) {
              await supabase
                .from("piso_competencias")
                .update({ relatorio_gerado_em: new Date().toISOString() })
                .eq("id", id);
              refresh();
            }
          }}
        >
          <FileDown className="mr-2 h-4 w-4" />
          Relatório executivo
        </Button>
      </div>

      {historicoPendentePiso(c as unknown as ProcessoResumoPiso) && (
        <div role="note" className="rounded-md border border-amber-400/40 bg-amber-50/50 p-4 text-sm">
          <p className="font-semibold text-amber-900">Histórico documental importado de processos SEI</p>
          <p className="mt-1 text-amber-950/80">
            Portaria municipal, referências de empenho e liquidação já foram cadastradas
            como documentos históricos. As etapas 1 e 2 continuam pendentes porque
            não foram fornecidas as Planilhas de Carga e a memória homologada do InvestSUS.
            Documentos importados não equivalem a assinaturas, encaminhamentos ou pagamentos
            sem data comprovada. A esteira permanece na primeira etapa até a validação efetiva.
          </p>
          {Math.abs(resumoListagemPiso(c as unknown as ProcessoResumoPiso)
            .diferencaPortaria ?? 0) > 0.02 && (
            <p className="mt-2 font-semibold text-amber-900">
              Atenção: conferir diferença documental de{" "}
              {brl(Math.abs(resumoListagemPiso(c as unknown as ProcessoResumoPiso)
                .diferencaPortaria ?? 0))} entre o total impresso na Portaria
              Municipal e a soma dos valores por CNES.
            </p>
          )}
        </div>
      )}

      <Card>
        <CardHeader>
          <CardTitle className="text-base">Esteira da competência</CardTitle>
        </CardHeader>
        <CardContent className="overflow-x-auto pb-5">
          <ol className="flex min-w-[920px] items-start px-2">
            {etapasDisponiveis.map((e, index) => {
              const feito = grupoConcluidoPiso(e.n, concl, reconf);
              const reconferir = chavesGrupoPiso(e.n).some(k => reconf.includes(k));
              const corrente = e.n === grupoVisualEtapaPiso(reconf.find((n: number) => c.tipo_parcela !== "decimo_terceiro" || n >= 2) ?? atual) && !feito;
              const acessivel =
                feito ||
                reconferir ||
                (corrente && ![8, 10].includes(e.n)) ||
                podeAcessar(e.n);
              const paralelaLiberada =
                acessivel && !feito && !reconferir && !corrente;
              const pend = ctx && acessivel ? pendenciasConclusao(etapaInternaGrupoPiso(e.n, concl, reconf), ctx).length : 0;
              return (
                <li key={e.n} className="relative flex flex-1 flex-col items-center text-center">
                  {index < etapasDisponiveis.length - 1 && (
                    <span
                      aria-hidden
                      className={cn(
                        "absolute left-1/2 top-4 h-1 w-full",
                        feito ? "bg-success" : "bg-muted",
                      )}
                    />
                  )}
                  <button
                    type="button"
                    disabled={!acessivel}
                    aria-current={grupoSel === e.n ? "step" : undefined}
                    title={!acessivel ? ([8, 10].includes(e.n) ? "Registre ao menos uma Programação de pagamento completa." : "Esta etapa será liberada quando as anteriores forem concluídas.") : e.desc}
                    onClick={() => selecionarEtapa(e.n)}
                    className={cn(
                      "relative z-10 grid h-9 w-9 place-items-center rounded-full border-2 text-xs font-bold transition-all duration-150",
                      acessivel &&
                        "cursor-pointer hover:-translate-y-0.5 hover:scale-110 hover:shadow-md hover:ring-4 hover:ring-primary/10 focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-primary/20",
                      feito && "border-success bg-success text-success-foreground",
                      corrente && "border-primary bg-primary text-primary-foreground",
                      paralelaLiberada && "border-primary/50 bg-primary/5 text-primary",
                      reconferir && !corrente && "border-primary bg-primary text-primary-foreground",
                      !acessivel && "cursor-not-allowed border-muted bg-muted text-muted-foreground",
                      grupoSel === e.n && acessivel && "ring-4 ring-primary/15",
                    )}
                  >
                    {feito ? <Check className="h-4 w-4" /> : numeroVisualGrupoPiso(e.n, c.tipo_parcela)}
                  </button>
                  <span
                    className={cn(
                      "relative z-10 mt-2 max-w-[110px] text-[11px] font-medium leading-tight",
                      !acessivel && "text-muted-foreground",
                    )}
                  >
                    {e.titulo}
                  </span>
                  {corrente && pend > 0 && (
                    <span className="mt-1 text-[10px] text-destructive">{pend} pend.</span>
                  )}
                </li>
              );
            })}
          </ol>
          <p className="mt-4 text-center text-[11px] text-muted-foreground">
            Verde = concluída · azul = etapa atual/reconferência · azul claro = etapa liberada em paralelo · cinza = ainda não liberada.
          </p>
        </CardContent>
      </Card>

      {salvarReconferencia.isError && (
        <Card role="alert" className="border-destructive/40">
          <CardContent className="space-y-2 pt-6">
            <p>
              Não foi possível registrar a reconferência no banco. O avanço permanece bloqueado.
            </p>
            <p className="text-sm text-destructive">{salvarReconferencia.error.message}</p>
            <Button
              variant="outline"
              disabled={!ctx || salvarReconferencia.isPending}
              onClick={() => {
                if (ctx)
                  salvarReconferencia.mutate({ contexto: ctx, etapas: calcularReconferencia(ctx) });
              }}
            >
              Tentar novamente
            </Button>
          </CardContent>
        </Card>
      )}

      <Card
        id="piso-etapa-detalhe"
        className="scroll-mt-20"
        aria-busy={extra.isLoading || parts.isLoading}
      >
        <CardHeader>
          <CardTitle className="text-base">
            Etapa {numeroVisualGrupoPiso(grupoSel, c.tipo_parcela)} — {etapasDisponiveis.find((e) => e.n === grupoSel)?.titulo ?? PISO_ETAPAS[grupoSel - 1]?.titulo ?? "Etapa condicional"}
          </CardTitle>
        </CardHeader>
        <CardContent>
          {extra.isError || parts.isError ? (
            <div
              role="alert"
              className="space-y-3 rounded-md border border-destructive/40 bg-destructive/5 p-4"
            >
              <p className="font-medium">
                Não foi possível carregar os dados operacionais desta competência.
              </p>
              <p className="whitespace-pre-wrap break-words text-sm text-destructive">
                {[extra.error?.message, parts.error?.message].filter(Boolean).join("\n")}
              </p>
              <Button
                variant="outline"
                onClick={() => {
                  extra.refetch();
                  parts.refetch();
                }}
              >
                Tentar novamente
              </Button>
            </div>
          ) : !ctx || !extra.data ? (
            <div role="status" className="space-y-3">
              <p className="text-sm text-muted-foreground">
                Carregando dados operacionais da etapa…
              </p>
              <Skeleton className="h-24 w-full" />
              <Skeleton className="h-24 w-full" />
            </div>
          ) : (
            <>
              {[pool, feriados].map(
                (fonte, i) =>
                  fonte.isError && (
                    <div
                      key={i}
                      role="alert"
                      className="mb-3 rounded-md border border-destructive/40 p-3 text-sm"
                    >
                      <p>
                        {i === 0
                          ? "Lista de servidores indisponível. As assinaturas já registradas permanecem válidas."
                          : "Calendário de feriados indisponível. Os prazos exibidos consideram apenas fins de semana."}
                      </p>
                      <p className="break-words text-destructive">{fonte.error.message}</p>
                      <Button variant="outline" size="sm" onClick={() => fonte.refetch()}>
                        Tentar novamente
                      </Button>
                    </div>
                  ),
              )}
              {(etapaSel === 1 || (c.tipo_parcela === "decimo_terceiro" && etapaSel === 2)) && (
                <Dialog>
                  <DialogTrigger asChild>
                    <Button variant="outline" size="sm" className="mb-4">
                      <Plus className="mr-1.5 h-4 w-4" />
                      Gerenciar instituições ({lista.length})
                    </Button>
                  </DialogTrigger>
                  <DialogContent className="max-w-4xl max-h-[85vh] overflow-y-auto">
                    <DialogHeader>
                      <DialogTitle>Instituições da competência</DialogTitle>
                    </DialogHeader>
        <Card>
          <CardHeader className="flex flex-row flex-wrap items-center gap-2 space-y-0">
            <CardTitle className="text-base mr-auto">
              Instituições participantes ({lista.length})
            </CardTitle>
          {podeEditar && (
            <>
              <Select
                value={novoPrestador}
                onValueChange={setNovoPrestador}
                disabled={prestadores.isError}
              >
                <SelectTrigger className="w-64">
                  <SelectValue placeholder="Selecionar prestador" />
                </SelectTrigger>
                <SelectContent>
                  {disponiveis.map((p: any) => (
                    <SelectItem key={p.id} value={p.id}>
                      {p.nome_instituicao}
                    </SelectItem>
                  ))}
                </SelectContent>
              </Select>
              <Button
                size="sm"
                disabled={!novoPrestador || addPart.isPending}
                onClick={() => addPart.mutate()}
              >
                <Plus className="h-4 w-4 mr-1" />
                Incluir
              </Button>
            </>
          )}
        </CardHeader>
        <CardContent>
          {prestadores.isError && (
            <div
              role="alert"
              className="mb-4 rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive"
            >
              Não foi possível carregar os prestadores ativos para inclusão. As instituições já
              vinculadas permanecem abaixo. {(prestadores.error as Error).message}
            </div>
          )}
          {lista.length === 0 ? (
            <p className="text-sm text-muted-foreground py-4 text-center">
              Nenhuma instituição incluída.
            </p>
          ) : (
            <table className="w-full text-sm">
              <thead className="text-left text-xs uppercase text-muted-foreground border-b">
                <tr>
                  <th className="py-2">Instituição</th>
                  <th>Situação</th>
                  <th>Envio</th>
                  <th>Retorno</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {lista.map((p: any) =>
                  (() => {
                    const arquivosPart = (extra.data?.arquivos ?? []).filter(
                      (a: any) => a.participante_id === p.id && a.categoria === "planilha_carga",
                    );
                    const ultimo = arquivosPart.sort((a: any, b: any) =>
                      b.enviado_em.localeCompare(a.enviado_em),
                    )[0];
                    const ocorrencias = (extra.data?.ocorrencias ?? []).filter(
                      (o: any) =>
                        o.participante_id === p.id && (!ultimo || o.arquivo_id === ultimo.id),
                    ).length;
                    const status = statusParticipantePiso(p, Boolean(ultimo), ocorrencias);
                    return (
                      <tr key={p.id} className="border-b last:border-0">
                        <td className="py-2 font-medium">{p.prestadores?.nome_instituicao}</td>
                        <td>
                          <Badge
                            variant={
                              status.tom === "erro"
                                ? "destructive"
                                : status.tom === "sucesso"
                                  ? "default"
                                  : "outline"
                            }
                          >
                            {status.rotulo}
                          </Badge>
                        </td>
                        <td>
                          {p.data_envio
                            ? new Date(p.data_envio + "T12:00").toLocaleDateString("pt-BR")
                            : "—"}
                        </td>
                        <td>
                          {p.data_retorno
                            ? new Date(p.data_retorno + "T12:00").toLocaleDateString("pt-BR")
                            : "—"}
                        </td>
                        <td className="text-right">
                          {podeEditar && (
                            <Button
                              size="icon"
                              variant="ghost"
                              onClick={() =>
                                confirm("Remover instituição?") && delPart.mutate(p.id)
                              }
                            >
                              <Trash2 className="h-4 w-4" />
                            </Button>
                          )}
                        </td>
                      </tr>
                    );
                  })(),
                )}
              </tbody>
            </table>
          )}
        </CardContent>
        </Card>
                  </DialogContent>
                </Dialog>
              )}
              {chavesGrupoPiso(grupoSel).map(n => <div key={n} className={n === 4 ? "mt-6 border-t pt-6" : undefined}>
              <EtapaPiso
                n={n}
                ctx={ctx}
                arquivos={extra.data.arquivos}
                pool={pool.data ?? []}
                cnes={extra.data.cnes}
                feriados={feriados.data ?? []}
                ocorrencias={extra.data.ocorrencias}
                canEdit={podeEditar && c.status !== "encerrada" && (![8, 10].includes(n) || programacaoPronta)}
                usuarioNome={profile?.nome}
                onChange={refresh}
              />
              </div>)}
              <div
                className={`mt-6 rounded-md border p-3 text-sm ${
                  pendenciasSel.length
                    ? "border-destructive/30 bg-destructive/5"
                    : "border-success/30 bg-success/5"
                }`}
              >
                <p className="font-semibold">
                  {pendenciasSel.length
                    ? `Bloqueios para avançar (${pendenciasSel.length})`
                    : etapaFeitaSel && !etapaReconferirSel
                      ? "Etapa concluída"
                      : c.tipo_parcela === "decimo_terceiro" && etapaSel === 2
                        ? "Aguardando conferência do cálculo e da Portaria Federal"
                        : "Validação concluída"}
                </p>
                {pendenciasSel.length ? (
                  <ul className="mt-2 list-disc space-y-1 pl-5 text-xs text-destructive">
                    {pendenciasSel.map((item, indice) => (
                      <li key={`${indice}:${item}`}>{item}</li>
                    ))}
                  </ul>
                ) : (
                  <p className="mt-1 text-xs text-success">
                    {c.tipo_parcela === "decimo_terceiro" && etapaSel === 2 &&
                      !etapaFeitaSel
                      ? "Cálculo e Portaria conferidos. Confirme para seguir aos atos municipais."
                      : "Sem pendências — a etapa está pronta para conclusão."}
                  </p>
                )}
              </div>
              <div className="mt-3 flex flex-wrap items-center gap-3 border-t pt-4">
                <Button
                  variant="outline"
                  disabled={etapasDisponiveis[0]?.n === grupoSel}
                  onClick={() => {
                    const pos=etapasDisponiveis.findIndex(e=>e.n===grupoSel);
                    selecionarEtapa(etapasDisponiveis[Math.max(0,pos-1)].n);
                  }}
                >
                  ← Etapa anterior
                </Button>
                <div className="mr-auto text-[11px] text-muted-foreground">
                  {c.tipo_parcela === "decimo_terceiro" && etapaSel === 2
                    ? "Confira o cálculo por CNES e a Portaria Federal antes de confirmar a Etapa 1."
                    : etapaReconferirSel && c.portaria_conferencia?.bloqueio_financeiro ? "Confira as evidências e os atos já registrados. A reconferência exige confirmação explícita, sem apagar documentos." : "A etapa é concluída automaticamente quando todos os requisitos obrigatórios estiverem completos."}
                </div>
                {c.tipo_parcela === "decimo_terceiro" &&
                  etapaSel === 2 && (!etapaFeitaSel || etapaReconferirSel) && (
                  <Button
                    disabled={!podeEditar || pendenciasSel.length > 0 || toggleEtapa.isPending ||
                      salvarReconferencia.isPending || comp.isFetching || c.status === "encerrada"}
                    onClick={() => toggleEtapa.mutate(2)}
                  >
                    {toggleEtapa.isPending ? "Confirmando…" : "Concluir cálculo e Portaria Federal"}
                  </Button>
                )}
                {(!etapaFeitaSel || etapaReconferirSel) && pendenciasSel.length === 0 &&
                  etapaSel !== 9 && (c.tipo_parcela !== "decimo_terceiro" || etapaSel !== 2) && (
                  <Button
                    disabled={!podeEditar || toggleEtapa.isPending || salvarReconferencia.isPending ||
                      precisaSalvarReconferencia || comp.isFetching || c.status === "encerrada"}
                    onClick={() => toggleEtapa.mutate(etapaSel)}
                  >
                    {etapaReconferirSel ? "Confirmar reconferência" : "Concluir esta etapa"}
                  </Button>
                )}
                {etapaSel === 7 && programacaoPronta && (
                  <div className="flex flex-wrap gap-2">
                    {exigeAnulacao && podeAcessar(10) && <Button variant="outline" onClick={() => selecionarEtapa(10)}>Anulação de empenho →</Button>}
                    {podeAcessar(8) && <Button variant="outline" onClick={() => selecionarEtapa(8)}>Notificação por e-mail →</Button>}
                  </div>
                )}
                {etapaFeitaSel && etapaSel !== 9 && !(etapaSel === 7 && programacaoPronta) && !etapaReconferirSel && (
                  <div className="flex flex-wrap gap-2">
                    {etapaSel === 6 ? (
                      <>
                        <Button onClick={() => selecionarEtapa(7)}>Pagamento →</Button>
                        {podeAcessar(8) && <Button variant="outline" onClick={() => selecionarEtapa(8)}>
                          Notificação por e-mail →
                        </Button>}
                      </>
                    ) : [8, 10].includes(etapaSel) && (!concl["7"] || reconf.includes(7)) ? (
                      <Button onClick={() => selecionarEtapa(7)}>Ir para Pagamento →</Button>
                    ) : (
                      <Button onClick={() => {
                        const pos=etapasDisponiveis.findIndex(e=>e.n===grupoSel);
                        selecionarEtapa(etapasDisponiveis[Math.min(etapasDisponiveis.length-1,pos+1)].n);
                      }}>Próxima etapa →</Button>
                    )}
                  </div>
                )}
              </div>
            </>
          )}
        </CardContent>
      </Card>


    </div>
  );
}
