-- Somente banco descartável fase_k. Completa as tabelas mínimas anteriores e instala as views/contratos reais F1/F2/F3.
DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
DELETE FROM public.emenda_conciliacoes_ne;
ALTER TABLE public.emenda_conciliacoes_ne DROP CONSTRAINT emenda_conciliacoes_ne_pkey,
 ADD COLUMN id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
 ADD COLUMN solicitacao_id uuid NOT NULL,
 ADD COLUMN valor_ne numeric(16,2) NOT NULL, ADD COLUMN total_anulado numeric(16,2) NOT NULL,
 ADD COLUMN total_liberado numeric(16,2) NOT NULL, ADD COLUMN total_pago numeric(16,2) NOT NULL,
 ADD COLUMN competencia_total integer NOT NULL, ADD COLUMN numero_sei text NOT NULL, ADD COLUMN link_sei text NOT NULL,
 ADD COLUMN conferido_por uuid DEFAULT auth.uid(), ADD COLUMN conferido_em timestamptz DEFAULT now(),
 ADD COLUMN modelo_financeiro text, ADD COLUMN total_comprometido numeric(16,2), ADD COLUMN total_pago_liquido numeric(16,2),
 ADD COLUMN total_distribuido numeric(16,2), ADD COLUMN competencias_sem_execucao integer,
 ADD CONSTRAINT emenda_conciliacoes_ne_lancamento_id_key UNIQUE(lancamento_id),
 ADD CONSTRAINT emenda_conciliacoes_ne_solicitacao_id_key UNIQUE(solicitacao_id);
ALTER TABLE public.emenda_solicitacoes ADD COLUMN numero_ne text DEFAULT 'TESTE',
 ADD COLUMN exercicio_ne integer DEFAULT 2026, ADD COLUMN valor_solicitado numeric(16,2) DEFAULT 100;
ALTER TABLE public.emendas ADD COLUMN processo_sei_numero text DEFAULT 'TESTE';
ALTER TABLE public.emenda_lancamento_meses ADD COLUMN parcela_convenio integer DEFAULT 1;
ALTER TABLE public.emenda_liberacoes ADD COLUMN competencia_id uuid;
ALTER TABLE public.emenda_blocos_pagamento ADD COLUMN competencia_id uuid;
ALTER TABLE public.emenda_encerramentos_sem_execucao ADD COLUMN numero_sei text, ADD COLUMN link_sei text, ADD COLUMN justificativa text;
ALTER TABLE public.emenda_fluxo_documentos ADD COLUMN contexto text, ADD COLUMN enviado_em timestamptz,
 ADD COLUMN reaberto_em timestamptz, ADD COLUMN pagamento_id uuid, ADD COLUMN anulacao_id uuid;
ALTER TABLE public.emenda_anulacoes ADD COLUMN solicitacao_id uuid, ADD COLUMN motivo text, ADD COLUMN numero_sei text,
 ADD COLUMN link_sei text, ADD COLUMN processo_principal text;
CREATE TABLE public.emenda_competencias(id uuid PRIMARY KEY, competencia date NOT NULL);
INSERT INTO public.emenda_competencias VALUES('40000000-0000-0000-0000-000000000001','2026-01-01');
CREATE TABLE public.emenda_competencias_filhas(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), emenda_id uuid NOT NULL, solicitacao_id uuid NOT NULL, competencia_id uuid NOT NULL,status text NOT NULL);
INSERT INTO public.emenda_competencias_filhas(emenda_id,solicitacao_id,competencia_id,status)
 SELECT DISTINCT emenda_id,solicitacao_id,competencia_id,'aguardando_liberacao' FROM public.emenda_subempenhos;
GRANT SELECT ON public.emendas,public.emenda_lancamentos,public.emenda_solicitacoes,public.emenda_competencias_filhas,public.emenda_competencias,public.emenda_lancamento_meses,public.emenda_encerramentos_sem_execucao,public.emenda_ne_competencias,public.emenda_anulacoes,public.emenda_fluxo_documentos,public.emenda_conciliacoes_ne TO authenticated;
DROP VIEW public.emenda_f_ne_painel;
-- PACTO / Emendas · Fase B3 — leitura consolidada da NE.
-- Evitar join que multiplica valores ao misturar parcelas, anulações e documentos.
BEGIN;
CREATE VIEW public.emenda_subempenho_resumo
WITH (security_invoker=true)
AS
SELECT
 l.emenda_id, l.id AS lancamento_id, l.status AS status_lancamento,
 s.id AS solicitacao_id, s.numero_ne, s.exercicio_ne, s.valor_solicitado AS valor_solicitado_ne,
 s.valor_ne AS valor_ne_emitida,
 coalesce(an.total_anulado,0)::numeric(16,2) AS total_anulado,
 coalesce(leg.total_liberado,0)::numeric(16,2) AS total_liberado_legado,
 coalesce(sub.total_solicitado_pendente,0)::numeric(16,2) AS total_solicitado_pendente,
 coalesce(sub.total_subempenhado,0)::numeric(16,2) AS total_subempenhado_confirmado,
 coalesce(sub.total_reservado,0)::numeric(16,2) AS total_comprometido_novo,
 coalesce(pag.total_pago_vinculado,0)::numeric(16,2) AS total_pago_vinculado,
 coalesce(sub.quantidade_ativos,0) AS quantidade_subempenhos,
 CASE WHEN coalesce(leg.total_liberado,0)>0 AND coalesce(sub.quantidade_ativos,0)>0
      THEN 'conflito_entre_modelos'
      WHEN coalesce(leg.total_liberado,0)>0 THEN 'modelo_legado'
      WHEN coalesce(sub.quantidade_ativos,0)>0 THEN 'novo_subempenho'
      ELSE 'sem_movimentacao' END AS modelo_financeiro,
 CASE WHEN coalesce(leg.total_liberado,0)>0 AND coalesce(sub.quantidade_ativos,0)>0 THEN NULL
      WHEN s.valor_ne IS NULL THEN NULL
      ELSE (s.valor_ne-coalesce(an.total_anulado,0)-
         CASE WHEN coalesce(leg.total_liberado,0)>0
              THEN leg.total_liberado ELSE coalesce(sub.total_reservado,0) END
      )::numeric(16,2)
 END AS saldo_ne_a_comprometer
