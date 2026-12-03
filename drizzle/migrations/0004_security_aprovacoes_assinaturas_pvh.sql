DROP POLICY IF EXISTS "pvh processos anuais delete" ON public.pvh_processos_anuais;
CREATE POLICY "pvh processos anuais delete" ON public.pvh_processos_anuais
  FOR DELETE TO authenticated USING (public.has_role(auth.uid(), 'admin'::public.app_role));

CREATE OR REPLACE FUNCTION public.lanc_forcar_revisao_pendente_insert()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.user_roles r WHERE r.user_id=auth.uid() AND r.role::text IN ('admin','aco')
  ) THEN
    NEW.revisao_status := 'pendente';
    NEW.revisao_aprovada := NULL;
  END IF;
  RETURN NEW;
END $$;
REVOKE EXECUTE ON FUNCTION public.lanc_forcar_revisao_pendente_insert() FROM public, anon, authenticated;
DROP TRIGGER IF EXISTS trg_lanc_revisao_pendente_insert ON public.lancamentos_pagamento;
CREATE TRIGGER trg_lanc_revisao_pendente_insert BEFORE INSERT ON public.lancamentos_pagamento
  FOR EACH ROW EXECUTE FUNCTION public.lanc_forcar_revisao_pendente_insert();

CREATE OR REPLACE FUNCTION public.ae_validar_perfil_bloco()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO '' AS $$
DECLARE adm boolean; acp boolean; aco boolean;
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;
  SELECT coalesce(bool_or(role::text='admin'),false), coalesce(bool_or(role::text='acp'),false), coalesce(bool_or(role::text='aco'),false)
    INTO adm, acp, aco FROM public.user_roles WHERE user_id=auth.uid();
  IF NOT (adm OR (NEW.bloco='libera_orc' AND aco) OR (NEW.bloco<>'libera_orc' AND acp)) THEN
    RAISE EXCEPTION 'Perfil sem permissão para este bloco.' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END $$;
REVOKE EXECUTE ON FUNCTION public.ae_validar_perfil_bloco() FROM public, anon, authenticated;
DROP TRIGGER IF EXISTS trg_ae_validar_perfil_bloco ON public.assinaturas_etapa;
CREATE TRIGGER trg_ae_validar_perfil_bloco BEFORE INSERT OR UPDATE ON public.assinaturas_etapa
  FOR EACH ROW EXECUTE FUNCTION public.ae_validar_perfil_bloco();