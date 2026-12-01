-- PACTO Joinville / O0 — fotografia ampliada (somente leitura).
-- Saída agregada; não publicar resultados, hashes ou metadados de produção em GitHub.
-- Executar como operador autorizado, em uma única sessão. Não é migration.
-- Hash MD5 de linhas completas para comparação de integridade, não assinatura criptográfica.
-- Comparar em mesmo PostgreSQL/Timezone/DateStyle; mudanças legítimas devem ser conciliadas.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SET LOCAL DateStyle TO 'ISO, YMD';

WITH livros AS (
 SELECT 'emenda_ajustes_valor'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_ajustes_valor t
 UNION ALL
 SELECT 'emenda_anulacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_anulacoes t
 UNION ALL
 SELECT 'emenda_assinaturas_conferidas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_assinaturas_conferidas t
 UNION ALL
 SELECT 'emenda_blocos_pagamento'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_blocos_pagamento t
 UNION ALL
 SELECT 'emenda_competencias'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_competencias t
 UNION ALL
 SELECT 'emenda_competencias_filhas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_competencias_filhas t
 UNION ALL
 SELECT 'emenda_comprovantes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_comprovantes t
 UNION ALL
 SELECT 'emenda_conciliacoes_ne'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_conciliacoes_ne t
 UNION ALL
 SELECT 'emenda_documentos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_documentos t
 UNION ALL
 SELECT 'emenda_encerramentos_sem_execucao'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_encerramentos_sem_execucao t
 UNION ALL
 SELECT 'emenda_envios_sefaz'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_envios_sefaz t
 UNION ALL
 SELECT 'emenda_etapas_documentais'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_etapas_documentais t
 UNION ALL
 SELECT 'emenda_fluxo_assinaturas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_fluxo_assinaturas t
 UNION ALL
 SELECT 'emenda_fluxo_documentos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_fluxo_documentos t
 UNION ALL
 SELECT 'emenda_fontes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_fontes t
 UNION ALL
 SELECT 'emenda_historico'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_historico t
 UNION ALL
 SELECT 'emenda_lancamento_meses'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_lancamento_meses t
 UNION ALL
 SELECT 'emenda_lancamentos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_lancamentos t
 UNION ALL
 SELECT 'emenda_liberacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_liberacoes t
 UNION ALL
 SELECT 'emenda_ne_competencias'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_ne_competencias t
 UNION ALL
 SELECT 'emenda_pagamento_ajustes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_ajustes t
 UNION ALL
 SELECT 'emenda_pagamento_comprovantes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_comprovantes t
 UNION ALL
 SELECT 'emenda_pagamento_conciliacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_conciliacoes t
 UNION ALL
 SELECT 'emenda_pagamento_parcelas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_parcelas t
 UNION ALL
 SELECT 'emenda_pagamento_programacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_programacoes t
 UNION ALL
 SELECT 'emenda_pagamento_retificacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pagamento_retificacoes t
 UNION ALL
 SELECT 'emenda_pareceres_financeiros'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_pareceres_financeiros t
 UNION ALL
 SELECT 'emenda_solicitacoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_solicitacoes t
 UNION ALL
 SELECT 'emenda_subempenho_assinaturas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenho_assinaturas t
 UNION ALL
 SELECT 'emenda_subempenho_conclusoes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenho_conclusoes t
 UNION ALL
 SELECT 'emenda_subempenho_documentos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenho_documentos t
 UNION ALL
 SELECT 'emenda_subempenho_encaminhamentos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenho_encaminhamentos t
 UNION ALL
 SELECT 'emenda_subempenho_matrizes'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenho_matrizes t
 UNION ALL
 SELECT 'emenda_subempenhos'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emenda_subempenhos t
 UNION ALL
 SELECT 'emendas'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.emendas t
 UNION ALL
 SELECT 'assinaturas_config'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.assinaturas_config t
 UNION ALL
 SELECT 'assinaturas_etapa'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.assinaturas_etapa t
 UNION ALL
 SELECT 'assinaturas_lancamento'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.assinaturas_lancamento t
 UNION ALL
 SELECT 'assinaturas_lote_evidencias'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.assinaturas_lote_evidencias t
 UNION ALL
 SELECT 'assinaturas_manual_override'::text AS tabela, count(*) AS linhas,
  md5(coalesce(string_agg(md5(to_jsonb(t)::text), '' ORDER BY md5(to_jsonb(t)::text)), '')) AS fingerprint
 FROM public.assinaturas_manual_override t
), relacoes AS (
 SELECT c.oid, c.relname, c.relkind, c.relrowsecurity, c.relforcerowsecurity, c.reloptions
 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='public' AND c.relkind IN ('r','p','v','m')
 AND (c.relname='emendas' OR left(c.relname,7)='emenda_' OR left(c.relname,12)='assinaturas_')
), funcoes AS (
 SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args,
 p.prosecdef, p.proconfig, md5(pg_get_functiondef(p.oid)) AS fingerprint,
 has_function_privilege('anon',p.oid,'EXECUTE') AS anon_exec,
 has_function_privilege('authenticated',p.oid,'EXECUTE') AS auth_exec
 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE n.nspname='public' AND p.prokind IN ('f','p')
 AND (left(p.proname,7)='emenda_' OR p.proname LIKE '%assinatura%')
), contratos AS (
 SELECT 'relacao' AS tipo, r.relname AS objeto,
 md5(jsonb_build_object('kind',r.relkind,'rls',r.relrowsecurity,'force_rls',r.relforcerowsecurity,
 'options',r.reloptions,'view',CASE WHEN r.relkind IN ('v','m') THEN pg_get_viewdef(r.oid,true) END,
 'columns',(SELECT jsonb_agg(jsonb_build_array(a.attname,format_type(a.atttypid,a.atttypmod),a.attnotnull,
 pg_get_expr(d.adbin,d.adrelid)) ORDER BY a.attnum) FROM pg_attribute a
 LEFT JOIN pg_attrdef d ON d.adrelid=a.attrelid AND d.adnum=a.attnum
 WHERE a.attrelid=r.oid AND a.attnum>0 AND NOT a.attisdropped))::text) AS fingerprint
 FROM relacoes r
 UNION ALL SELECT 'funcao',proname||'('||args||')',
 md5(jsonb_build_array(fingerprint,prosecdef,proconfig,anon_exec,auth_exec)::text) FROM funcoes
 UNION ALL SELECT 'trigger',r.relname||'.'||t.tgname,md5(jsonb_build_array(pg_get_triggerdef(t.oid),t.tgenabled)::text)
 FROM pg_trigger t JOIN relacoes r ON r.oid=t.tgrelid WHERE NOT t.tgisinternal
 UNION ALL SELECT 'constraint',r.relname||'.'||c.conname,md5(pg_get_constraintdef(c.oid))
 FROM pg_constraint c JOIN relacoes r ON r.oid=c.conrelid
 UNION ALL SELECT 'policy',p.tablename||'.'||p.policyname,md5(to_jsonb(p)::text)
 FROM pg_policies p JOIN relacoes r ON r.relname=p.tablename WHERE p.schemaname='public'
 UNION ALL SELECT 'grant',r.relname||'.'||roles.nome||'.'||priv.nome,
 md5(has_table_privilege(roles.nome,r.oid,priv.nome)::text)
 FROM relacoes r CROSS JOIN (VALUES ('anon'),('authenticated')) roles(nome)
 CROSS JOIN (VALUES ('SELECT'),('INSERT'),('UPDATE'),('DELETE'),('TRUNCATE'),('REFERENCES'),('TRIGGER')) priv(nome)
 UNION ALL SELECT 'index',i.tablename||'.'||i.indexname,md5(i.indexdef)
 FROM pg_indexes i JOIN relacoes r ON r.relname=i.tablename WHERE i.schemaname='public'
)
SELECT jsonb_build_object(
 'capturado_em',clock_timestamp(),'postgres',current_setting('server_version'),
 'timezone',current_setting('TimeZone'),'datestyle',current_setting('DateStyle'),
 'livros',(SELECT jsonb_agg(to_jsonb(l) ORDER BY tabela) FROM livros l),
 'fingerprint_livros',(SELECT md5(string_agg(tabela||':'||linhas||':'||fingerprint,'|' ORDER BY tabela)) FROM livros),
 'contratos',(SELECT jsonb_agg(to_jsonb(c) ORDER BY tipo,objeto) FROM contratos c),
 'fingerprint_contratos',(SELECT md5(string_agg(tipo||':'||objeto||':'||fingerprint,'|' ORDER BY tipo,objeto,fingerprint)) FROM contratos),
 'tabelas_emendas_no_catalogo',(SELECT count(*) FROM relacoes WHERE relkind IN ('r','p') AND (relname='emendas' OR left(relname,7)='emenda_')),
 'historico_migrations',(SELECT jsonb_agg(version ORDER BY version) FROM supabase_migrations.schema_migrations),
 'financeiro',(SELECT jsonb_build_object('ne_emitida',coalesce(sum(valor_ne_emitida),0),'ne_liquida',coalesce(sum(ne_liquida),0),'anulado',coalesce(sum(total_anulado),0),'reservas',coalesce(sum(distribuido_competencias),0),'compromissos_novos',coalesce(sum(compromissos_novos),0),'liberacoes_legadas',coalesce(sum(liberacoes_legadas),0),'pago_novo',coalesce(sum(pago_liquido_novo),0),'pago_legado',coalesce(sum(pago_legado),0)) FROM public.emenda_f_ne_painel)
) AS auditoria_o0;
COMMIT;
