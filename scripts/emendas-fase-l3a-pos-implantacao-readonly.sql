BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'cancelamentos_formais',(SELECT count(*) FROM public.emenda_subempenho_cancelamentos WHERE tipo='cancelamento_formal'),
 'substituicoes',(SELECT count(*) FROM public.emenda_subempenho_cancelamentos WHERE tipo='substituicao_financeira'),
 'inconsistencias',(SELECT count(*) FROM public.emenda_l3_cancelamentos_painel c JOIN public.emenda_subempenhos s ON s.id=c.subempenho_id LEFT JOIN public.emenda_subempenhos n ON n.id=c.substituto_id WHERE s.status<>'cancelado' OR s.valor_subempenhado IS NOT NULL OR s.motivo_cancelamento IS DISTINCT FROM c.motivo OR public.emenda_l3_tem_pagamentos(s.id) OR (c.tipo='substituicao_financeira' AND (n.id IS NULL OR n.lancamento_id<>s.lancamento_id OR n.competencia_id<>s.competencia_id OR n.solicitacao_id<>s.solicitacao_id))),
 'travas_ativas',(SELECT count(*) FROM pg_trigger WHERE tgname IN ('guard_l3_cancelado','guard_l3_evento_consistente','guard_emenda_l3_imutavel') AND tgenabled IN ('O','A') AND NOT tgisinternal),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_subempenho_cancelamentos'::regclass),
 'anon_leitura',has_table_privilege('anon','public.emenda_subempenho_cancelamentos','SELECT') OR has_table_privilege('anon','public.emenda_l3_cancelamentos_painel','SELECT'),
 'escrita_direta',has_table_privilege('authenticated','public.emenda_subempenho_cancelamentos','INSERT,UPDATE,DELETE'),
 'rpc_anon',has_function_privilege('anon','public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE'),
 'interno_exposto',has_function_privilege('authenticated','public.emenda_l3_tem_pagamentos(uuid)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l3_validar_cancelamento(public.emenda_subempenhos,public.emenda_subempenhos)','EXECUTE'),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_l3_cancelamentos_painel'::regclass),false),
 'saldo_negativo',(SELECT count(*) FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0)
) AS fase_l3a;
COMMIT;