FROM public.emenda_lancamentos l
JOIN public.emenda_solicitacoes s ON s.id=l.solicitacao_id
LEFT JOIN LATERAL (
 SELECT sum(a.valor) AS total_anulado FROM public.emenda_anulacoes a
 WHERE a.lancamento_id=l.id
) an ON true
LEFT JOIN LATERAL (
 SELECT sum(x.valor) AS total_liberado FROM public.emenda_liberacoes x
 WHERE x.lancamento_id=l.id
) leg ON true
LEFT JOIN LATERAL (
 SELECT count(*) AS quantidade_ativos,
 sum(CASE WHEN x.status IN ('rascunho','solicitado','em_liquidacao')
          THEN x.valor_solicitado ELSE 0 END) AS total_solicitado_pendente,
 sum(CASE WHEN x.status='subempenhado'
          THEN x.valor_subempenhado ELSE 0 END) AS total_subempenhado,
 sum(CASE WHEN x.status='subempenhado'
          THEN x.valor_subempenhado ELSE x.valor_solicitado END) AS total_reservado
 FROM public.emenda_subempenhos x
 WHERE x.lancamento_id=l.id AND x.status<>'cancelado'
) sub ON true
LEFT JOIN LATERAL (
 SELECT sum(p.valor) AS total_pago_vinculado FROM public.emenda_blocos_pagamento p
 WHERE p.lancamento_id=l.id AND p.subempenho_id IS NOT NULL
) pag ON true;

REVOKE ALL ON public.emenda_subempenho_resumo FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_subempenho_resumo TO authenticated;
COMMIT;

