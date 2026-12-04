-- Funções históricas reais, instaladas na fixture. Sincronização mínima de subempenho.
CREATE TRIGGER trg_piso_obr_derivar_valor BEFORE INSERT OR UPDATE OF participante_id,valor_a_liquidar,valor_aplicado,alocacao_manual,valor_empenhado ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_derivar_valor_obrigacao();
CREATE TRIGGER trg_piso_subempenho_validar BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_validar_subempenho();
CREATE TRIGGER trg_piso_validar_somas_conclusao BEFORE UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_validar_somas_conclusao();
CREATE FUNCTION public.fixture_p4_sincronizar() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN PERFORM public.piso_sincronizar_obrigacoes_conciliadas(CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END); RETURN NULL; END $$;
CREATE TRIGGER fixture_p4_sync AFTER INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.fixture_p4_sincronizar();

-- P6: definições vizinhas capturadas do catálogo produtivo em 04/12/2026, não são instaladas em produção por este arquivo.
CREATE OR REPLACE FUNCTION public.piso_programacao_pagamento_pronta(p_competencia uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.piso_documentos pr
    JOIN public.piso_obrigacoes o ON o.id=pr.obrigacao_id
    JOIN public.piso_participantes p ON p.id=o.participante_id
    WHERE p.competencia_id=p_competencia AND pr.competencia_id=p_competencia
      AND pr.tipo='programacao_pagamento'
      AND NULLIF(btrim(pr.numero_sei),'') IS NOT NULL
      AND btrim(pr.link_sei) ~* '^(https?://)?(([a-z0-9-]+\.)+[a-z0-9-]+|localhost)(:[0-9]+)?([/?#][^[:space:]]*)?$'
      AND pr.data_documento IS NOT NULL
  );
$function$;

CREATE OR REPLACE FUNCTION public.piso_guarda_competencia()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF auth.uid() IS NOT NULL AND NOT public.has_any_role(auth.uid(), ARRAY['admin','acp']::app_role[]) THEN
      RAISE EXCEPTION 'Apenas Admin ou ACP podem encerrar/reabrir a competência.' USING ERRCODE='42501';
    END IF;
  ELSIF OLD.status = 'encerrada' THEN
    RAISE EXCEPTION 'Competência encerrada: reabra antes de alterar.' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END $function$;

CREATE OR REPLACE FUNCTION public.piso_validar_documento_cadeia()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE s record;
BEGIN
  IF TG_OP='UPDATE' AND (NEW.subempenho_id,NEW.obrigacao_id,NEW.competencia_id,NEW.participante_id,NEW.tipo) IS DISTINCT FROM (OLD.subempenho_id,OLD.obrigacao_id,OLD.competencia_id,OLD.participante_id,OLD.tipo) THEN
    -- Apenas a atualização aninhada do trigger de transferência de uma cadeia
    -- pode mover seus documentos. Atualizações diretas continuam proibidas.
    IF NOT (pg_trigger_depth()>1 AND OLD.competencia_id=NEW.competencia_id
       AND OLD.participante_id IS NOT DISTINCT FROM NEW.participante_id AND OLD.tipo=NEW.tipo
       AND OLD.obrigacao_id IS DISTINCT FROM NEW.obrigacao_id AND NEW.subempenho_id IS NOT NULL
       AND (OLD.subempenho_id IS NULL OR OLD.subempenho_id=NEW.subempenho_id)
       AND NEW.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho')
       AND EXISTS(SELECT 1 FROM public.piso_subempenhos sub WHERE sub.id=NEW.subempenho_id
         AND sub.obrigacao_id=NEW.obrigacao_id AND sub.competencia_id=NEW.competencia_id AND NOT sub.legado)) THEN
      RAISE EXCEPTION 'Escopo documental imutável.';
    END IF;
  END IF;
  IF NEW.subempenho_id IS NULL THEN
    IF NEW.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND NOT EXISTS(SELECT 1 FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=NEW.obrigacao_id AND sub.legado) THEN RAISE EXCEPTION 'Cadastre primeiro a solicitação de subempenho.'; END IF;
    RETURN NEW;
  END IF;
  SELECT * INTO s FROM public.piso_subempenhos WHERE id=NEW.subempenho_id;
  IF NOT FOUND OR s.legado OR s.obrigacao_id IS DISTINCT FROM NEW.obrigacao_id OR s.competencia_id<>NEW.competencia_id OR NEW.participante_id IS NOT NULL OR NEW.tipo NOT IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') THEN RAISE EXCEPTION 'Documento fora do escopo da cadeia.' USING ERRCODE='23514'; END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.piso_validar_saldo_ne_global()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE oid uuid; raiz uuid; origem_anterior uuid; anterior_compartilhada boolean; teto numeric; total numeric; compartilhada boolean; chave_lock uuid;
