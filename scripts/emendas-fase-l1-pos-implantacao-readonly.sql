BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'retificacoes', (SELECT count(*) FROM public.emenda_subempenho_retificacoes),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_subempenho_retificacoes'::regclass),
 'anon_leitura',has_table_privilege('anon','public.emenda_subempenho_retificacoes','SELECT'),
 'authenticated_escrita_direta',has_table_privilege('authenticated','public.emenda_subempenho_retificacoes','INSERT,UPDATE,DELETE'),
 'rpc_anon',has_function_privilege('anon','public.emenda_l_retificar_link(uuid,integer,text,text,text,date,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l_retificar_link(uuid,integer,text,text,text,date,boolean,uuid)','EXECUTE'),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_subempenho_documentos_painel'::regclass),false),
 'divergencias_link',(SELECT count(*) FROM public.emenda_subempenho_documentos d JOIN public.emenda_subempenho_documentos_painel p ON p.id=d.id WHERE p.link_sei IS DISTINCT FROM coalesce((SELECT r.link_novo FROM public.emenda_subempenho_retificacoes r WHERE r.documento_id=d.id ORDER BY versao DESC LIMIT 1),d.link_sei))
) AS fase_l1;
COMMIT;