CREATE VIEW public.emenda_f_competencias_painel WITH (security_invoker=true) AS
 SELECT m.emenda_id,
    m.lancamento_id,
    m.competencia_id,
    c.competencia,
    m.parcela_convenio,
    sem.id IS NOT NULL AS declarada_sem_execucao,
    sem.numero_sei AS encerramento_numero_sei,
    sem.link_sei AS encerramento_link_sei,
    COALESCE(alc.alocado, 0::numeric)::numeric(16,2) AS valor_distribuido,
    COALESCE(sub.ativos, 0::bigint) AS subempenhos_ativos,
    COALESCE(sub.pendentes, 0::bigint) AS subempenhos_pendentes,
    COALESCE(sub.confirmados, 0::bigint) AS subempenhos_confirmados,
    COALESCE(sub.nao_conciliados, 0::bigint) AS subempenhos_nao_conciliados,
    COALESCE(sub.valor_comprometido, 0::numeric)::numeric(16,2) AS compromissos_novos,
    COALESCE(sub.pago_liquido, 0::numeric)::numeric(16,2) AS pago_liquido_novo,
    COALESCE(sub.documentos_pendentes, 0::bigint) AS documentos_novos_pendentes,
    COALESCE(lib.valor_liberado, 0::numeric)::numeric(16,2) AS liberado_legado,
    COALESCE(pag.valor_pago, 0::numeric)::numeric(16,2) AS pago_legado,
    COALESCE(doc.total, 0::bigint) AS documentos_legados,
    COALESCE(doc.pendentes, 0::bigint) AS documentos_legados_pendentes,
        CASE
            WHEN sem.id IS NOT NULL THEN
            CASE
                WHEN COALESCE(alc.alocado, 0::numeric) = 0::numeric AND COALESCE(sub.ativos, 0::bigint) = 0 AND COALESCE(lib.valor_liberado, 0::numeric) = 0::numeric AND COALESCE(pag.valor_pago, 0::numeric) = 0::numeric AND COALESCE(doc.total, 0::bigint) = 0 THEN 'sem_execucao'::text
                ELSE 'inconsistente'::text
            END
            WHEN COALESCE(lib.valor_liberado, 0::numeric) > 0::numeric OR COALESCE(pag.valor_pago, 0::numeric) > 0::numeric OR COALESCE(doc.total, 0::bigint) > 0 THEN
            CASE
                WHEN COALESCE(lib.valor_liberado, 0::numeric) > 0::numeric AND lib.valor_liberado = COALESCE(pag.valor_pago, 0::numeric) AND COALESCE(sub.ativos, 0::bigint) = 0 AND COALESCE(doc.pendentes, 0::bigint) = 0 THEN 'executada_legado'::text
                ELSE 'pendente'::text
            END
            WHEN COALESCE(sub.ativos, 0::bigint) > 0 THEN
            CASE
                WHEN sub.confirmados = sub.ativos AND COALESCE(sub.pendentes, 0::bigint) = 0 AND COALESCE(sub.nao_conciliados, 0::bigint) = 0 AND COALESCE(sub.documentos_pendentes, 0::bigint) = 0 AND sub.valor_comprometido = COALESCE(sub.pago_liquido, 0::numeric) THEN 'executada_novo'::text
                ELSE 'pendente'::text
            END
            ELSE 'pendente'::text
        END AS situacao_competencia
   FROM emenda_lancamento_meses m
     JOIN emenda_competencias c ON c.id = m.competencia_id
     LEFT JOIN emenda_encerramentos_sem_execucao sem ON sem.lancamento_id = m.lancamento_id AND sem.competencia_id = m.competencia_id
     LEFT JOIN LATERAL ( SELECT sum(a.valor_alocado) AS alocado
           FROM emenda_ne_competencias a
          WHERE a.lancamento_id = m.lancamento_id AND a.competencia_id = m.competencia_id AND a.status = 'ativa'::text) alc ON true
     LEFT JOIN LATERAL ( SELECT count(*) FILTER (WHERE s.status <> 'cancelado'::text) AS ativos,
            count(*) FILTER (WHERE s.status = ANY (ARRAY['rascunho'::text, 'solicitado'::text, 'em_liquidacao'::text])) AS pendentes,
            count(*) FILTER (WHERE s.status = 'subempenhado'::text) AS confirmados,
            count(*) FILTER (WHERE s.status = 'subempenhado'::text AND NOT COALESCE(p.conciliado, false)) AS nao_conciliados,
            sum(
                CASE
                    WHEN s.status = 'cancelado'::text THEN 0::numeric
                    WHEN s.status = 'subempenhado'::text THEN s.valor_subempenhado
                    ELSE s.valor_solicitado
                END) AS valor_comprometido,
            sum(
                CASE
                    WHEN s.status = 'subempenhado'::text THEN COALESCE(p.valor_pago_liquido, 0::numeric)
                    ELSE 0::numeric
                END) AS pago_liquido,
            ( SELECT count(*) AS count
                   FROM emenda_subempenho_documentos_painel d
                     JOIN emenda_subempenhos s2 ON s2.id = d.subempenho_id
                  WHERE s2.lancamento_id = m.lancamento_id AND s2.competencia_id = m.competencia_id AND s2.status <> 'cancelado'::text AND d.status_documental <> 'concluido'::text) AS documentos_pendentes
           FROM emenda_subempenhos s
             LEFT JOIN emenda_pagamento_subempenhos_painel p ON p.subempenho_id = s.id
          WHERE s.lancamento_id = m.lancamento_id AND s.competencia_id = m.competencia_id) sub ON true
     LEFT JOIN LATERAL ( SELECT sum(l.valor) AS valor_liberado
           FROM emenda_liberacoes l
          WHERE l.lancamento_id = m.lancamento_id AND l.competencia_id = m.competencia_id) lib ON true
     LEFT JOIN LATERAL ( SELECT sum(p.valor) AS valor_pago
           FROM emenda_blocos_pagamento p
          WHERE p.lancamento_id = m.lancamento_id AND p.competencia_id = m.competencia_id) pag ON true
     LEFT JOIN LATERAL ( SELECT count(*) AS total,
            count(*) FILTER (WHERE d.pagamento_id IS NULL OR d.enviado_em IS NULL) AS pendentes
           FROM emenda_fluxo_documentos d
          WHERE d.lancamento_id = m.lancamento_id AND d.contexto = ('lib:'::text || m.competencia_id::text)) doc ON true;
