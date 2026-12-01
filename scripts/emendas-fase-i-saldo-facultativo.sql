-- PACTO · Emendas · Fase I · implantação manual controlada
-- Não é replay de migrations. Executar uma vez, no banco correto, em janela sem operações.
-- Nenhuma alteração de registros; falha em qualquer verificação cancela a transação.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
LOCK TABLE public.emendas,public.emenda_lancamentos,public.emenda_solicitacoes,
 public.emenda_lancamento_meses,public.emenda_ne_competencias,public.emenda_subempenhos,
 public.emenda_anulacoes,public.emenda_liberacoes,public.emenda_conciliacoes_ne,
 public.emenda_encerramentos_sem_execucao IN SHARE ROW EXCLUSIVE MODE;
DO $pre$
BEGIN
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_c_guard_anulacao_distribuicao()'::regprocedure)) IS DISTINCT FROM '89474c47ed7a62409fc31e207ff69934'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_c_guard_subempenho_distribuicao()'::regprocedure)) IS DISTINCT FROM 'bc970212cc4ae22e4c8080c196bd42d5'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_ne_competencia_validar()'::regprocedure)) IS DISTINCT FROM '0e82fc29fb5375d98865bef01b7fbeb9'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_validar()'::regprocedure)) IS DISTINCT FROM 'f76fa95d2bb50cc1b3b78534eb040036'
 OR md5(pg_get_viewdef('public.emenda_f_ne_painel'::regclass,true)) IS DISTINCT FROM '1271161c9564d7b71e9db4d8f6a35012'
 OR md5(pg_get_viewdef('public.emenda_f_competencias_painel'::regclass,true)) IS DISTINCT FROM '99dd653aeed6dc703e7ac43e18af2094'
 THEN RAISE EXCEPTION 'Pré-condição Fase I divergente ou já aplicada. Não reaplicar; conferir contratos.'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_f_ne_painel
  WHERE modelo_financeiro='conflito_entre_modelos' OR saldo_disponivel_anular<0)
 THEN RAISE EXCEPTION 'Há inconsistência financeira anterior. Não implantar antes de conciliar.'; END IF;
END;
$pre$;

CREATE OR REPLACE FUNCTION public.emenda_ne_competencia_validar()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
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
$body$;

CREATE OR REPLACE FUNCTION public.emenda_c_guard_subempenho_distribuicao()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
DECLARE teto numeric; comprometido numeric; valor_novo numeric; demais numeric; liquida numeric;
BEGIN
 IF NEW.status='cancelado' THEN RETURN NEW; END IF;
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 SELECT s.valor_ne-coalesce((SELECT sum(a.valor) FROM public.emenda_anulacoes a
   WHERE a.lancamento_id=NEW.lancamento_id),0) INTO liquida
 FROM public.emenda_solicitacoes s JOIN public.emenda_lancamentos l ON l.solicitacao_id=s.id
 WHERE l.id=NEW.lancamento_id AND s.id=NEW.solicitacao_id AND s.emenda_id=NEW.emenda_id;
 SELECT valor_alocado INTO teto FROM public.emenda_ne_competencias
 WHERE solicitacao_id=NEW.solicitacao_id AND lancamento_id=NEW.lancamento_id
 AND competencia_id=NEW.competencia_id AND status='ativa';
 SELECT coalesce(sum(CASE WHEN x.status='subempenhado'
  THEN x.valor_subempenhado ELSE x.valor_solicitado END),0) INTO comprometido
 FROM public.emenda_subempenhos x WHERE x.lancamento_id=NEW.lancamento_id
 AND x.competencia_id=NEW.competencia_id AND x.id<>NEW.id AND x.status<>'cancelado';
 valor_novo:=CASE WHEN NEW.status='subempenhado' THEN NEW.valor_subempenhado ELSE NEW.valor_solicitado END;
 IF teto IS NOT NULL AND comprometido+valor_novo>teto THEN
  RAISE EXCEPTION 'Valor supera a reserva ativa desta competência. Revise o limite facultativo.'
   USING ERRCODE='23514'; END IF;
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
 IF liquida IS NULL OR valor_novo IS NULL OR
    demais+greatest(coalesce(teto,0),comprometido+valor_novo)>liquida THEN
  RAISE EXCEPTION 'Saldo insuficiente na NE após proteger reservas e compromissos de todas as competências.'
   USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$body$;

