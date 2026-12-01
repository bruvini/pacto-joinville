BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'revisoes',(SELECT count(*) FROM public.emenda_subempenho_revisoes),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_subempenho_revisoes'::regclass),
 'anon_leitura',has_table_privilege('anon','public.emenda_subempenho_revisoes','SELECT'),
 'escrita_direta',has_table_privilege('authenticated','public.emenda_subempenho_revisoes','INSERT,UPDATE,DELETE'),
 'rpc_anon',has_function_privilege('anon','public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE'),
 'interno_exposto',has_function_privilege('authenticated','public.emenda_l_concluir_interno(uuid,text,uuid)','EXECUTE'),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_subempenho_documentos_painel'::regclass),false),
 'duplicados_vigentes',(SELECT count(*) FROM (SELECT subempenho_id,tipo FROM public.emenda_subempenho_documentos_painel GROUP BY 1,2 HAVING count(*)>1) x),
 'revisoes_inconsistentes',(SELECT count(*) FROM public.emenda_subempenho_revisoes r JOIN public.emenda_subempenho_documentos a ON a.id=r.documento_anterior_id JOIN public.emenda_subempenho_documentos n ON n.id=r.documento_novo_id WHERE a.tipo<>n.tipo OR a.tipo<>r.tipo OR a.valor_documentado IS DISTINCT FROM n.valor_documentado OR a.politica_id IS DISTINCT FROM n.politica_id OR EXISTS(SELECT 1 FROM public.emenda_subempenho_conclusoes c WHERE c.documento_id=a.id))
) AS fase_l2;
COMMIT;