CREATE VIEW public.emenda_f_ne_painel WITH (security_invoker=true) AS
 SELECT l.emenda_id,
    l.id AS lancamento_id,
    s.id AS solicitacao_id,
    s.numero_ne,
    s.exercicio_ne,
    s.status AS status_ne,
    s.valor_ne AS valor_ne_emitida,
    COALESCE(a.total_anulado, 0::numeric)::numeric(16,2) AS total_anulado,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric))::numeric(16,2) AS ne_liquida,
    COALESCE(b.total_liberado_legado, 0::numeric)::numeric(16,2) AS liberacoes_legadas,
    COALESCE(b.total_comprometido_novo, 0::numeric)::numeric(16,2) AS compromissos_novos,
    COALESCE(b.total_subempenhado_confirmado, 0::numeric)::numeric(16,2) AS subempenhos_confirmados_valor,
    COALESCE(alc.total, 0::numeric)::numeric(16,2) AS distribuido_competencias,
    COALESCE(comp.valor_pago_novo, 0::numeric)::numeric(16,2) AS pago_liquido_novo,
    COALESCE(comp.valor_pago_legado, 0::numeric)::numeric(16,2) AS pago_legado,
    COALESCE(comp.total_competencias, 0::bigint) AS total_competencias,
    COALESCE(comp.competencias_sem_execucao, 0::bigint) AS competencias_sem_execucao,
    COALESCE(comp.competencias_executadas, 0::bigint) AS competencias_executadas,
    COALESCE(comp.competencias_pendentes, 0::bigint) AS competencias_pendentes,
    COALESCE(comp.documentos_pendentes, 0::numeric)::bigint AS documentos_pendentes,
    COALESCE(comp.subempenhos_pendentes, 0::numeric)::bigint AS subempenhos_pendentes,
    COALESCE(comp.subempenhos_nao_conciliados, 0::numeric)::bigint AS subempenhos_nao_conciliados,
    b.modelo_financeiro,
    COALESCE(conc.id IS NOT NULL, false) AS conciliada,
    conc.numero_sei AS conciliacao_numero_sei,
    conc.link_sei AS conciliacao_link_sei,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) - GREATEST(COALESCE(comp.total_protegido, 0::numeric), COALESCE(alc.total, 0::numeric), COALESCE(b.total_liberado_legado, 0::numeric), COALESCE(b.total_comprometido_novo, 0::numeric)))::numeric(16,2) AS saldo_disponivel_anular,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END)::numeric(16,2) AS saldo_a_anular_fechamento,
    (
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN COALESCE(comp.valor_pago_legado, 0::numeric)
            ELSE COALESCE(comp.valor_pago_novo, 0::numeric)
        END)::numeric(16,2) AS saldo_de_pagamentos_pendentes,
    COALESCE(comp.total_competencias, 0::bigint) > 0 AND COALESCE(comp.competencias_pendentes, 0::bigint) = 0 AND COALESCE(comp.documentos_pendentes, 0::numeric) = 0::numeric AND COALESCE(comp.subempenhos_pendentes, 0::numeric) = 0::numeric AND COALESCE(comp.subempenhos_nao_conciliados, 0::numeric) = 0::numeric AND COALESCE(b.modelo_financeiro, 'sem_movimentacao'::text) <> 'conflito_entre_modelos'::text AND NOT COALESCE(doc.ne_pendente, false) AND NOT COALESCE(doc.anulacao_pendente, false) AND (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END) = 0::numeric AND (
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN COALESCE(comp.valor_pago_legado, 0::numeric)
            ELSE COALESCE(comp.valor_pago_novo, 0::numeric)
        END) = 0::numeric AND GREATEST(COALESCE(comp.total_protegido, 0::numeric), COALESCE(alc.total, 0::numeric)) <=
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END AS pronta_conciliar,
    COALESCE(doc.ne_pendente, false) AS ne_documental_pendente,
    COALESCE(doc.anulacao_pendente, false) AS anulacao_documental_pendente,
    true AS fase_i_ativa
   FROM emenda_lancamentos l
     JOIN emenda_solicitacoes s ON s.id = l.solicitacao_id
     LEFT JOIN emenda_subempenho_resumo b ON b.solicitacao_id = s.id
     LEFT JOIN public.emenda_conciliacoes_ne conc ON conc.lancamento_id = l.id
     LEFT JOIN LATERAL ( SELECT sum(x.valor) AS total_anulado
           FROM emenda_anulacoes x
          WHERE x.lancamento_id = l.id) a ON true
     LEFT JOIN LATERAL ( SELECT sum(x.valor_alocado) AS total
           FROM emenda_ne_competencias x
          WHERE x.lancamento_id = l.id AND x.status = 'ativa'::text) alc ON true
     LEFT JOIN LATERAL ( SELECT count(*) AS total_competencias,
            sum(GREATEST(x.valor_distribuido, x.compromissos_novos)) AS total_protegido,
            count(*) FILTER (WHERE x.situacao_competencia = 'sem_execucao'::text) AS competencias_sem_execucao,
            count(*) FILTER (WHERE x.situacao_competencia = ANY (ARRAY['executada_novo'::text, 'executada_legado'::text])) AS competencias_executadas,
            count(*) FILTER (WHERE x.situacao_competencia = ANY (ARRAY['pendente'::text, 'inconsistente'::text])) AS competencias_pendentes,
            sum(x.documentos_novos_pendentes + x.documentos_legados_pendentes) AS documentos_pendentes,
            sum(x.subempenhos_pendentes) AS subempenhos_pendentes,
            sum(x.subempenhos_nao_conciliados) AS subempenhos_nao_conciliados,
            sum(x.pago_liquido_novo) AS valor_pago_novo,
            sum(x.pago_legado) AS valor_pago_legado
           FROM emenda_f_competencias_painel x
          WHERE x.lancamento_id = l.id) comp ON true
     LEFT JOIN LATERAL ( SELECT bool_or(d.contexto = 'ne'::text AND d.reaberto_em IS NOT NULL) AS ne_pendente,
            bool_or(d.contexto = 'anulacao'::text AND d.enviado_em IS NOT NULL AND d.anulacao_id IS NULL) AS anulacao_pendente
           FROM emenda_fluxo_documentos d
          WHERE d.lancamento_id = l.id) doc ON true;

