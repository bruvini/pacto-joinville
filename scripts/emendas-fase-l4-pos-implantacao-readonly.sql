BEGIN TRANSACTION READ ONLY;
SELECT jsonb_build_object(
 'conciliacoes_historicas',(SELECT count(*) FROM public.emenda_conciliacoes_ne),
 'conciliacoes_vigentes',(SELECT count(*) FROM public.emenda_l4_conciliacoes_vigentes),
 'reaberturas',(SELECT count(*) FROM public.emenda_l4_reaberturas),
 'multiplas_vigentes',(SELECT count(*) FROM (SELECT solicitacao_id FROM public.emenda_l4_conciliacoes_vigentes GROUP BY 1 HAVING count(*)>1) q),
 'inconsistencias',(SELECT count(*) FROM public.emenda_solicitacoes s WHERE (s.status='encerrada') IS DISTINCT FROM EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.solicitacao_id=s.id))+
 (SELECT count(*) FROM public.emenda_l4_reaberturas r JOIN public.emenda_conciliacoes_ne c ON c.id=r.conciliacao_id WHERE r.snapshot_anterior->'conciliacao' IS DISTINCT FROM to_jsonb(c) OR ROW(r.emenda_id,r.lancamento_id,r.solicitacao_id) IS DISTINCT FROM ROW(c.emenda_id,c.lancamento_id,c.solicitacao_id)),
 'saldo_negativo',(SELECT count(*) FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0),
 'rls',(SELECT relrowsecurity FROM pg_class WHERE oid='public.emenda_l4_reaberturas'::regclass),
 'anon_leitura',has_table_privilege('anon','public.emenda_l4_reaberturas','SELECT') OR has_table_privilege('anon','public.emenda_l4_conciliacoes_vigentes','SELECT'),
 'escrita_direta',has_table_privilege('authenticated','public.emenda_l4_reaberturas','INSERT,UPDATE,DELETE'),
 'rpc_anon',has_function_privilege('anon','public.emenda_l4_reabrir_ne(uuid,text,text,text,date,boolean,uuid)','EXECUTE'),
 'rpc_authenticated',has_function_privilege('authenticated','public.emenda_l4_reabrir_ne(uuid,text,text,text,date,boolean,uuid)','EXECUTE'),
 'painel_invoker',coalesce((SELECT 'security_invoker=true'=ANY(reloptions) FROM pg_class WHERE oid='public.emenda_l4_conciliacoes_vigentes'::regclass),false)
) AS fase_l4;
COMMIT;