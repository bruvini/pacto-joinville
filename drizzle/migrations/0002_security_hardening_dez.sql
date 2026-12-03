CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
BEGIN
  INSERT INTO public.profiles (id, nome, email)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'nome', split_part(NEW.email, '@', 1)), NEW.email);
  RETURN NEW;
END; $function$;

CREATE OR REPLACE FUNCTION public.pvh_marcar_reconferencia(p_comp uuid, p_etapa integer)
 RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT public.has_any_role(auth.uid(), ARRAY['admin','acp','aco']::public.app_role[]) THEN
    RAISE EXCEPTION 'Sem permissão para marcar reconferência.' USING ERRCODE='42501';
  END IF;
  IF p_etapa < 1 OR p_etapa > 7 THEN
    RAISE EXCEPTION 'Etapa PVH inválida.';
  END IF;
  UPDATE public.pvh_competencias c
     SET etapas_reconferir = COALESCE((
         SELECT ARRAY(
           SELECT DISTINCT etapa FROM (
               SELECT unnest(COALESCE(c.etapas_reconferir,'{}'::integer[])) AS etapa
               UNION ALL
               SELECT serie FROM generate_series(p_etapa, 7) AS serie
                WHERE COALESCE((c.etapas_concluidas ->> serie::text)::boolean,false) = true
             ) candidatos
            WHERE etapa BETWEEN 1 AND 7 ORDER BY etapa)), '{}'::integer[])
   WHERE c.id = p_comp;
END; $function$;
REVOKE EXECUTE ON FUNCTION public.pvh_marcar_reconferencia(uuid, integer) FROM PUBLIC, anon;

REVOKE EXECUTE ON FUNCTION public.notificar_prestacao(uuid, uuid, text, text) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.verificar_prazos_prestacao() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.aplicar_retencao_logs() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.notificar_prestacao(uuid, uuid, text, text) TO service_role;
GRANT EXECUTE ON FUNCTION public.verificar_prazos_prestacao() TO service_role;
GRANT EXECUTE ON FUNCTION public.aplicar_retencao_logs() TO service_role;

CREATE OR REPLACE FUNCTION public.lanc_proteger_revisao()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE uid uuid := auth.uid();
BEGIN
  IF uid IS NULL OR public.has_role(uid,'admin') THEN RETURN NEW; END IF;
  IF NEW.revisao_status IS DISTINCT FROM OLD.revisao_status
     AND COALESCE(NEW.revisao_status,'pendente') <> 'pendente'
     AND NOT public.has_role(uid,'aco') THEN
    RAISE EXCEPTION 'Acesso negado: apenas a ACO pode decidir a revisão.' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END; $function$;
DROP TRIGGER IF EXISTS trg_lanc_proteger_revisao ON public.lancamentos_pagamento;
CREATE TRIGGER trg_lanc_proteger_revisao BEFORE UPDATE ON public.lancamentos_pagamento
  FOR EACH ROW EXECUTE FUNCTION public.lanc_proteger_revisao();

DROP POLICY IF EXISTS "piso afc contas update" ON public.piso_afc_contas_fms;
CREATE POLICY "piso afc contas update" ON public.piso_afc_contas_fms FOR UPDATE TO authenticated
  USING (public.has_role(auth.uid(),'admin')) WITH CHECK (public.has_role(auth.uid(),'admin'));
DROP POLICY IF EXISTS "piso afc contas write" ON public.piso_afc_contas_fms;
CREATE POLICY "piso afc contas write" ON public.piso_afc_contas_fms FOR INSERT TO authenticated
  WITH CHECK (public.has_role(auth.uid(),'admin'));

CREATE OR REPLACE FUNCTION public.cacon_validar_conclusao()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;
  IF NEW.status = 'concluida' AND (OLD.status IS DISTINCT FROM 'concluida'
       OR NEW.encaminhado_ses_ufi_em IS DISTINCT FROM OLD.encaminhado_ses_ufi_em) THEN
    IF COALESCE(NEW.sms_memorando_numero,'') = '' AND COALESCE(NEW.sms_memorando_link,'') = '' THEN
      RAISE EXCEPTION 'Conclusão bloqueada: complete o Memorando SMS.' USING ERRCODE='23514';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.cacon_assinaturas a WHERE a.competencia_id = NEW.id) THEN
      RAISE EXCEPTION 'Conclusão bloqueada: falta a assinatura do fiscal.' USING ERRCODE='23514';
    END IF;
    IF NEW.encaminhado_ses_ufi_em IS NULL THEN
      RAISE EXCEPTION 'Conclusão bloqueada: informe o encaminhamento à SES.UFI.' USING ERRCODE='23514';
    END IF;
    NEW.encaminhado_por := auth.uid();
  END IF;
  RETURN NEW;
END; $function$;
DROP TRIGGER IF EXISTS trg_cacon_validar_conclusao ON public.cacon_competencias;
CREATE TRIGGER trg_cacon_validar_conclusao BEFORE UPDATE ON public.cacon_competencias
  FOR EACH ROW EXECUTE FUNCTION public.cacon_validar_conclusao();