GRANT SELECT ON public.emenda_f_competencias_painel,public.emenda_f_ne_painel TO authenticated;
CREATE OR REPLACE FUNCTION public.emenda_anular_residual(p_lancamento uuid, p_valor numeric, p_justificativa text, p_numero_sei text, p_link_sei text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 em public.emendas%ROWTYPE; ne public.emenda_f_ne_painel%ROWTYPE; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para anular NE.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 SELECT * INTO em FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL OR
  EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE indisponível para anulação.' USING ERRCODE='23514'; END IF;
 IF nullif(btrim(coalesce(em.processo_sei_numero,'')),'') IS NULL
 THEN RAISE EXCEPTION 'Informe o processo SEI principal no cadastro da emenda.'
  USING ERRCODE='23514'; END IF;
 IF p_valor IS NULL OR p_valor<=0 OR p_valor<>round(p_valor,2)
 OR length(btrim(coalesce(p_justificativa,'')))<10
 OR nullif(btrim(coalesce(p_numero_sei,'')),'') IS NULL
 OR coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Valor positivo, justificativa e documento SEI são obrigatórios.'
  USING ERRCODE='23514'; END IF;
 SELECT * INTO ne FROM public.emenda_f_ne_painel WHERE lancamento_id=p_lancamento;
 IF ne.solicitacao_id IS NULL OR ne.valor_ne_emitida IS NULL OR ne.status_ne<>'emitida'
 THEN RAISE EXCEPTION 'NE não emitida ou não localizada.' USING ERRCODE='23514'; END IF;
 IF ne.modelo_financeiro='conflito_entre_modelos' OR ne.saldo_disponivel_anular<0
 THEN RAISE EXCEPTION 'Conflito de modelos ou saldo da NE inconsistente.'
  USING ERRCODE='23514'; END IF;
 IF p_valor>ne.saldo_disponivel_anular
 THEN RAISE EXCEPTION
  'Anulação excede saldo livre de compromissos e distribuições. Reduza primeiro a distribuição não utilizada.'
  USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_anulacoes
 (emenda_id,lancamento_id,solicitacao_id,valor,motivo,
  numero_sei,link_sei,processo_principal)
 VALUES(lan.emenda_id,lan.id,lan.solicitacao_id,p_valor,btrim(p_justificativa),
  btrim(p_numero_sei),btrim(p_link_sei),em.processo_sei_numero)
 RETURNING id INTO novo;
 RETURN novo;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_bloquear_movimento_conciliado()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne
  WHERE lancamento_id=(to_jsonb(NEW)->>'lancamento_id')::uuid)
 THEN RAISE EXCEPTION 'Nota conciliada e encerrada: novos movimentos proibidos.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;$function$;
