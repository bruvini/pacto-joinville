BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'coluna',(SELECT count(*) FROM information_schema.columns WHERE table_schema='public' AND table_name='piso_afc_conciliacoes' AND column_name='autorizacao_saldo_anterior'),
 'rpc_aco',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('piso_p3_autorizar_saldo','piso_p3_reconferir_saldo') AND has_function_privilege('authenticated',p.oid,'EXECUTE') AND NOT has_function_privilege('anon',p.oid,'EXECUTE')),
 'guardas',(SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal AND tgenabled IN ('O','A') AND (tgname IN ('trg_piso_p3_identidade_conta','trg_piso_p3_reconferir_competencia','trg_piso_p3_reconferir_participante') OR (tgname='trg_piso_p1b_execucao' AND tgrelid='public.piso_afc_conciliacoes'::regclass))),
 'reservas_excepcionais',(SELECT count(*) FROM public.piso_afc_conciliacoes WHERE autorizacao_saldo_anterior IS NOT NULL),
 'total_reservado_excepcional',(SELECT COALESCE(sum(valor_reservado),0) FROM public.piso_afc_conciliacoes WHERE autorizacao_saldo_anterior IS NOT NULL),
 'contas_acima_disponibilidade',(SELECT count(*) FROM public.piso_afc_contas_fms a WHERE COALESCE((SELECT sum(r.valor_reservado) FROM public.piso_afc_conciliacoes r WHERE r.conta_id=a.id AND r.situacao IN ('confirmada','reconferir')),0)>a.saldo_bancario-a.compromissos_preexistentes),
 'autorizacoes_execucao',(SELECT count(*) FROM public.piso_afc_conciliacoes WHERE autorizacao_saldo_anterior->>'autoriza_execucao'='true')
) AS piso_p3;
COMMIT;
