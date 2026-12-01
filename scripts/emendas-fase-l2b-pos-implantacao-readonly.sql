BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'revisoes_concluidas_origem',(SELECT count(*) FROM public.emenda_subempenho_revisoes WHERE conclusao_anterior_id IS NOT NULL),
 'reconferencias_pendentes',(SELECT count(*) FROM public.emenda_subempenho_documentos_painel WHERE reconferencia_pendente),
 'nes_com_multiplas_reconferencias',(SELECT count(*) FROM (SELECT s.lancamento_id FROM public.emenda_subempenho_documentos_painel d JOIN public.emenda_subempenhos s ON s.id=d.subempenho_id WHERE d.reconferencia_pendente GROUP BY 1 HAVING count(*)>1) q),
 'revisoes_inconsistentes',(SELECT count(*) FROM public.emenda_subempenho_revisoes r JOIN public.emenda_subempenho_documentos a ON a.id=r.documento_anterior_id JOIN public.emenda_subempenho_documentos n ON n.id=r.documento_novo_id LEFT JOIN public.emenda_subempenho_conclusoes c ON c.documento_id=a.id WHERE a.tipo<>n.tipo OR a.tipo<>r.tipo OR a.valor_documentado IS DISTINCT FROM n.valor_documentado OR a.politica_id IS DISTINCT FROM n.politica_id OR c.id IS DISTINCT FROM r.conclusao_anterior_id),
 'travas_ativas',(SELECT count(*) FROM pg_trigger WHERE tgname='guard_l2b_reconferencia' AND tgenabled IN ('O','A') AND NOT tgisinternal),
 'rpc_anon',has_function_privilege('anon','public.emenda_l_revisar_concluida(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l_revisar_concluida(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE'),
 'interno_exposto',has_function_privilege('authenticated','public.emenda_l_revisar_interno(uuid,text,text,date,text,text,text,boolean,uuid,boolean)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l2b_pendente(uuid)','EXECUTE'),
 'escrita_direta',has_table_privilege('authenticated','public.emenda_subempenho_revisoes','INSERT,UPDATE,DELETE'),
 'anon_leitura',has_table_privilege('anon','public.emenda_subempenho_revisoes','SELECT'),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_subempenho_revisoes'::regclass),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_subempenho_documentos_painel'::regclass),false)
) AS fase_l2b;
COMMIT;