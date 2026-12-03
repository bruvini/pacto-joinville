BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'guardas',(SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal AND tgenabled IN ('O','A') AND tgname IN ('trg_pvh_guard_pagamento_efetivo','trg_pvh_guard_conclusao_pagamento')),
 'funcoes_invoker',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('pvh_guard_pagamento_efetivo','pvh_guard_conclusao_pagamento') AND NOT p.prosecdef),
 'funcoes_expostas',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('pvh_guard_pagamento_efetivo','pvh_guard_conclusao_pagamento') AND (has_function_privilege('anon',p.oid,'EXECUTE') OR has_function_privilege('authenticated',p.oid,'EXECUTE'))),
 'programacoes_sem_valor_pago',(SELECT count(*) FROM public.pvh_pagamentos WHERE valor_pago IS NULL AND NULLIF(btrim(programacao_sei_numero),'') IS NOT NULL)
) AS pvh_programacao;
COMMIT;
