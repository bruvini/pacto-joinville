BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'contratos',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('emenda_n_lancamento_v2','emenda_n_cadeia_v2','emenda_n_detalhe_v2','emenda_n_historico_paginado','emenda_n_execucao_v2','emenda_n_dashboard_v2')),
 'security_definer',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('emenda_n_lancamento_v2','emenda_n_cadeia_v2','emenda_n_detalhe_v2','emenda_n_historico_paginado','emenda_n_execucao_v2','emenda_n_dashboard_v2') AND p.prosecdef),
 'anon_expostos',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('emenda_n_lancamento_v2','emenda_n_cadeia_v2','emenda_n_detalhe_v2','emenda_n_historico_paginado','emenda_n_execucao_v2','emenda_n_dashboard_v2') AND has_function_privilege('anon',p.oid,'EXECUTE')),
 'authenticated_expostos',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('emenda_n_lancamento_v2','emenda_n_cadeia_v2','emenda_n_detalhe_v2','emenda_n_historico_paginado','emenda_n_execucao_v2','emenda_n_dashboard_v2') AND has_function_privilege('authenticated',p.oid,'EXECUTE')),
 'indice_cursor',EXISTS(SELECT 1 FROM pg_index WHERE indexrelid='public.emenda_n_historico_cursor_idx'::regclass AND indisvalid),
 'saldo_negativo',(SELECT count(*) FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0),
 'ne_liquida',(SELECT coalesce(sum(ne_liquida),0) FROM public.emenda_f_ne_painel),
 'compromissos',(SELECT coalesce(sum(compromissos_novos),0) FROM public.emenda_f_ne_painel),
 'pago_novo',(SELECT coalesce(sum(pago_liquido_novo),0) FROM public.emenda_f_ne_painel)
) AS fase_n;
COMMIT;