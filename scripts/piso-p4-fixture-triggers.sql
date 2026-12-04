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
