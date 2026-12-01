-- Fixture descartável fase_k, após K4. Nenhuma chamada produtiva.
DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $test$
DECLARE d uuid; sub uuid; k uuid:='40000000-0000-0000-0000-000000000001'; orig jsonb; estado text; ass bigint; env bigint; conc bigint;
BEGIN
 SELECT id,subempenho_id,to_jsonb(x) INTO d,sub,orig FROM public.emenda_subempenho_documentos x WHERE numero_sei='101';
 SELECT status INTO estado FROM public.emenda_subempenhos WHERE id=sub;
 SELECT count(*) INTO ass FROM public.emenda_subempenho_assinaturas WHERE documento_id=d;
 SELECT count(*) INTO env FROM public.emenda_subempenho_encaminhamentos WHERE documento_id=d;
 SELECT count(*) INTO conc FROM public.emenda_subempenho_conclusoes WHERE documento_id=d;
 IF public.emenda_l_retificar_link(d,0,'https://example.org/corrigido','Corrigir endereço eletrônico','101','2026-01-01',true,k)<>k THEN RAISE EXCEPTION 'Erro retificação'; END IF;
 IF public.emenda_l_retificar_link(d,0,'https://example.org/corrigido','Corrigir endereço eletrônico','101','2026-01-01',true,k)<>k THEN RAISE EXCEPTION 'Erro idempotência'; END IF;
 IF (SELECT link_sei FROM public.emenda_subempenho_documentos_painel WHERE id=d)<>'https://example.org/corrigido' THEN RAISE EXCEPTION 'Projeção incorreta'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenho_documentos x WHERE id=d) IS DISTINCT FROM orig THEN RAISE EXCEPTION 'Original alterado'; END IF;
 IF (SELECT status FROM public.emenda_subempenhos WHERE id=sub)<>estado OR
 (SELECT count(*) FROM public.emenda_subempenho_assinaturas WHERE documento_id=d)<>ass OR
 (SELECT count(*) FROM public.emenda_subempenho_encaminhamentos WHERE documento_id=d)<>env OR
 (SELECT count(*) FROM public.emenda_subempenho_conclusoes WHERE documento_id=d)<>conc THEN RAISE EXCEPTION 'Estado ou evidência alterados'; END IF;
 BEGIN PERFORM public.emenda_l_retificar_link(d,0,'https://example.org/outro','Outra correção sintética','101','2026-01-01',true,gen_random_uuid()); RAISE EXCEPTION 'Versão obsoleta aceita'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 BEGIN PERFORM public.emenda_l_retificar_link(d,1,'https://example.org/outro','Outra correção sintética','999','2026-01-01',true,gen_random_uuid()); RAISE EXCEPTION 'Substituição aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_retificar_link(d,1,'https://example.org/outro','Outra correção sintética','101','2026-01-01',false,gen_random_uuid()); RAISE EXCEPTION 'Sem ateste'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_l_retificar_link(d,1,'https://example.org/101','Restaurar link original conferido','101','2026-01-01',true,gen_random_uuid());
 IF (SELECT count(*) FROM public.emenda_subempenho_retificacoes WHERE documento_id=d)<>2 THEN RAISE EXCEPTION 'Histórico incorreto'; END IF;
END
$test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $$ DECLARE d uuid; BEGIN SELECT id INTO d FROM public.emenda_subempenho_documentos WHERE numero_sei='101';
 BEGIN PERFORM public.emenda_l_retificar_link(d,2,'https://example.org/acp','Tentativa indevida de alterar','101','2026-01-01',true,gen_random_uuid()); RAISE EXCEPTION 'ACP autorizada indevidamente'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN UPDATE public.emenda_subempenho_retificacoes SET motivo='alteração direta'; RAISE EXCEPTION 'Escrita direta'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
INSERT INTO public.emenda_conciliacoes_ne(lancamento_id) VALUES('30000000-0000-0000-0000-000000000001');
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ DECLARE d uuid; BEGIN SELECT id INTO d FROM public.emenda_subempenho_documentos WHERE numero_sei='101';
 BEGIN PERFORM public.emenda_l_retificar_link(d,2,'https://example.org/fechada','Tentativa de alteração fechada','101','2026-01-01',true,gen_random_uuid()); RAISE EXCEPTION 'NE encerrada aceita'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
RESET ROLE;
DO $$ BEGIN
 BEGIN DELETE FROM public.emenda_subempenho_retificacoes; RAISE EXCEPTION 'Histórico excluído'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF has_function_privilege('anon','public.emenda_l_retificar_link(uuid,integer,text,text,text,date,boolean,uuid)','EXECUTE') THEN RAISE EXCEPTION 'Anon exposto'; END IF;
END $$;
