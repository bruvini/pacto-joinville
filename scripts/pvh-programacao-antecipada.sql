-- PVH: programação antecipada; nenhuma alteração de dados ou grants existentes.
-- Executar antes de publicar o frontend. Reexecutável e transacional.
BEGIN;
CREATE OR REPLACE FUNCTION public.pvh_guard_pagamento_efetivo()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE c public.pvh_competencias%ROWTYPE; efetivo boolean;
BEGIN
  SELECT * INTO c FROM public.pvh_competencias WHERE id=NEW.competencia_id FOR NO KEY UPDATE;
  IF NOT FOUND OR c.status='encerrada' THEN
    RAISE EXCEPTION 'Competência PVH indisponível ou encerrada.' USING ERRCODE='23514';
  END IF;
  IF TG_OP='INSERT' THEN
    efetivo := NEW.valor_pago IS NOT NULL OR NEW.data_pagamento IS NOT NULL
       OR NULLIF(btrim(NEW.comprovante_sei_numero),'') IS NOT NULL
       OR NULLIF(btrim(NEW.comprovante_sei_link),'') IS NOT NULL;
  ELSE
    efetivo := NEW.valor_pago IS DISTINCT FROM OLD.valor_pago
       OR NEW.data_pagamento IS DISTINCT FROM OLD.data_pagamento
       OR NEW.comprovante_sei_numero IS DISTINCT FROM OLD.comprovante_sei_numero
       OR NEW.comprovante_sei_link IS DISTINCT FROM OLD.comprovante_sei_link;
  END IF;
  IF efetivo AND (c.etapas_concluidas->>'2' IS DISTINCT FROM 'true'
    OR c.etapas_concluidas->>'3' IS DISTINCT FROM 'true'
    OR c.etapas_concluidas->>'4' IS DISTINCT FROM 'true'
    OR COALESCE(c.etapas_reconferir, '{}'::integer[]) && ARRAY[2,3,4]
    OR c.recurso_fms_data IS NULL OR COALESCE(c.recurso_fms_valor,0)<=0
    OR NULLIF(btrim(c.recurso_fms_referencia),'') IS NULL
    OR COALESCE(btrim(c.recurso_fms_link),'') !~* '^(https?://)?(([a-z0-9-]+\.)+[a-z0-9-]+|localhost)(:[0-9]+)?([/?#][^[:space:]]*)?$'
    OR abs(c.recurso_fms_valor-COALESCE((SELECT SUM(p.valor_estadual) FROM public.pvh_participantes p WHERE p.competencia_id=c.id),0))>=0.01) THEN
    RAISE EXCEPTION 'Pagamento efetivo bloqueado: regularize o crédito FMS e as Etapas 2, 3 e 4.' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.pvh_guard_pagamento_efetivo() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_pvh_guard_pagamento_efetivo ON public.pvh_pagamentos;
CREATE TRIGGER trg_pvh_guard_pagamento_efetivo BEFORE INSERT OR UPDATE ON public.pvh_pagamentos
FOR EACH ROW EXECUTE FUNCTION public.pvh_guard_pagamento_efetivo();

-- Defesa adicional no ponto de gravação da conclusão, inclusive contra UPDATE direto.
-- Não substitui nem altera a RPC pvh_concluir_etapa5 ou as funções de reconferência.
CREATE OR REPLACE FUNCTION public.pvh_guard_conclusao_pagamento()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path = '' AS $$
DECLARE validar boolean;
BEGIN
  IF NEW.etapas_concluidas->>'5' IS DISTINCT FROM 'true' THEN RETURN NEW; END IF;
  IF TG_OP='INSERT' THEN validar:=true;
  ELSE
    validar:= OLD.etapas_concluidas->>'5' IS DISTINCT FROM 'true'
      OR (5=ANY(COALESCE(OLD.etapas_reconferir,'{}'::integer[]))
          AND NOT (5=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))));
    IF validar AND OLD.status='encerrada' THEN
      RAISE EXCEPTION 'Competência PVH encerrada.' USING ERRCODE='23514';
    END IF;
  END IF;
  IF NOT validar THEN RETURN NEW; END IF;
  IF current_user IN ('anon','authenticated') THEN
    RAISE EXCEPTION 'Conclua a Etapa 5 pela operação de conferência do PVH.' USING ERRCODE='42501';
  END IF;
  IF (NEW.etapas_concluidas->>'2' IS DISTINCT FROM 'true'
    OR NEW.etapas_concluidas->>'3' IS DISTINCT FROM 'true'
    OR NEW.etapas_concluidas->>'4' IS DISTINCT FROM 'true'
    OR COALESCE(NEW.etapas_reconferir, '{}'::integer[]) && ARRAY[2,3,4]
    OR NEW.recurso_fms_data IS NULL OR COALESCE(NEW.recurso_fms_valor,0)<=0
    OR NULLIF(btrim(NEW.recurso_fms_referencia),'') IS NULL
    OR COALESCE(btrim(NEW.recurso_fms_link),'') !~* '^(https?://)?(([a-z0-9-]+\.)+[a-z0-9-]+|localhost)(:[0-9]+)?([/?#][^[:space:]]*)?$'
    OR abs(NEW.recurso_fms_valor-COALESCE((SELECT SUM(p.valor_estadual) FROM public.pvh_participantes p WHERE p.competencia_id=NEW.id),0))>=0.01)
    OR NOT EXISTS(SELECT 1 FROM public.pvh_participantes p WHERE p.competencia_id=NEW.id)
    OR EXISTS(
      SELECT 1 FROM public.pvh_participantes p WHERE p.competencia_id=NEW.id AND (
        COALESCE(p.valor_municipal,p.valor_estadual,0)<=0 OR
        abs(COALESCE((SELECT SUM(pg.valor_pago) FROM public.pvh_pagamentos pg WHERE pg.participante_id=p.id),0)-COALESCE(p.valor_municipal,p.valor_estadual,0))>=0.01 OR
        NOT EXISTS(SELECT 1 FROM public.pvh_pagamentos pg WHERE pg.participante_id=p.id) OR
        EXISTS(SELECT 1 FROM public.pvh_pagamentos pg WHERE pg.participante_id=p.id AND (
          NULLIF(btrim(pg.programacao_sei_numero),'') IS NULL OR NULLIF(btrim(pg.programacao_sei_link),'') IS NULL OR
          NULLIF(btrim(pg.comprovante_sei_numero),'') IS NULL OR NULLIF(btrim(pg.comprovante_sei_link),'') IS NULL OR
          pg.data_programacao IS NULL OR pg.data_pagamento IS NULL OR COALESCE(pg.valor_pago,0)<=0
        ))
      )
    ) THEN
    RAISE EXCEPTION 'Etapa 5 exige crédito conciliado, etapas anteriores válidas e pagamentos completos.' USING ERRCODE='23514';
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.pvh_guard_conclusao_pagamento() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_pvh_guard_conclusao_pagamento ON public.pvh_competencias;
CREATE TRIGGER trg_pvh_guard_conclusao_pagamento BEFORE INSERT OR UPDATE OF etapas_concluidas, etapas_reconferir ON public.pvh_competencias
FOR EACH ROW EXECUTE FUNCTION public.pvh_guard_conclusao_pagamento();
COMMIT;