BEGIN
 oid:=CASE WHEN TG_OP='DELETE' THEN OLD.obrigacao_id ELSE NEW.obrigacao_id END;
 SELECT COALESCE(o.ne_origem_id,o.id),o.ne_origem_id IS NOT NULL OR cardinality(o.ne_competencias)>1 INTO raiz,compartilhada FROM public.piso_obrigacoes o WHERE o.id=oid;
 IF TG_OP='UPDATE' AND OLD.obrigacao_id IS DISTINCT FROM NEW.obrigacao_id THEN
   SELECT COALESCE(o.ne_origem_id,o.id),o.ne_origem_id IS NOT NULL OR cardinality(o.ne_competencias)>1 INTO origem_anterior,anterior_compartilhada FROM public.piso_obrigacoes o WHERE o.id=OLD.obrigacao_id;
 END IF;
 FOR chave_lock IN SELECT DISTINCT x FROM unnest(ARRAY[CASE WHEN compartilhada THEN raiz END,CASE WHEN anterior_compartilhada THEN origem_anterior END]) AS u(x) WHERE x IS NOT NULL ORDER BY x LOOP
   PERFORM pg_advisory_xact_lock(hashtextextended('piso_ne_global:'||chave_lock::text,0));
   IF EXISTS(SELECT 1 FROM public.piso_obrigacoes o JOIN public.piso_documentos d ON d.obrigacao_id=o.id WHERE (o.id=chave_lock OR o.ne_origem_id=chave_lock) AND d.tipo IN ('solicitacao_anulacao','aviso_anulacao')) THEN
     RAISE EXCEPTION 'A NE compartilhada está em anulação; não altere o consumo sem regularizar a anulação.';
   END IF;
 END LOOP;
 IF compartilhada IS NOT TRUE THEN IF TG_OP='DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF; END IF;
 SELECT valor_empenhado INTO teto FROM public.piso_obrigacoes WHERE id=raiz;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 SELECT COALESCE(sum(greatest(COALESCE((SELECT sum(s.valor) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id AND s.id<>NEW.id),0)
  + CASE WHEN o.id=oid THEN COALESCE(NEW.valor,0) ELSE 0 END,COALESCE(o.valor_pago,0))),0) INTO total
 FROM public.piso_obrigacoes o WHERE o.id=raiz OR o.ne_origem_id=raiz;
 IF COALESCE(total,0)>teto THEN RAISE EXCEPTION 'Subempenhos de todas as competências excedem o saldo da NE compartilhada.'; END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.piso_bloquear_anulacao_sem_programacao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE raiz uuid;
