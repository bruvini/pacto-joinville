-- As funções documentais D2 e matriz estruturada são as reais do repositório.
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
SET ROLE authenticated;
SELECT public.emenda_sub_matriz_padrao_homologar('10000000-0000-0000-0000-000000000001','REF','https://example.org/ref','Aprovação administrativa sintética');
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $test$
DECLARE sub uuid:='20000000-0000-0000-0000-000000000001'; doc uuid; v integer;
 a jsonb:='{"numero":"101","link":"","data":"2026-01-01","valorAviso":""}';
 b jsonb:='{"numero":"101","link":"https://example.org/101","data":"2026-01-01","valorAviso":""}';
BEGIN
 v:=public.emenda_k_rascunho_salvar(sub,'solicitacao_liquidacao',0,a);
 IF v<>1 THEN RAISE EXCEPTION 'Versão inicial incorreta'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos WHERE subempenho_id=sub) THEN RAISE EXCEPTION 'Blur formalizou indevidamente'; END IF;
 IF public.emenda_k_rascunho_salvar(sub,'solicitacao_liquidacao',1,a)<>1 THEN RAISE EXCEPTION 'Repetição não idempotente'; END IF;
 v:=public.emenda_k_rascunho_salvar(sub,'solicitacao_liquidacao',1,b);
 IF v<>2 THEN RAISE EXCEPTION 'Revisão incorreta'; END IF;
 BEGIN PERFORM public.emenda_k_rascunho_salvar(sub,'solicitacao_liquidacao',1,a); RAISE EXCEPTION 'Conflito não bloqueado'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 BEGIN PERFORM public.emenda_k_documentar_rascunho(sub,'solicitacao_liquidacao',1); RAISE EXCEPTION 'Formalização obsoleta não bloqueada'; EXCEPTION WHEN serialization_failure THEN NULL; END;
 doc:=public.emenda_k_documentar_rascunho(sub,'solicitacao_liquidacao',2);
 IF public.emenda_k_documentar_rascunho(sub,'solicitacao_liquidacao',2)<>doc THEN RAISE EXCEPTION 'Formalização não idempotente'; END IF;
 BEGIN PERFORM public.emenda_k_rascunho_salvar(sub,'solicitacao_liquidacao',2,a); RAISE EXCEPTION 'Documento formalizado editável'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_subempenho_assinar(doc,'Membro da Comissão de Gestão e Controle de Despesa','Comissão Teste','Comissão','101','https://example.org/101','2026-01-01');
 PERFORM public.emenda_subempenho_concluir_etapa(sub,'solicitacao_liquidacao');
 doc:=public.emenda_subempenho_documentar(sub,'movimento_liquidacao','102','https://example.org/102','2026-01-01',NULL);
 BEGIN PERFORM public.emenda_k_confirmar_envio(doc,'103','https://example.org/103','2026-01-01'); RAISE EXCEPTION 'Envio sem assinatura'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_subempenho_assinar(doc,'Membro da Comissão de Gestão e Controle de Despesa','Comissão Teste','Comissão','102','https://example.org/102','2026-01-01');
 IF NOT public.emenda_k_confirmar_envio(doc,'103','https://example.org/103','2026-01-01') THEN RAISE EXCEPTION 'Envio falhou'; END IF;
 IF NOT public.emenda_k_confirmar_envio(doc,'103','https://example.org/103','2026-01-01') THEN RAISE EXCEPTION 'Repetição falhou'; END IF;
 IF (SELECT count(*) FROM public.emenda_subempenho_encaminhamentos WHERE documento_id=doc)<>1 THEN RAISE EXCEPTION 'Envio duplicado'; END IF;
 IF (SELECT status FROM public.emenda_subempenhos WHERE id=sub)<>'em_liquidacao' THEN RAISE EXCEPTION 'Etapa 3 não liberada'; END IF;
 v:=public.emenda_k_rascunho_salvar(sub,'aviso_subempenho',0,'{"numero":"104","link":"https://example.org/104","data":"2026-01-01","valorAviso":"R$ 1.234,56"}');
 doc:=public.emenda_k_documentar_rascunho(sub,'aviso_subempenho',v);
 IF (SELECT valor_documentado FROM public.emenda_subempenho_documentos WHERE id=doc)<>1234.56 THEN RAISE EXCEPTION 'Valor incorreto'; END IF;
END
$test$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
DO $$ BEGIN
 BEGIN PERFORM public.emenda_k_rascunho_salvar('20000000-0000-0000-0000-000000000001','aviso_subempenho',1,'{}'); RAISE EXCEPTION 'ACO escreveu'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN INSERT INTO public.emenda_subempenho_rascunhos DEFAULT VALUES; RAISE EXCEPTION 'Escrita direta permitida'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
DO $anon$ BEGIN IF has_function_privilege('anon','public.emenda_k_rascunho_salvar(uuid,text,integer,jsonb)','EXECUTE') OR has_table_privilege('anon','public.emenda_subempenho_rascunhos','SELECT') THEN RAISE EXCEPTION 'Anon exposto'; END IF; END $anon$;