CREATE OR REPLACE FUNCTION public.emenda_c_guard_ne_distribuida()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF ROW(NEW.numero_ne,NEW.exercicio_ne,NEW.valor_ne,NEW.status)
   IS DISTINCT FROM ROW(OLD.numero_ne,OLD.exercicio_ne,OLD.valor_ne,OLD.status)
   AND EXISTS(SELECT 1 FROM public.emenda_ne_competencias x
    WHERE x.solicitacao_id=NEW.id AND x.status='ativa')
 THEN
  IF NOT (NEW.numero_ne IS NOT DISTINCT FROM OLD.numero_ne
    AND NEW.exercicio_ne IS NOT DISTINCT FROM OLD.exercicio_ne
    AND NEW.valor_ne IS NOT DISTINCT FROM OLD.valor_ne
    AND OLD.status='emitida' AND NEW.status='encerrada'
    AND EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c
     WHERE c.solicitacao_id=NEW.id))
  THEN RAISE EXCEPTION
   'NE com distribuição ativa: alteração não permitida sem conciliação formal.'
   USING ERRCODE='23514'; END IF;
 END IF;
 RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_conciliar_encerrar_ne(p_lancamento uuid, p_numero_sei text, p_link_sei text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 f public.emenda_f_ne_painel%ROWTYPE; novo uuid;
 total_comprometido numeric; total_pago numeric;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para conciliar NE.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE indisponível para conciliação ou já encerrada.'
   USING ERRCODE='23514'; END IF;
 IF nullif(btrim(coalesce(p_numero_sei,'')),'') IS NULL OR
  coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Informe número e link SEI da conciliação.' USING ERRCODE='23514'; END IF;
 SELECT * INTO f FROM public.emenda_f_ne_painel WHERE lancamento_id=p_lancamento;
 IF f.solicitacao_id IS NULL OR f.status_ne<>'emitida' OR NOT coalesce(f.pronta_conciliar,false)
 THEN RAISE EXCEPTION
  'NE não conciliável: verifique competências sem execução, documentos, subempenhos, pagamentos, distribuição e residual.'
  USING ERRCODE='23514'; END IF;
 total_comprometido:=CASE WHEN f.liberacoes_legadas>0 THEN f.liberacoes_legadas
  ELSE f.compromissos_novos END;
 total_pago:=CASE WHEN f.liberacoes_legadas>0 THEN f.pago_legado
  ELSE f.pago_liquido_novo END;
 INSERT INTO public.emenda_conciliacoes_ne
 (emenda_id,lancamento_id,solicitacao_id,valor_ne,total_anulado,
  total_liberado,total_pago,competencia_total,numero_sei,link_sei,
  modelo_financeiro,total_comprometido,total_pago_liquido,total_distribuido,
  competencias_sem_execucao)
 VALUES(f.emenda_id,f.lancamento_id,f.solicitacao_id,f.valor_ne_emitida,f.total_anulado,
  f.liberacoes_legadas,total_pago,f.total_competencias,btrim(p_numero_sei),
  btrim(p_link_sei),f.modelo_financeiro,total_comprometido,total_pago,
  f.distribuido_competencias,f.competencias_sem_execucao)
 RETURNING id INTO novo;
 UPDATE public.emenda_competencias_filhas SET status='concluida'
 WHERE solicitacao_id=f.solicitacao_id
  AND EXISTS(SELECT 1 FROM public.emenda_lancamento_meses m
   WHERE m.lancamento_id=f.lancamento_id AND m.competencia_id=emenda_competencias_filhas.competencia_id)
  AND status<>'sem_execucao';
 UPDATE public.emenda_solicitacoes SET status='encerrada'
 WHERE id=f.solicitacao_id;
 RETURN novo;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_encerrar_competencia_sem_execucao(p_lancamento uuid, p_competencia uuid, p_justificativa text, p_numero text, p_link text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 comp public.emenda_f_competencias_painel%ROWTYPE;
 anterior uuid; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para encerrar competência.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'Emita a NE antes de encerrar competência; NE já encerrada não admite alteração.'
  USING ERRCODE='23514'; END IF;
 IF length(btrim(coalesce(p_justificativa,'')))<10
  OR nullif(btrim(coalesce(p_numero,'')),'') IS NULL
  OR coalesce(p_link,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Encerramento sem execução exige justificativa e documento SEI.'
  USING ERRCODE='23514'; END IF;
 SELECT id INTO anterior FROM public.emenda_encerramentos_sem_execucao
 WHERE lancamento_id=p_lancamento AND competencia_id=p_competencia;
 IF anterior IS NOT NULL THEN RETURN anterior; END IF;
 SELECT * INTO comp FROM public.emenda_f_competencias_painel
 WHERE lancamento_id=p_lancamento AND competencia_id=p_competencia;
 IF comp.competencia_id IS NULL THEN RAISE EXCEPTION 'Competência fora da NE.'
  USING ERRCODE='23514'; END IF;
 IF comp.valor_distribuido<>0 OR comp.subempenhos_ativos<>0
  OR comp.liberado_legado<>0 OR comp.pago_legado<>0
  OR comp.documentos_legados<>0
 THEN RAISE EXCEPTION
  'Competência possui distribuição, subempenho, liberação ou documento: não é sem execução. Regularize os registros antes.'
  USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_encerramentos_sem_execucao
 (emenda_id,lancamento_id,competencia_id,justificativa,numero_sei,link_sei)
 VALUES(lan.emenda_id,p_lancamento,p_competencia,btrim(p_justificativa),
  btrim(p_numero),btrim(p_link)) RETURNING id INTO novo;
 UPDATE public.emenda_competencias_filhas SET status='sem_execucao'
 WHERE solicitacao_id=lan.solicitacao_id AND competencia_id=p_competencia;
 RETURN novo;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_f_conciliacao_validar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE f public.emenda_f_ne_painel%ROWTYPE; compromisso numeric; pago numeric;
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 SELECT * INTO f FROM public.emenda_f_ne_painel WHERE lancamento_id=NEW.lancamento_id;
 IF f.solicitacao_id IS NULL OR f.solicitacao_id<>NEW.solicitacao_id
 OR NOT coalesce(f.pronta_conciliar,false) THEN
  RAISE EXCEPTION 'Não é permitido conciliar NE com pendências financeiras ou documentais.'
   USING ERRCODE='23514'; END IF;
 compromisso:=CASE WHEN f.liberacoes_legadas>0 THEN f.liberacoes_legadas
  ELSE f.compromissos_novos END;
 pago:=CASE WHEN f.liberacoes_legadas>0 THEN f.pago_legado ELSE f.pago_liquido_novo END;
 IF ROW(NEW.valor_ne,NEW.total_anulado,NEW.total_liberado,NEW.total_pago,NEW.competencia_total,
        NEW.modelo_financeiro,NEW.total_comprometido,NEW.total_pago_liquido,
        NEW.total_distribuido,NEW.competencias_sem_execucao)
 IS DISTINCT FROM
 ROW(f.valor_ne_emitida,f.total_anulado,f.liberacoes_legadas,pago,f.total_competencias,
     f.modelo_financeiro,compromisso,pago,f.distribuido_competencias,f.competencias_sem_execucao)
 THEN RAISE EXCEPTION 'Valores da conciliação devem reproduzir a fotografia financeira atual.'
  USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_f_evidencia_fechamento_imutavel()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 RAISE EXCEPTION 'Ato financeiro documentado é imutável; eventual correção exige procedimento próprio.'
 USING ERRCODE='23514';
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_f_guard_movimento_ne_fechada()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE lanc uuid; sub uuid; em uuid;
BEGIN
 IF TG_OP='DELETE' THEN
  RAISE EXCEPTION 'Excluir registros de execução financeira é proibido.'
   USING ERRCODE='23514';
 END IF;
 IF TG_TABLE_NAME IN
 ('emenda_ne_competencias','emenda_anulacoes','emenda_liberacoes',
  'emenda_blocos_pagamento','emenda_encerramentos_sem_execucao') THEN
  lanc:=NEW.lancamento_id;
 ELSIF TG_TABLE_NAME='emenda_subempenhos' THEN
  lanc:=NEW.lancamento_id;
 ELSE
  sub:=NEW.subempenho_id;
  SELECT s.lancamento_id INTO lanc FROM public.emenda_subempenhos s
   WHERE s.id=sub;
 END IF;
 IF lanc IS NULL THEN RAISE EXCEPTION 'Lançamento financeiro não identificado.'
  USING ERRCODE='23514'; END IF;
 SELECT l.emenda_id INTO em FROM public.emenda_lancamentos l WHERE l.id=lanc;
 IF em IS NULL THEN RAISE EXCEPTION 'Lançamento não encontrado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=em FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=lanc)
 THEN RAISE EXCEPTION 'NE conciliada e encerrada: movimentos financeiros proibidos.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_ne_competencias' AND NEW.status='ativa'
  AND EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao e
   WHERE e.lancamento_id=lanc AND e.competencia_id=NEW.competencia_id)
 THEN RAISE EXCEPTION
  'Competência encerrada sem execução não pode receber distribuição ativa.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_liberacoes'
  AND EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao e
   WHERE e.lancamento_id=lanc AND e.competencia_id=NEW.competencia_id)
 THEN RAISE EXCEPTION
  'Competência encerrada sem execução não pode receber liberação.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_encerramentos_sem_execucao' THEN
  IF EXISTS(SELECT 1 FROM public.emenda_subempenhos s WHERE s.lancamento_id=lanc
   AND s.competencia_id=NEW.competencia_id AND s.status<>'cancelado')
   OR EXISTS(SELECT 1 FROM public.emenda_liberacoes l WHERE l.lancamento_id=lanc
    AND l.competencia_id=NEW.competencia_id)
   OR EXISTS(SELECT 1 FROM public.emenda_ne_competencias a
    WHERE a.lancamento_id=lanc AND a.competencia_id=NEW.competencia_id AND a.status='ativa')
   OR EXISTS(SELECT 1 FROM public.emenda_fluxo_documentos d WHERE d.lancamento_id=lanc
    AND d.contexto='lib:'||NEW.competencia_id::text)
  THEN RAISE EXCEPTION
   'Encerramento sem execução incompatível com movimentação ou documento existente.'
   USING ERRCODE='23514'; END IF;
 END IF;
 RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_fluxo_validar(p_lancamento uuid, p_contexto text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE l public.emenda_lancamentos%ROWTYPE; ator uuid:=auth.uid(); c uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão.' USING ERRCODE='42501'; END IF;
 SELECT * INTO l FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND OR l.excluido_em IS NOT NULL THEN RAISE EXCEPTION 'Lançamento indisponível.'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=l.emenda_id FOR UPDATE;
 IF p_contexto='ne' THEN
  IF l.status NOT IN ('formalizado','emitido') THEN RAISE EXCEPTION 'Solicitação deve estar formalizada.'; END IF;
 ELSIF p_contexto='anulacao' THEN
  IF l.status<>'emitido' THEN RAISE EXCEPTION 'NE não emitida.'; END IF;
 ELSIF p_contexto LIKE 'lib:%' THEN
  IF l.status<>'emitido' THEN RAISE EXCEPTION 'NE não emitida.'; END IF;
  BEGIN c:=substring(p_contexto,5)::uuid; EXCEPTION WHEN invalid_text_representation THEN
   RAISE EXCEPTION 'Competência inválida.'; END;
  IF NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses WHERE lancamento_id=p_lancamento AND competencia_id=c)
  THEN RAISE EXCEPTION 'Competência fora do lançamento.'; END IF;
 ELSE RAISE EXCEPTION 'Contexto desconhecido.'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE encerrada; edição proibida.'; END IF;
 RETURN l.emenda_id;
END;$function$;
CREATE OR REPLACE FUNCTION public.emenda_guard_ne_subempenhada()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF EXISTS(
  SELECT 1 FROM public.emenda_subempenhos s
  WHERE s.solicitacao_id=NEW.id AND s.status<>'cancelado'
 ) AND (
  ROW(NEW.numero_ne,NEW.exercicio_ne,NEW.valor_ne,NEW.status) IS DISTINCT FROM
  ROW(OLD.numero_ne,OLD.exercicio_ne,OLD.valor_ne,OLD.status)
 ) THEN RAISE EXCEPTION 'NE com subempenhos: alterações exigem retificação controlada.'
  USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.emenda_ne_competencia_validar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
 l public.emenda_lancamentos%ROWTYPE;
 ne public.emenda_solicitacoes%ROWTYPE;
 anuladas numeric(16,2);
 demais numeric(16,2);
 reservado_competencia numeric(16,2);
BEGIN
 IF TG_OP='DELETE' THEN
  RAISE EXCEPTION 'Distribuição da NE não pode ser apagada. Utilize cancelamento documentado.'
   USING ERRCODE='23514';
 END IF;
 IF TG_OP='UPDATE' THEN
  IF ROW(NEW.emenda_id,NEW.lancamento_id,NEW.solicitacao_id,NEW.competencia_id,
         NEW.registrado_por,NEW.registrado_em)
    IS DISTINCT FROM
     ROW(OLD.emenda_id,OLD.lancamento_id,OLD.solicitacao_id,OLD.competencia_id,
         OLD.registrado_por,OLD.registrado_em)
  THEN RAISE EXCEPTION 'Identidade da distribuição é imutável.' USING ERRCODE='23514'; END IF;
  IF OLD.status='cancelada' AND NEW.status<>'ativa' THEN
   RAISE EXCEPTION 'Distribuição cancelada somente admite reativação formal.' USING ERRCODE='23514';
  END IF;
  IF NEW.status NOT IN ('ativa','cancelada') OR
     (NEW.valor_alocado IS DISTINCT FROM OLD.valor_alocado OR NEW.status IS DISTINCT FROM OLD.status)
     AND length(btrim(coalesce(NEW.motivo_revisao,'')))<10
  THEN RAISE EXCEPTION 'Alteração ou cancelamento exige justificativa de pelo menos 10 caracteres.'
   USING ERRCODE='23514'; END IF;
 END IF;

 PERFORM 1 FROM public.emendas e
 WHERE e.id=NEW.emenda_id AND e.situacao IN ('cadastrada','ativa')
 FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Emenda indisponível para distribuição.' USING ERRCODE='23514'; END IF;

 SELECT * INTO l FROM public.emenda_lancamentos WHERE id=NEW.lancamento_id;
 SELECT * INTO ne FROM public.emenda_solicitacoes WHERE id=NEW.solicitacao_id;
 IF l.id IS NULL OR ne.id IS NULL OR l.emenda_id<>NEW.emenda_id
    OR l.solicitacao_id IS DISTINCT FROM ne.id
    OR l.status<>'emitido' OR l.excluido_em IS NOT NULL
    OR ne.emenda_id<>NEW.emenda_id OR ne.status<>'emitida'
    OR ne.numero_ne IS NULL OR ne.valor_ne IS NULL
 THEN RAISE EXCEPTION 'Distribuição exige NE emitida no lançamento informado.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne x WHERE x.lancamento_id=l.id)
    OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses x
      WHERE x.lancamento_id=l.id AND x.competencia_id=NEW.competencia_id)
 THEN RAISE EXCEPTION 'Competência não pertence ao lançamento ou NE já conciliada.'
  USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_liberacoes x WHERE x.lancamento_id=l.id) THEN
  RAISE EXCEPTION 'Execução legada existente: conciliação necessária antes de distribuir esta NE.'
   USING ERRCODE='23514';
 END IF;

 SELECT coalesce(sum(x.valor),0) INTO anuladas FROM public.emenda_anulacoes x
 WHERE x.lancamento_id=l.id;
 SELECT coalesce(sum(greatest(r,c)),0)
 INTO demais
 FROM (
  SELECT movimentos.competencia_id,sum(movimentos.reservado) AS r,sum(movimentos.comprometido) AS c
  FROM (
   SELECT x.competencia_id,x.valor_alocado AS reservado,0::numeric AS comprometido
   FROM public.emenda_ne_competencias x
   WHERE x.lancamento_id=NEW.lancamento_id AND x.status='ativa'
   UNION ALL
   SELECT x.competencia_id,0::numeric,CASE WHEN x.status='subempenhado'
    THEN x.valor_subempenhado ELSE x.valor_solicitado END
   FROM public.emenda_subempenhos x
   WHERE x.lancamento_id=NEW.lancamento_id AND x.status<>'cancelado'
  ) movimentos
  WHERE movimentos.competencia_id<>NEW.competencia_id
  GROUP BY movimentos.competencia_id
 ) protecao;
 SELECT coalesce(sum(CASE WHEN x.status='subempenhado'
                          THEN x.valor_subempenhado ELSE x.valor_solicitado END),0)
 INTO reservado_competencia
 FROM public.emenda_subempenhos x
 WHERE x.solicitacao_id=ne.id AND x.competencia_id=NEW.competencia_id
   AND x.status<>'cancelado';

 IF NEW.status='cancelada' THEN
  IF reservado_competencia>0 THEN
   RAISE EXCEPTION 'Não é possível cancelar distribuição com subempenhos ativos.'
    USING ERRCODE='23514'; END IF;
  RETURN NEW;
 END IF;
 IF NEW.valor_alocado<>round(NEW.valor_alocado,2) THEN
  RAISE EXCEPTION 'Valor de distribuição deve ter precisão de centavos.'
   USING ERRCODE='23514'; END IF;
 IF NEW.valor_alocado<reservado_competencia THEN
  RAISE EXCEPTION 'Distribuição inferior aos compromissos da competência (solicitados e confirmados).'
   USING ERRCODE='23514'; END IF;
 IF demais+NEW.valor_alocado>ne.valor_ne-anuladas THEN
  RAISE EXCEPTION 'Reserva e compromissos das demais competências ultrapassariam a NE líquida.'
   USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;