BEGIN
  IF NEW.tipo IN ('solicitacao_anulacao','aviso_anulacao') THEN
    SELECT COALESCE(o.ne_origem_id,o.id) INTO raiz FROM public.piso_obrigacoes o WHERE o.id=NEW.obrigacao_id AND (o.ne_origem_id IS NOT NULL OR cardinality(o.ne_competencias)>1);
    IF raiz IS NOT NULL THEN PERFORM pg_advisory_xact_lock(hashtextextended('piso_ne_global:'||raiz::text,0)); END IF;
  END IF;
  IF NEW.tipo IN ('solicitacao_anulacao','aviso_anulacao') AND NOT (
    EXISTS (
      SELECT 1 FROM public.piso_obrigacoes o
      JOIN public.piso_participantes p ON p.id=o.participante_id
      WHERE o.id=NEW.obrigacao_id AND p.competencia_id=NEW.competencia_id
    ) AND public.piso_programacao_pagamento_pronta(NEW.competencia_id)
  ) THEN
    RAISE EXCEPTION 'Registre ao menos uma Programação de pagamento completa na competência.'
      USING ERRCODE='23514';
  END IF;
  IF NEW.tipo IN ('solicitacao_anulacao','aviso_anulacao') AND EXISTS(SELECT 1 FROM public.piso_obrigacoes o WHERE o.id=NEW.obrigacao_id AND (o.ne_origem_id IS NOT NULL OR cardinality(o.ne_competencias)>1))
    AND COALESCE(public.piso_saldo_anulavel_ne(NEW.obrigacao_id),0)<=0 THEN
    RAISE EXCEPTION 'A NE compartilhada ainda está reservada às competências previstas ou não possui saldo a anular.';
  END IF;
  RETURN NEW;
END;
$function$;
CREATE TRIGGER trg_piso_guarda BEFORE UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_guarda_competencia();
CREATE TRIGGER trg_piso_validar_documento_cadeia BEFORE INSERT OR UPDATE ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_validar_documento_cadeia();
CREATE TRIGGER piso_zz_saldo_ne_global BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_validar_saldo_ne_global();

-- Dependências de encerramento e anulação, extraídas das migrações vigentes.
CREATE OR REPLACE FUNCTION public.piso_chave_competencia_ne(p_competencia text,p_tipo text,p_exercicio integer)
RETURNS text LANGUAGE sql IMMUTABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT CASE WHEN p_tipo='decimo_terceiro' THEN '13/'||p_exercicio::text ELSE p_competencia END;
$$;

CREATE OR REPLACE VIEW public.piso_ne_compartilhadas WITH (security_invoker=true) AS
SELECT o.id AS origem_id,p.prestador_id,o.ne_competencias AS competencias,
  n.numero,o.valor_empenhado,
  g.qtd_vinculos,g.total_subempenhado,g.total_anulado,
  greatest(o.valor_empenhado-g.total_subempenhado,0) AS saldo_bruto,
  greatest(o.valor_empenhado-g.total_subempenhado-g.total_anulado,0) AS saldo_disponivel,
  COALESCE(ancora.competencia_id, destino.competencia_id) AS competencia_anulacao_id
