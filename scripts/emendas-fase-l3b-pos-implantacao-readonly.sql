BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'cancelamentos_formais',(SELECT count(*) FROM public.emenda_subempenho_cancelamentos WHERE tipo='cancelamento_formal'),
 'substituicoes',(SELECT count(*) FROM public.emenda_subempenho_cancelamentos WHERE tipo='substituicao_financeira'),
 'inconsistencias',(SELECT count(*) FROM public.emenda_l3_cancelamentos_painel c JOIN public.emenda_subempenhos s ON s.id=c.subempenho_id LEFT JOIN public.emenda_subempenhos n ON n.id=c.substituto_id WHERE s.status<>'cancelado' OR s.valor_subempenhado IS NOT NULL OR s.motivo_cancelamento IS DISTINCT FROM c.motivo OR (public.emenda_l3_tem_pagamentos(s.id) AND (c.snapshot_anterior->>'recuperacao_financeira' IS NULL OR c.snapshot_anterior->'recuperacao_financeira' IS DISTINCT FROM public.emenda_l3b_fotografia(s.id) OR EXISTS(SELECT 1 FROM public.emenda_pagamento_parcelas_painel q WHERE q.subempenho_id=s.id AND (q.valor_programado<>0 OR q.valor_pago_liquido<>0)) OR public.emenda_pag_conciliado(s.id))) OR (c.tipo='substituicao_financeira' AND (n.id IS NULL OR n.lancamento_id<>s.lancamento_id OR n.competencia_id<>s.competencia_id OR n.solicitacao_id<>s.solicitacao_id))),
 'recuperacoes',(SELECT count(*) FROM public.emenda_subempenho_cancelamentos WHERE snapshot_anterior->>'recuperacao_financeira' IS NOT NULL),
 'aptos_recuperacao',(SELECT count(*) FROM public.emenda_l3b_recuperacao_painel WHERE apto),
 'diagnostico_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_l3b_recuperacao_painel'::regclass),false),
 'diagnostico_anon',has_table_privilege('anon','public.emenda_l3b_recuperacao_painel','SELECT'),
 'rpc_recuperacao_anon',has_function_privilege('anon','public.emenda_l3b_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'rpc_recuperacao_authenticated',has_function_privilege('authenticated','public.emenda_l3b_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'helpers_expostos',EXISTS(SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('emenda_l3b_regularizado','emenda_l3b_fotografia','emenda_l3b_cancelar_interno') AND (has_function_privilege('anon',p.oid,'EXECUTE') OR has_function_privilege('authenticated',p.oid,'EXECUTE'))),
 'travas_ativas',(SELECT count(*) FROM pg_trigger WHERE tgname IN ('guard_l3_cancelado','guard_l3_evento_consistente','guard_emenda_l3_imutavel') AND tgenabled IN ('O','A') AND NOT tgisinternal),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_subempenho_cancelamentos'::regclass),
 'anon_leitura',has_table_privilege('anon','public.emenda_subempenho_cancelamentos','SELECT') OR has_table_privilege('anon','public.emenda_l3_cancelamentos_painel','SELECT'),
 'escrita_direta',has_table_privilege('authenticated','public.emenda_subempenho_cancelamentos','INSERT,UPDATE,DELETE'),
 'rpc_anon',has_function_privilege('anon','public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'interno_exposto',has_function_privilege('authenticated','public.emenda_l3_tem_pagamentos(uuid)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l3_validar_cancelamento(public.emenda_subempenhos,public.emenda_subempenhos)','EXECUTE'),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_l3_cancelamentos_painel'::regclass),false),
 'saldo_negativo',(SELECT count(*) FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0)
) AS fase_l3b;
COMMIT;