CREATE TRIGGER guard_f_distribuicao_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_ne_competencias
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_anulacoes_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_anulacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_liberacoes_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_liberacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_legado_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_blocos_pagamento
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_sem_execucao_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_encerramentos_sem_execucao
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_subempenho_fechamento
 BEFORE INSERT OR UPDATE ON public.emenda_subempenhos
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_parcelas_fechamento
 BEFORE INSERT ON public.emenda_pagamento_parcelas
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_prog_fechamento
 BEFORE INSERT ON public.emenda_pagamento_programacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_comp_fechamento
 BEFORE INSERT ON public.emenda_pagamento_comprovantes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_ajuste_fechamento
 BEFORE INSERT ON public.emenda_pagamento_ajustes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_ret_fechamento
 BEFORE INSERT ON public.emenda_pagamento_retificacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_pag_conc_fechamento
 BEFORE INSERT ON public.emenda_pagamento_conciliacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_guard_movimento_ne_fechada();
CREATE TRIGGER guard_f_anulacao_imutavel BEFORE UPDATE OR DELETE
 ON public.emenda_anulacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_f_evidencia_fechamento_imutavel();
CREATE TRIGGER guard_f_sem_exec_imutavel BEFORE UPDATE OR DELETE
 ON public.emenda_encerramentos_sem_execucao
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_evidencia_fechamento_imutavel();
CREATE TRIGGER guard_f_conc_immut BEFORE UPDATE OR DELETE
 ON public.emenda_conciliacoes_ne FOR EACH ROW EXECUTE FUNCTION public.emenda_f_evidencia_fechamento_imutavel();
CREATE TRIGGER guard_f_conciliacao_validar
 BEFORE INSERT ON public.emenda_conciliacoes_ne
 FOR EACH ROW EXECUTE FUNCTION public.emenda_f_conciliacao_validar();
-- Valor de emissão já definido na massa de testes, antes da instalação das travas.
UPDATE public.emenda_solicitacoes SET valor_ne=100 WHERE id='30000000-0000-0000-0000-000000000004';
CREATE TRIGGER guard_emenda_c_ne_distribuida BEFORE UPDATE OF numero_ne,exercicio_ne,valor_ne,status ON public.emenda_solicitacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_c_guard_ne_distribuida();
CREATE TRIGGER guard_emenda_ne_subempenhada BEFORE UPDATE OF numero_ne,exercicio_ne,valor_ne,status ON public.emenda_solicitacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_guard_ne_subempenhada();
