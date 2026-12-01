DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $test$
DECLARE d uuid; n uuid:='50000000-0000-0000-0000-000000000001'; sub uuid; doc_ant jsonb; pol uuid; g text; orig_sub jsonb;
BEGIN
 SELECT id,subempenho_id,politica_id,to_jsonb(x) INTO d,sub,pol,doc_ant FROM public.emenda_subempenho_documentos x WHERE numero_sei='201';
 SELECT to_jsonb(x) INTO orig_sub FROM public.emenda_subempenhos x WHERE id=sub;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','201','https://example.org/201','2026-01-01');
 IF public.emenda_l_substituir_documento(d,'202','https://example.org/202','2026-01-01','Correção documental sintética','REV1','https://example.org/rev1',true,n)<>n THEN RAISE EXCEPTION 'ID incorreto'; END IF;
 IF public.emenda_l_substituir_documento(d,'202','https://example.org/202','2026-01-01','Correção documental sintética','REV1','https://example.org/rev1',true,n)<>n THEN RAISE EXCEPTION 'Falha idempotência'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenho_documentos x WHERE id=d) IS DISTINCT FROM doc_ant OR (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM orig_sub THEN RAISE EXCEPTION 'Original ou saldo/estado alterado'; END IF;
 IF (SELECT count(*) FROM public.emenda_subempenho_documentos_painel WHERE subempenho_id=sub AND tipo='solicitacao_liquidacao')<>1 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos_painel WHERE id=n AND revisao_documental=2 AND assinaturas_conferidas=0 AND status_documental='aguardando_assinaturas') THEN RAISE EXCEPTION 'Projeção/reconferência incorreta'; END IF;
 IF (SELECT count(*) FROM public.emenda_subempenho_assinaturas WHERE documento_id=d)<>1 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes WHERE id=n AND jsonb_array_length(snapshot_anterior->'assinaturas')=1) THEN RAISE EXCEPTION 'Evidência histórica perdida'; END IF;
 BEGIN PERFORM public.emenda_subempenho_assinar(d,g,'Outra Pessoa','Cargo Sintético','201','https://example.org/201','2026-01-01'); RAISE EXCEPTION 'Documento antigo assinável'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_concluir_documento(d); RAISE EXCEPTION 'Versão antiga concluível'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_subempenho_concluir_etapa(sub,'solicitacao_liquidacao'); RAISE EXCEPTION 'Conclusão sem versão aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_concluir_documento(n); RAISE EXCEPTION 'Conclusão sem assinatura aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_substituir_documento(d,'203','https://example.org/203','2026-01-01','Correção concorrente sintética','REV2','https://example.org/rev2',true,gen_random_uuid()); RAISE EXCEPTION 'Versão antiga substituída novamente'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 PERFORM public.emenda_subempenho_assinar(n,g,'Pessoa Conferida','Cargo Sintético','202','https://example.org/202','2026-01-01');
 IF NOT public.emenda_l_concluir_documento(n) THEN RAISE EXCEPTION 'Reconferência não concluiu'; END IF;
 BEGIN PERFORM public.emenda_l_substituir_documento(n,'203','https://example.org/203','2026-01-01','Tentativa etapa concluída','REV2','https://example.org/rev2',true,gen_random_uuid()); RAISE EXCEPTION 'Concluída substituída'; EXCEPTION WHEN check_violation THEN NULL; END;
END $test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $$ DECLARE d uuid; BEGIN
 SELECT id INTO d FROM public.emenda_subempenho_documentos WHERE numero_sei='301';
 BEGIN PERFORM public.emenda_l_substituir_documento(d,'302','https://example.org/302','2026-01-01','Tentativa sem autorização','REV','https://example.org/rev',true,gen_random_uuid()); RAISE EXCEPTION 'ACP substituiu'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN UPDATE public.emenda_subempenho_revisoes SET motivo='Alteração direta'; RAISE EXCEPTION 'Escrita direta'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
DO $$ BEGIN
 IF has_function_privilege('anon','public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l_concluir_interno(uuid,text,uuid)','EXECUTE') THEN RAISE EXCEPTION 'RPC exposta'; END IF;
 BEGIN DELETE FROM public.emenda_subempenho_revisoes; RAISE EXCEPTION 'Histórico removido'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
-- Encaminhamento K3 e aviso de valor fixo, ambos com versão explícita.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $test$
DECLARE sub uuid:='20000000-0000-0000-0000-000000000002'; d uuid; n uuid; a uuid; novo_aviso uuid; g text; pol uuid; antigo jsonb;
BEGIN
 d:=public.emenda_subempenho_documentar(sub,'movimento_liquidacao','210','https://example.org/210','2026-01-01');
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=d;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','210','https://example.org/210','2026-01-01');
 PERFORM public.emenda_subempenho_encaminhar(d,'211','https://example.org/211','2026-01-01');
 n:=public.emenda_l_substituir_documento(d,'212','https://example.org/212','2026-01-01','Corrigir conferência de envio','REV3','https://example.org/rev3',true,gen_random_uuid());
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos_painel WHERE id=n AND encaminhamento_id IS NULL AND assinaturas_conferidas=0) OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_encaminhamentos WHERE documento_id=d) THEN RAISE EXCEPTION 'Envio histórico ou nova pendência incorretos'; END IF;
 BEGIN PERFORM public.emenda_k_confirmar_envio(d,'211','https://example.org/211','2026-01-01'); RAISE EXCEPTION 'Envio antigo aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_k_confirmar_envio(n,'213','https://example.org/213','2026-01-01'); RAISE EXCEPTION 'Envio antes da reconferência aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_subempenho_assinar(n,g,'Pessoa Reconferida','Cargo Sintético','212','https://example.org/212','2026-01-01');
 IF NOT public.emenda_k_confirmar_envio(n,'213','https://example.org/213','2026-01-01') THEN RAISE EXCEPTION 'RPC K3 não confirmou'; END IF;
 IF (SELECT status FROM public.emenda_subempenhos WHERE id=sub)<>'em_liquidacao' THEN RAISE EXCEPTION 'Confirmação K3 não avançou'; END IF;
 a:=public.emenda_subempenho_documentar(sub,'aviso_subempenho','220','https://example.org/220','2026-01-01',100.00);
 SELECT to_jsonb(x) INTO antigo FROM public.emenda_subempenhos x WHERE id=sub;
 novo_aviso:=public.emenda_l_substituir_documento(a,'221','https://example.org/221','2026-01-01','Correção de referência documental','REV4','https://example.org/rev4',true,gen_random_uuid());
 IF (SELECT valor_documentado FROM public.emenda_subempenho_documentos WHERE id=novo_aviso)<>100.00 OR (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM antigo THEN RAISE EXCEPTION 'Valor ou estado alterado pela revisão'; END IF;
 BEGIN PERFORM public.emenda_subempenho_concluir_etapa(sub,'aviso_subempenho'); RAISE EXCEPTION 'Cliente obsoleto concluiu aviso sem versão'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF NOT public.emenda_l_concluir_documento(novo_aviso) THEN RAISE EXCEPTION 'RPC aviso não concluiu'; END IF;
 IF (SELECT valor_subempenhado FROM public.emenda_subempenhos WHERE id=sub)<>100.00 THEN RAISE EXCEPTION 'Conclusão de aviso incorreta'; END IF;
END $test$;
RESET ROLE;
