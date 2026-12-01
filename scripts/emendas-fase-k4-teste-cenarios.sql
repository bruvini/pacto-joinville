-- Apenas fixture PostgreSQL descartável.
DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_sub_matriz_institucional) THEN RAISE EXCEPTION 'Aprovação automática'; END IF; END $$;
INSERT INTO public.emendas VALUES('10000000-0000-0000-0000-000000000002');
INSERT INTO public.emenda_subempenhos(id,emenda_id,lancamento_id,status) VALUES
 ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002','rascunho'),
 ('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000002','rascunho');
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $$ BEGIN
 BEGIN PERFORM public.emenda_k_matriz_institucional_homologar('X','https://example.org','Teste sem permissão'); RAISE EXCEPTION 'ACP homologou'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN PERFORM public.emenda_subempenho_documentar('20000000-0000-0000-0000-000000000002','solicitacao_liquidacao','201','https://example.org/201','2026-01-01'); RAISE EXCEPTION 'Sem política'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ BEGIN IF public.emenda_k_matriz_institucional_homologar('INST1','https://example.org/inst1','Aprovação institucional sintética')<>1 THEN RAISE EXCEPTION 'Versão inválida'; END IF;
 IF public.emenda_k_matriz_institucional_homologar('INST1','https://example.org/inst1','Aprovação institucional sintética')<>1 THEN RAISE EXCEPTION 'Idempotência'; END IF; END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
SELECT public.emenda_subempenho_documentar('20000000-0000-0000-0000-000000000002','solicitacao_liquidacao','201','https://example.org/201','2026-01-01');
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
SELECT public.emenda_k_matriz_institucional_homologar('INST2','https://example.org/inst2','Nova aprovação institucional sintética');
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
SELECT public.emenda_subempenho_documentar('20000000-0000-0000-0000-000000000003','solicitacao_liquidacao','301','https://example.org/301','2026-01-01');
RESET ROLE;
DO $$ BEGIN
 IF (SELECT i.versao FROM public.emenda_subempenho_documentos d JOIN public.emenda_subempenho_matrizes m ON m.id=d.politica_id JOIN public.emenda_sub_matriz_institucional i ON i.id=m.politica_institucional_id WHERE d.numero_sei='201')<>1 THEN RAISE EXCEPTION 'Documento histórico alterado'; END IF;
 IF (SELECT i.versao FROM public.emenda_subempenho_documentos d JOIN public.emenda_subempenho_matrizes m ON m.id=d.politica_id JOIN public.emenda_sub_matriz_institucional i ON i.id=m.politica_institucional_id WHERE d.numero_sei='301')<>2 THEN RAISE EXCEPTION 'Versão vigente não aplicada'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_matrizes WHERE emenda_id='10000000-0000-0000-0000-000000000001' AND politica_institucional_id IS NOT NULL) THEN RAISE EXCEPTION 'Exceção preexistente alterada'; END IF;
 IF has_function_privilege('authenticated','public.emenda_k_resolver_matriz(uuid,text)','EXECUTE') THEN RAISE EXCEPTION 'Resolução exposta'; END IF;
 BEGIN UPDATE public.emenda_sub_matriz_institucional SET justificativa='Alteração indevida' WHERE versao=1; RAISE EXCEPTION 'Política mutável'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