FROM public.piso_obrigacoes o
JOIN public.piso_participantes p ON p.id=o.participante_id
JOIN public.piso_documentos n ON n.obrigacao_id=o.id AND n.tipo='nota_empenho' AND n.participante_id IS NULL
CROSS JOIN LATERAL (
  SELECT count(*) AS qtd_vinculos,
    COALESCE(sum(greatest(COALESCE((SELECT sum(s.valor) FROM public.piso_subempenhos s WHERE s.obrigacao_id=v.id),0),COALESCE(v.valor_pago,0))),0) AS total_subempenhado,
    COALESCE(sum(v.valor_anulado),0) AS total_anulado
  FROM public.piso_obrigacoes v WHERE v.id=o.id OR v.ne_origem_id=o.id
) g
LEFT JOIN LATERAL (
  SELECT pv.competencia_id FROM public.piso_obrigacoes v
  JOIN public.piso_participantes pv ON pv.id=v.participante_id
  WHERE (v.id=o.id OR v.ne_origem_id=o.id) AND
    (COALESCE(v.valor_anulado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=v.id AND d.tipo IN ('solicitacao_anulacao','aviso_anulacao')))
  ORDER BY v.id LIMIT 1
) ancora ON true
LEFT JOIN LATERAL (
  SELECT c.id AS competencia_id FROM public.piso_competencias c
  WHERE public.piso_chave_competencia_ne(c.competencia,c.tipo_parcela,c.exercicio_referencia)=ANY(o.ne_competencias)
    AND c.status<>'encerrada'
    AND c.etapas_concluidas->>'6'='true' AND NOT (6=ANY(c.etapas_reconferir))
    -- Nunca anular enquanto alguma outra competência prevista não tiver concluído o pagamento.
    AND NOT EXISTS (
      SELECT 1 FROM unnest(o.ne_competencias) k(chave)
      WHERE k.chave<>public.piso_chave_competencia_ne(c.competencia,c.tipo_parcela,c.exercicio_referencia)
        AND NOT EXISTS (SELECT 1 FROM public.piso_competencias outra
          WHERE public.piso_chave_competencia_ne(outra.competencia,outra.tipo_parcela,outra.exercicio_referencia)=k.chave
            AND outra.etapas_concluidas->>'7'='true' AND NOT (7=ANY(outra.etapas_reconferir)))
    )
  ORDER BY (c.etapas_concluidas->>'7' IS DISTINCT FROM 'true') DESC,
    public.piso_chave_competencia_ne(c.competencia,c.tipo_parcela,c.exercicio_referencia) DESC,c.id
  LIMIT 1
) destino ON true
WHERE o.ne_origem_id IS NULL AND cardinality(o.ne_competencias)>1 AND o.valor_empenhado IS NOT NULL;

GRANT SELECT ON public.piso_ne_compartilhadas TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_saldo_anulavel_ne(p_obrigacao uuid)
RETURNS numeric LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT CASE WHEN o.ne_origem_id IS NOT NULL OR cardinality(o.ne_competencias)>1
  THEN CASE WHEN v.competencia_anulacao_id=p.competencia_id THEN v.saldo_bruto ELSE 0 END
  ELSE greatest(o.valor_empenhado-o.valor_a_liquidar,0) END
 FROM public.piso_obrigacoes o JOIN public.piso_participantes p ON p.id=o.participante_id
 LEFT JOIN public.piso_ne_compartilhadas v ON v.origem_id=COALESCE(o.ne_origem_id,o.id)
 WHERE o.id=p_obrigacao;
$$;