CREATE OR REPLACE FUNCTION public.emenda_c_guard_anulacao_distribuicao()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
DECLARE ne_total numeric(16,2); ja_anulado numeric(16,2); distribuido numeric(16,2);
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 SELECT s.valor_ne INTO ne_total
 FROM public.emenda_lancamentos l
 JOIN public.emenda_solicitacoes s ON s.id=l.solicitacao_id
 WHERE l.id=NEW.lancamento_id AND l.emenda_id=NEW.emenda_id;
 SELECT coalesce(sum(a.valor),0) INTO ja_anulado
 FROM public.emenda_anulacoes a
 WHERE a.lancamento_id=NEW.lancamento_id AND a.id<>NEW.id;
 SELECT coalesce(sum(greatest(r,c)),0)
 INTO distribuido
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
  GROUP BY movimentos.competencia_id
 ) protecao;
 IF ne_total IS NULL OR ja_anulado+NEW.valor+distribuido>ne_total THEN
  RAISE EXCEPTION 'Anulação exigiria rever primeiro a distribuição das competências.'
   USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$body$;

CREATE OR REPLACE VIEW public.emenda_f_ne_painel
WITH (security_invoker=true) AS
SELECT l.emenda_id,l.id AS lancamento_id,s.id AS solicitacao_id,
 s.numero_ne,s.exercicio_ne,s.status AS status_ne,
 s.valor_ne AS valor_ne_emitida,
 coalesce(a.total_anulado,0)::numeric(16,2) AS total_anulado,
 (s.valor_ne-coalesce(a.total_anulado,0))::numeric(16,2) AS ne_liquida,
 coalesce(b.total_liberado_legado,0)::numeric(16,2) AS liberacoes_legadas,
 coalesce(b.total_comprometido_novo,0)::numeric(16,2) AS compromissos_novos,
 coalesce(b.total_subempenhado_confirmado,0)::numeric(16,2) AS subempenhos_confirmados_valor,
 coalesce(alc.total,0)::numeric(16,2) AS distribuido_competencias,
 coalesce(comp.valor_pago_novo,0)::numeric(16,2) AS pago_liquido_novo,
 coalesce(comp.valor_pago_legado,0)::numeric(16,2) AS pago_legado,
 coalesce(comp.total_competencias,0)::bigint AS total_competencias,
 coalesce(comp.competencias_sem_execucao,0)::bigint AS competencias_sem_execucao,
 coalesce(comp.competencias_executadas,0)::bigint AS competencias_executadas,
 coalesce(comp.competencias_pendentes,0)::bigint AS competencias_pendentes,
 coalesce(comp.documentos_pendentes,0)::bigint AS documentos_pendentes,
 coalesce(comp.subempenhos_pendentes,0)::bigint AS subempenhos_pendentes,
 coalesce(comp.subempenhos_nao_conciliados,0)::bigint AS subempenhos_nao_conciliados,
 b.modelo_financeiro,
 coalesce(conc.id IS NOT NULL,false) AS conciliada,
 conc.numero_sei AS conciliacao_numero_sei,
 conc.link_sei AS conciliacao_link_sei,
 -- Protege a soma do maior entre reserva e compromisso em cada competência.
 -- Não soma duas vezes a reserva consumida; preserva as demais competências.
 (s.valor_ne-coalesce(a.total_anulado,0)
   -greatest(coalesce(comp.total_protegido,0),coalesce(alc.total,0),coalesce(b.total_liberado_legado,0),
              coalesce(b.total_comprometido_novo,0)))::numeric(16,2) AS saldo_disponivel_anular,
 (s.valor_ne-coalesce(a.total_anulado,0)
   - CASE WHEN coalesce(b.total_liberado_legado,0)>0
     THEN b.total_liberado_legado ELSE coalesce(b.total_comprometido_novo,0) END)
   ::numeric(16,2) AS saldo_a_anular_fechamento,
 (CASE WHEN coalesce(b.total_liberado_legado,0)>0
   THEN b.total_liberado_legado ELSE coalesce(b.total_comprometido_novo,0) END
   -CASE WHEN coalesce(b.total_liberado_legado,0)>0
      THEN coalesce(comp.valor_pago_legado,0) ELSE coalesce(comp.valor_pago_novo,0) END)
   ::numeric(16,2) AS saldo_de_pagamentos_pendentes,
 (coalesce(comp.total_competencias,0)>0
  AND coalesce(comp.competencias_pendentes,0)=0
  AND coalesce(comp.documentos_pendentes,0)=0
  AND coalesce(comp.subempenhos_pendentes,0)=0
  AND coalesce(comp.subempenhos_nao_conciliados,0)=0
  AND coalesce(b.modelo_financeiro,'sem_movimentacao')<>'conflito_entre_modelos'
  AND NOT coalesce(doc.ne_pendente,false)
  AND NOT coalesce(doc.anulacao_pendente,false)
  AND (s.valor_ne-coalesce(a.total_anulado,0)
   -CASE WHEN coalesce(b.total_liberado_legado,0)>0
      THEN b.total_liberado_legado ELSE coalesce(b.total_comprometido_novo,0) END)=0
  AND (CASE WHEN coalesce(b.total_liberado_legado,0)>0
       THEN b.total_liberado_legado ELSE coalesce(b.total_comprometido_novo,0) END
     -CASE WHEN coalesce(b.total_liberado_legado,0)>0
       THEN coalesce(comp.valor_pago_legado,0) ELSE coalesce(comp.valor_pago_novo,0) END)=0
  AND greatest(coalesce(comp.total_protegido,0),coalesce(alc.total,0))<=
   CASE WHEN coalesce(b.total_liberado_legado,0)>0
    THEN b.total_liberado_legado ELSE coalesce(b.total_comprometido_novo,0) END
 ) AS pronta_conciliar,
 coalesce(doc.ne_pendente,false) AS ne_documental_pendente,
 coalesce(doc.anulacao_pendente,false) AS anulacao_documental_pendente,
 true AS fase_i_ativa
