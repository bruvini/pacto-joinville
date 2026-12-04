-- Somente leitura após a instalação, antes de integrar a main.
SELECT jsonb_build_object('piso_p6',jsonb_build_object(
 'competencias',(SELECT count(*) FROM public.piso_competencias),
 'excepcionais',(SELECT count(*) FROM public.piso_competencias WHERE portaria_conferencia->>'bloqueio_financeiro'='true'),
 'manifestacoes_documentais',(SELECT count(*) FROM public.piso_competencias WHERE manifestacao_financeira_afc->>'modo'='acompanhamento_documental'),
 'autorizacoes_bancarias',(SELECT count(*) FROM public.piso_afc_conciliacoes WHERE autorizacao_saldo_anterior IS NOT NULL),
 'eventos',(SELECT count(*) FROM public.piso_p4_pagamentos),
 'guardas_execucao',(SELECT count(*) FROM pg_trigger WHERE tgname='trg_piso_p1b_execucao' AND tgfoid='public.piso_p4_guarda_movimento()'::regprocedure AND tgenabled='O'),
 'guardas_reconferencia',(SELECT count(*) FROM pg_trigger WHERE tgname LIKE 'trg_piso_p5_%' AND NOT tgisinternal AND tgenabled='O'),
 'guarda_trilha',(SELECT count(*) FROM pg_trigger WHERE tgname='trg_piso_p6_guardar_trilha' AND tgrelid='public.historico_logs'::regclass AND tgenabled='O'),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.piso_p4_pagamentos'::regclass),
 'anon_leitura',has_table_privilege('anon','public.piso_p4_pagamentos','SELECT'),
 'escrita_direta',has_table_privilege('authenticated','public.piso_p4_pagamentos','INSERT,UPDATE,DELETE'),
 'funcoes_anon',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND (p.proname LIKE 'piso_p4_%' OR p.proname LIKE 'piso_p5_%') AND has_function_privilege('anon',p.oid,'EXECUTE')),
 'rpc_operacionais',(SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('piso_p4_programar','piso_p4_confirmar_pagamento','piso_p4_comunicar','piso_p4_estado') AND has_function_privilege('authenticated',p.oid,'EXECUTE'))
)) AS resultado;