CREATE OR REPLACE FUNCTION public.piso_validar_ne_compartilhada()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
DECLARE raiz record; destino record; chave text;
BEGIN
 SELECT p.prestador_id,c.competencia,c.tipo_parcela,c.exercicio_referencia INTO destino
 FROM public.piso_participantes p JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE p.id=NEW.participante_id;
 chave:=public.piso_chave_competencia_ne(destino.competencia,destino.tipo_parcela,destino.exercicio_referencia);
 IF TG_OP='UPDATE' AND NEW.ne_origem_id IS DISTINCT FROM OLD.ne_origem_id THEN RAISE EXCEPTION 'Vínculo de origem da NE é imutável.'; END IF;
 IF NEW.ne_origem_id IS NOT NULL THEN
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_ne_global:'||NEW.ne_origem_id::text,0));
  SELECT o.*,p.prestador_id INTO raiz FROM public.piso_obrigacoes o JOIN public.piso_participantes p ON p.id=o.participante_id WHERE o.id=NEW.ne_origem_id;
  IF NOT FOUND OR raiz.ne_origem_id IS NOT NULL OR raiz.prestador_id<>destino.prestador_id OR NOT COALESCE(chave=ANY(raiz.ne_competencias),false)
    OR NEW.participante_id=raiz.participante_id OR NEW.ne_competencias IS NOT NULL
    OR (NEW.valor_empenhado,NEW.valor_solicitado,NEW.fonte,NEW.cr_dotacao,NEW.exercicio,NEW.origem_recurso) IS DISTINCT FROM
       (raiz.valor_empenhado,raiz.valor_solicitado,raiz.fonte,raiz.cr_dotacao,raiz.exercicio,raiz.origem_recurso)
  THEN RAISE EXCEPTION 'NE compartilhada incompatível com a instituição, competência ou dados originais.'; END IF;
 ELSIF NEW.ne_competencias IS NOT NULL THEN
  IF cardinality(NEW.ne_competencias)=0 OR NOT (chave=ANY(NEW.ne_competencias)) OR EXISTS(
   SELECT 1 FROM unnest(NEW.ne_competencias) k WHERE k IS NULL OR k !~ '^(0[1-9]|1[0-3])/[0-9]{4}$' OR right(k,4)<>right(chave,4))
   OR cardinality(NEW.ne_competencias)<>(SELECT count(DISTINCT k) FROM unnest(NEW.ne_competencias) k)
  THEN RAISE EXCEPTION 'Selecione competências válidas do mesmo exercício, incluindo a atual.'; END IF;
 END IF;
 IF TG_OP='UPDATE' AND NEW.ne_origem_id IS NULL AND
   (NEW.ne_competencias,NEW.valor_empenhado,NEW.valor_solicitado,NEW.fonte,NEW.cr_dotacao,NEW.exercicio,NEW.origem_recurso) IS DISTINCT FROM
   (OLD.ne_competencias,OLD.valor_empenhado,OLD.valor_solicitado,OLD.fonte,OLD.cr_dotacao,OLD.exercicio,OLD.origem_recurso) THEN
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_ne_global:'||NEW.id::text,0));
  IF EXISTS(SELECT 1 FROM public.piso_obrigacoes WHERE ne_origem_id=NEW.id) THEN RAISE EXCEPTION 'Dados da NE original já vinculada são imutáveis.'; END IF;
  IF (cardinality(NEW.ne_competencias)>1 OR cardinality(OLD.ne_competencias)>1) AND NEW.ne_competencias IS DISTINCT FROM OLD.ne_competencias AND (COALESCE(NEW.valor_anulado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos WHERE obrigacao_id=NEW.id AND tipo IN ('solicitacao_anulacao','aviso_anulacao'))) THEN
    RAISE EXCEPTION 'Não amplie a cobertura de NE que já possui anulação registrada.';
  END IF;
 END IF;
 IF TG_OP='UPDATE' AND NEW.valor_anulado IS DISTINCT FROM OLD.valor_anulado AND COALESCE(NEW.valor_anulado,0)>0
   AND (NEW.ne_origem_id IS NOT NULL OR cardinality(NEW.ne_competencias)>1)
   AND (COALESCE(public.piso_saldo_anulavel_ne(NEW.id),0)<=0 OR abs(NEW.valor_anulado-public.piso_saldo_anulavel_ne(NEW.id))>0.01)
 THEN RAISE EXCEPTION 'Anulação antecipada ou divergente do saldo global da NE.'; END IF;
 RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.piso_validar_dependencias_conclusao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
  n integer;
  requisito integer;
  requisitos integer[];
  precisa_validar boolean;
