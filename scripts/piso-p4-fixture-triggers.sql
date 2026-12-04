-- Funções históricas reais, instaladas na fixture. Sincronização mínima de subempenho.
CREATE TRIGGER trg_piso_obr_derivar_valor BEFORE INSERT OR UPDATE OF participante_id,valor_a_liquidar,valor_aplicado,alocacao_manual,valor_empenhado ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_derivar_valor_obrigacao();
CREATE TRIGGER trg_piso_subempenho_validar BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_validar_subempenho();
CREATE TRIGGER trg_piso_validar_somas_conclusao BEFORE UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_validar_somas_conclusao();
CREATE FUNCTION public.fixture_p4_sincronizar() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN PERFORM public.piso_sincronizar_obrigacoes_conciliadas(CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END); RETURN NULL; END $$;
CREATE TRIGGER fixture_p4_sync AFTER INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.fixture_p4_sincronizar();