FROM public.emenda_lancamentos l
JOIN public.emenda_solicitacoes s ON s.id=l.solicitacao_id
LEFT JOIN public.emenda_subempenho_resumo b ON b.solicitacao_id=s.id
LEFT JOIN public.emenda_conciliacoes_ne conc ON conc.lancamento_id=l.id
LEFT JOIN LATERAL(
 SELECT sum(x.valor) AS total_anulado FROM public.emenda_anulacoes x
 WHERE x.lancamento_id=l.id
) a ON true
LEFT JOIN LATERAL(
 SELECT sum(x.valor_alocado) AS total FROM public.emenda_ne_competencias x
 WHERE x.lancamento_id=l.id AND x.status='ativa'
) alc ON true
LEFT JOIN LATERAL(
 SELECT count(*) AS total_competencias,
  sum(greatest(x.valor_distribuido,x.compromissos_novos)) AS total_protegido,
  count(*) FILTER(WHERE x.situacao_competencia='sem_execucao') AS competencias_sem_execucao,
  count(*) FILTER(WHERE x.situacao_competencia IN ('executada_novo','executada_legado'))
   AS competencias_executadas,
  count(*) FILTER(WHERE x.situacao_competencia IN ('pendente','inconsistente'))
   AS competencias_pendentes,
  sum(x.documentos_novos_pendentes+x.documentos_legados_pendentes) AS documentos_pendentes,
  sum(x.subempenhos_pendentes) AS subempenhos_pendentes,
  sum(x.subempenhos_nao_conciliados) AS subempenhos_nao_conciliados,
  sum(x.pago_liquido_novo) AS valor_pago_novo,
  sum(x.pago_legado) AS valor_pago_legado
 FROM public.emenda_f_competencias_painel x WHERE x.lancamento_id=l.id
) comp ON true
LEFT JOIN LATERAL(
 SELECT bool_or(d.contexto='ne' AND d.reaberto_em IS NOT NULL) AS ne_pendente,
  bool_or(d.contexto='anulacao' AND d.enviado_em IS NOT NULL AND d.anulacao_id IS NULL)
   AS anulacao_pendente
 FROM public.emenda_fluxo_documentos d WHERE d.lancamento_id=l.id
) doc ON true;

REVOKE ALL ON FUNCTION public.emenda_ne_competencia_validar(),public.emenda_c_guard_subempenho_distribuicao(),public.emenda_c_guard_anulacao_distribuicao() FROM PUBLIC,anon,authenticated;
DO $post$
BEGIN
 IF EXISTS(SELECT 1 FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0)
 THEN RAISE EXCEPTION 'Proteção por competência revelou saldo negativo; implantação cancelada.'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_f_competencias_painel
  WHERE valor_distribuido>0 AND compromissos_novos>valor_distribuido)
 THEN RAISE EXCEPTION 'Há compromisso acima de reserva ativa; implantação cancelada.'; END IF;
END;
$post$;
COMMIT;