BEGIN
  FOR n IN 1..10 LOOP
    IF n = 1 AND NEW.tipo_parcela = 'decimo_terceiro'
      AND NEW.etapas_concluidas ->> '1' = 'true'
      AND OLD.etapas_concluidas ->> '1' IS DISTINCT FROM 'true' THEN
      RAISE EXCEPTION 'Etapa 1 mensal não é aplicável à 13ª parcela do Piso.'
        USING ERRCODE = '23514';
    END IF;

    precisa_validar := NEW.etapas_concluidas ->> n::text = 'true'
      AND (
        OLD.etapas_concluidas ->> n::text IS DISTINCT FROM 'true'
        OR (
          n = ANY(COALESCE(OLD.etapas_reconferir, ARRAY[]::integer[]))
          AND NOT (n = ANY(COALESCE(NEW.etapas_reconferir, ARRAY[]::integer[])))
        )
      );
    IF precisa_validar IS NOT TRUE THEN CONTINUE; END IF;

    requisitos := CASE n
      WHEN 2 THEN CASE WHEN NEW.tipo_parcela = 'decimo_terceiro'
        THEN ARRAY[]::integer[] ELSE ARRAY[1] END
      WHEN 3 THEN CASE WHEN NEW.tipo_parcela = 'decimo_terceiro'
        THEN ARRAY[2] ELSE ARRAY[1,2] END
      WHEN 4 THEN CASE WHEN NEW.tipo_parcela = 'decimo_terceiro'
        THEN ARRAY[2,3] ELSE ARRAY[1,2,3] END
      WHEN 6 THEN ARRAY[5]
      WHEN 7 THEN ARRAY[5,6]
      WHEN 8 THEN ARRAY[5,6]
      WHEN 10 THEN ARRAY[5,6]
      WHEN 9 THEN CASE WHEN NEW.tipo_parcela = 'decimo_terceiro'
        THEN ARRAY[2,3,4,5,6,7,8]
        ELSE ARRAY[1,2,3,4,5,6,7,8] END
      ELSE ARRAY[]::integer[]
    END;

    -- A 7A é obrigatória somente quando existe excedente real de empenho.
    -- Em competências antigas, nenhum valor empenhado foi declarado:
    -- isso NÃO retroage uma obrigação inexistente.
    IF n = 9 AND EXISTS (
      SELECT 1
      FROM public.piso_obrigacoes o
      JOIN public.piso_participantes p ON p.id=o.participante_id
      WHERE p.competencia_id=NEW.id
        AND public.piso_saldo_anulavel_ne(o.id)>0.009
    ) THEN
      requisitos := array_append(requisitos,10);
    END IF;
    IF n IN (8,9,10) AND NOT public.piso_programacao_pagamento_pronta(NEW.id) THEN
      RAISE EXCEPTION 'Registre ao menos uma Programação de pagamento completa na competência.'
        USING ERRCODE='23514';
    END IF;
    IF n=9 AND EXISTS(SELECT 1 FROM public.piso_ne_compartilhadas v WHERE v.competencia_anulacao_id=NEW.id AND v.saldo_bruto>0.009 AND NOT EXISTS(
      SELECT 1 FROM public.piso_obrigacoes o JOIN public.piso_participantes p ON p.id=o.participante_id WHERE p.competencia_id=NEW.id AND COALESCE(o.ne_origem_id,o.id)=v.origem_id
    )) THEN RAISE EXCEPTION 'Vincule nesta competência a NE compartilhada para tratar o saldo final.'; END IF;
    IF n=10 THEN
      IF NOT EXISTS (
        SELECT 1 FROM public.piso_obrigacoes o
        JOIN public.piso_participantes p ON p.id=o.participante_id
        WHERE p.competencia_id=NEW.id
          AND public.piso_saldo_anulavel_ne(o.id)>0.009
      ) THEN
        RAISE EXCEPTION 'A etapa 7A só é aplicável com excedente confirmado de empenho.';
      END IF;
      IF EXISTS (
        SELECT 1
        FROM public.piso_obrigacoes o
        JOIN public.piso_participantes p ON p.id=o.participante_id
        LEFT JOIN public.piso_documentos s
          ON s.obrigacao_id=o.id AND s.tipo='solicitacao_anulacao'
        LEFT JOIN public.piso_documentos a
          ON a.obrigacao_id=o.id AND a.tipo='aviso_anulacao'
        WHERE p.competencia_id=NEW.id
          AND public.piso_saldo_anulavel_ne(o.id)>0.009
          AND (
            o.valor_anulado IS NULL OR abs(o.valor_anulado-public.piso_saldo_anulavel_ne(o.id))>0.01
            OR s.numero_sei IS NULL OR s.link_sei IS NULL OR s.data_documento IS NULL
            OR a.numero_sei IS NULL OR a.link_sei IS NULL OR a.data_documento IS NULL
            OR NOT EXISTS (SELECT 1 FROM public.piso_encaminhamentos e
              WHERE e.documento_id=s.id AND e.acao='encaminhado'
              AND NOT EXISTS(SELECT 1 FROM public.piso_encaminhamentos e2
                WHERE e2.documento_id=e.documento_id AND e2.ocorrido_em>e.ocorrido_em))
            OR EXISTS (
              SELECT 1 FROM public.piso_assinatura_matriz m
              WHERE m.tipo_documento='solicitacao_anulacao' AND NOT m.opcional
                AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas sig
                  WHERE sig.documento_id=s.id AND sig.slot=m.slot_key)
            )
          )
      ) THEN
        RAISE EXCEPTION 'Anulação de empenho incompleta: confira valor, documento assinado, envio SEFAZ e aviso.';
      END IF;
    END IF;
    FOREACH requisito IN ARRAY requisitos LOOP
      IF NEW.etapas_concluidas ->> requisito::text IS DISTINCT FROM 'true'
        OR requisito = ANY(COALESCE(NEW.etapas_reconferir, ARRAY[]::integer[]))
      THEN
        RAISE EXCEPTION 'Etapa % do Piso depende da Etapa % concluída e sem reconferência.', n, requisito
          USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END LOOP;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.piso_anulacao_quatro_assinaturas_ok(p_documento uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $sql$
  SELECT EXISTS (SELECT 1 FROM public.piso_documentos d
    WHERE d.id=p_documento AND d.tipo='solicitacao_anulacao')
  AND (SELECT count(*) FROM public.piso_assinatura_matriz m
       WHERE m.tipo_documento='solicitacao_anulacao' AND NOT m.opcional)=4
  AND NOT EXISTS (
    SELECT 1 FROM public.piso_assinatura_matriz m
    WHERE m.tipo_documento='solicitacao_anulacao' AND NOT m.opcional
      AND NOT EXISTS (SELECT 1 FROM public.piso_documento_assinaturas a
        WHERE a.documento_id=p_documento AND a.slot=m.slot_key
          AND NULLIF(btrim(a.servidor_nome),'') IS NOT NULL
          AND a.cargo=ANY(m.cargos)));
$sql$;

CREATE OR REPLACE FUNCTION public.piso_anulacao_envio_confirmado(p_documento uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path='' AS $sql$
 SELECT public.piso_anulacao_quatro_assinaturas_ok(p_documento)
   AND EXISTS (
     SELECT 1 FROM public.piso_encaminhamentos e
      WHERE e.documento_id=p_documento
        AND e.id=(SELECT e2.id FROM public.piso_encaminhamentos e2
          WHERE e2.documento_id=p_documento
          ORDER BY e2.ocorrido_em DESC,e2.id DESC LIMIT 1)
        AND e.acao='encaminhado' AND e.destino='SEFAZ.UCG.AEO'
        AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a
          WHERE a.documento_id=p_documento AND a.assinado_em>e.ocorrido_em)
   );
$sql$;

CREATE OR REPLACE FUNCTION public.piso_validar_confirmacao_anulacao()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NEW.acao = 'encaminhado'
    AND EXISTS (
      SELECT 1
      FROM public.piso_documentos d
      WHERE d.id = NEW.documento_id
        AND d.tipo = 'solicitacao_anulacao'
    )
  THEN
    IF NEW.destino IS DISTINCT FROM 'SEFAZ.UCG.AEO'
      OR NOT EXISTS (
        SELECT 1
        FROM public.piso_documentos d
        WHERE d.id = NEW.documento_id
          AND d.tipo = 'solicitacao_anulacao'
          AND NULLIF(btrim(d.numero_sei), '') IS NOT NULL
          AND d.link_sei ~* '^https://[^ /]+'
          AND d.data_documento IS NOT NULL
      )
      OR NOT public.piso_anulacao_quatro_assinaturas_ok(NEW.documento_id)
    THEN
      RAISE EXCEPTION
        'Preencha número, link e data SEI da solicitação e registre os quatro signatários antes de confirmar o envio à SEFAZ.UCG.AEO.'
        USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.piso_exigir_solicitacao_antes_aviso_anulacao()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
DECLARE solicitacao uuid;
BEGIN
 IF NEW.tipo='aviso_anulacao' THEN
   SELECT s.id INTO solicitacao FROM public.piso_documentos s
    WHERE s.obrigacao_id=NEW.obrigacao_id AND s.tipo='solicitacao_anulacao'
      AND NULLIF(btrim(s.numero_sei),'') IS NOT NULL
      AND s.link_sei ~* '^https://[^ /]+' AND s.data_documento IS NOT NULL
    ORDER BY s.created_at DESC LIMIT 1;
   IF solicitacao IS NULL OR NOT public.piso_anulacao_envio_confirmado(solicitacao) THEN
     RAISE EXCEPTION 'Conclua assinaturas, envio à SEFAZ.UCG.AEO e dados SEI da solicitação antes do Aviso de Anulação.'
       USING ERRCODE='23514';
   END IF;
 END IF;
 RETURN NEW;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.piso_validar_fluxo_anulacao_concluida()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $fn$
BEGIN
 IF NEW.etapas_concluidas->>'10'='true'
   AND (OLD.etapas_concluidas->>'10' IS DISTINCT FROM 'true'
        OR (10=ANY(COALESCE(OLD.etapas_reconferir,ARRAY[]::integer[]))
           AND NOT (10=ANY(COALESCE(NEW.etapas_reconferir,ARRAY[]::integer[])))))
   AND EXISTS(
     SELECT 1 FROM public.piso_documentos s
     WHERE s.competencia_id=NEW.id AND s.tipo='solicitacao_anulacao'
       AND NOT public.piso_anulacao_envio_confirmado(s.id)
   )
 THEN
   RAISE EXCEPTION 'Anulação incompleta: confirme o envio à SEFAZ.UCG.AEO após as quatro assinaturas.'
     USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END;
$fn$;


CREATE TRIGGER piso_ne_compartilhada_guard BEFORE INSERT OR UPDATE ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_validar_ne_compartilhada();
CREATE TRIGGER trg_piso_bloquear_anulacao_sem_programacao BEFORE INSERT OR UPDATE ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_bloquear_anulacao_sem_programacao();
CREATE TRIGGER trg_piso_validar_confirmacao_anulacao BEFORE INSERT ON public.piso_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.piso_validar_confirmacao_anulacao();
CREATE TRIGGER trg_piso_exigir_solicitacao_antes_aviso_anulacao BEFORE INSERT OR UPDATE OF tipo,numero_sei,link_sei,data_documento ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_exigir_solicitacao_antes_aviso_anulacao();
CREATE TRIGGER trg_piso_validar_dependencias_conclusao BEFORE UPDATE OF etapas_concluidas,etapas_reconferir ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_validar_dependencias_conclusao();
CREATE TRIGGER trg_piso_validar_fluxo_anulacao_concluida BEFORE UPDATE OF etapas_concluidas,etapas_reconferir ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_validar_fluxo_anulacao_concluida();
CREATE OR REPLACE FUNCTION public.piso_validar_aviso_anulacao()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
BEGIN
 IF NEW.valor_anulado IS NOT NULL AND NEW.valor_anulado>0 AND NEW.valor_anulado IS DISTINCT FROM OLD.valor_anulado
 AND NOT EXISTS (SELECT 1 FROM public.piso_documentos a WHERE a.obrigacao_id=NEW.id AND a.tipo='aviso_anulacao' AND nullif(btrim(a.numero_sei),'') IS NOT NULL AND a.link_sei ~* '^https://[^ /]+/' AND a.data_documento IS NOT NULL) THEN
 RAISE EXCEPTION 'Registre antes o Aviso de Movimento de Anulação e a evidência SEI.';
 END IF; RETURN NEW;
END; $$;
CREATE TRIGGER trg_piso_validar_aviso_anulacao BEFORE UPDATE OF valor_anulado ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_validar_aviso_anulacao();
