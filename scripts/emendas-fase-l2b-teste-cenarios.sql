DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
BEGIN;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE sub uuid:='20000000-0000-0000-0000-000000000002'; em uuid:='10000000-0000-0000-0000-000000000002'; lanc uuid:='30000000-0000-0000-0000-000000000002';
 d uuid; n uuid; aviso uuid; mov uuid; g text; pol uuid; c uuid; antes jsonb; pago jsonb; concl jsonb; outras jsonb;
BEGIN
 SELECT id,politica_id INTO d,pol FROM public.emenda_subempenho_documentos_painel WHERE subempenho_id=sub AND tipo='solicitacao_liquidacao';
 SELECT id INTO aviso FROM public.emenda_subempenho_documentos_painel WHERE subempenho_id=sub AND tipo='aviso_subempenho';
 SELECT id INTO mov FROM public.emenda_subempenho_documentos_painel WHERE subempenho_id=sub AND tipo='movimento_liquidacao';
 SELECT id,to_jsonb(x) INTO c,concl FROM public.emenda_subempenho_conclusoes x WHERE documento_id=d;
 SELECT to_jsonb(x) INTO antes FROM public.emenda_subempenhos x WHERE id=sub;
 SELECT jsonb_agg(to_jsonb(x)) INTO pago FROM public.emenda_pagamento_comprovantes x WHERE subempenho_id=sub;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
 BEGIN PERFORM public.emenda_l_revisar_concluida(d,'901','https://example.org/901','2026-01-01','Correção sem autorização','REV','https://example.org/rev',true,gen_random_uuid()); RAISE EXCEPTION 'ACP iniciou revisão'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
 n:=gen_random_uuid();
 IF public.emenda_l_revisar_concluida(d,'901','https://example.org/901','2026-01-01','Correção de evidência concluída','REV','https://example.org/rev',true,n)<>n THEN RAISE EXCEPTION 'ID incorreto'; END IF;
 IF public.emenda_l_revisar_concluida(d,'901','https://example.org/901','2026-01-01','Correção de evidência concluída','REV','https://example.org/rev',true,n)<>n THEN RAISE EXCEPTION 'Idempotência'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos_painel WHERE id=n AND reconferencia_pendente AND revisao_de_concluida AND assinaturas_conferidas=0) THEN RAISE EXCEPTION 'Pendência não projetada'; END IF;
 IF (SELECT conclusao_anterior_id FROM public.emenda_subempenho_revisoes WHERE id=n) IS DISTINCT FROM c THEN RAISE EXCEPTION 'Conclusão histórica não vinculada'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM antes THEN RAISE EXCEPTION 'Estado financeiro alterado'; END IF;
 BEGIN PERFORM public.emenda_l_revisar_concluida(aviso,'902','https://example.org/902','2026-01-01','Outra revisão simultânea','REV2','https://example.org/rev2',true,gen_random_uuid()); RAISE EXCEPTION 'Revisão simultânea aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_concluir_documento(n); RAISE EXCEPTION 'Reconferência sem assinatura'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.emenda_pagamento_programacoes(emenda_id,subempenho_id,valor) VALUES(em,sub,1); RAISE EXCEPTION 'Pagamento permitido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.emenda_anulacoes(emenda_id,lancamento_id,valor) VALUES(em,lanc,1); RAISE EXCEPTION 'Anulação permitida'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.emenda_conciliacoes_ne(emenda_id,lancamento_id) VALUES(em,lanc); RAISE EXCEPTION 'Fechamento permitido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.emenda_solicitacoes SET valor=90 WHERE id=lanc; RAISE EXCEPTION 'NE alterada'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.emenda_subempenhos SET valor_subempenhado=99 WHERE id=sub; RAISE EXCEPTION 'Valor alterado'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l_concluir_documento(d); RAISE EXCEPTION 'Versão antiga aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 -- Outro subempenho da mesma NE também fica bloqueado; outra NE segue disponível.
 BEGIN INSERT INTO public.emenda_pagamento_programacoes(emenda_id,subempenho_id,valor) SELECT emenda_id,id,1 FROM public.emenda_subempenhos WHERE id='20000000-0000-0000-0000-000000000003'; RAISE EXCEPTION 'Outro subempenho da mesma NE movimentado'; EXCEPTION WHEN check_violation THEN NULL; END;
 INSERT INTO public.emenda_pagamento_programacoes(emenda_id,subempenho_id,valor) SELECT emenda_id,id,1 FROM public.emenda_subempenhos WHERE id='20000000-0000-0000-0000-000000000004';
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
 PERFORM public.emenda_subempenho_assinar(n,g,'Pessoa Reconferida','Cargo Sintético','901','https://example.org/901','2026-01-01');
 IF NOT public.emenda_l_concluir_documento(n) THEN RAISE EXCEPTION 'Reconferência não concluiu'; END IF;
 IF public.emenda_l2b_pendente(lanc) IS NOT NULL THEN RAISE EXCEPTION 'Trava não liberada'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM antes OR
 (SELECT to_jsonb(x) FROM public.emenda_subempenho_conclusoes x WHERE id=c) IS DISTINCT FROM concl OR
 (SELECT jsonb_agg(to_jsonb(x)) FROM public.emenda_pagamento_comprovantes x WHERE subempenho_id=sub) IS DISTINCT FROM pago
 THEN RAISE EXCEPTION 'Ato anterior, estado ou pagamento alterado'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos_painel WHERE id=aviso AND status_documental='concluido') THEN RAISE EXCEPTION 'Etapa posterior invalidada'; END IF;
 INSERT INTO public.emenda_pagamento_programacoes(emenda_id,subempenho_id,valor) VALUES(em,sub,1);
 -- Reconferir movimento concluído pelo padrão K3.
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
 n:=public.emenda_l_revisar_concluida(mov,'903','https://example.org/903','2026-01-01','Reconferência de envio concluído','REV3','https://example.org/rev3',true,gen_random_uuid());
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=n;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(n,g,'Pessoa Reconferida','Cargo Sintético','903','https://example.org/903','2026-01-01');
 BEGIN PERFORM public.emenda_l_concluir_documento(n); RAISE EXCEPTION 'Sem envio aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF NOT public.emenda_k_confirmar_envio(n,'904','https://example.org/904','2026-01-01') THEN RAISE EXCEPTION 'K3 não reconferiu'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM antes THEN RAISE EXCEPTION 'K3 retrocedeu estado'; END IF;
 n:=public.emenda_l_revisar_concluida(aviso,'905','https://example.org/905','2026-01-01','Reconferir aviso efetivo concluído','REV4','https://example.org/rev4',true,gen_random_uuid());
 IF NOT public.emenda_l_concluir_documento(n) THEN RAISE EXCEPTION 'Aviso não reconferido'; END IF;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=sub) IS DISTINCT FROM antes THEN RAISE EXCEPTION 'Aviso alterou valor/estado'; END IF;
 INSERT INTO public.emenda_conciliacoes_ne(emenda_id,lancamento_id) VALUES(em,lanc);
 BEGIN PERFORM public.emenda_l_revisar_concluida(n,'906','https://example.org/906','2026-01-01','NE conciliada não permite revisão','REV5','https://example.org/rev5',true,gen_random_uuid()); RAISE EXCEPTION 'NE encerrada aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
END $test$;
DO $$ BEGIN
 IF has_function_privilege('anon','public.emenda_l_revisar_concluida(uuid,text,text,date,text,text,text,boolean,uuid)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l_revisar_interno(uuid,text,text,date,text,text,text,boolean,uuid,boolean)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l2b_pendente(uuid)','EXECUTE') THEN RAISE EXCEPTION 'RPC exposta'; END IF;
 IF (SELECT count(*) FROM pg_trigger WHERE tgname='guard_l2b_reconferencia' AND NOT tgisinternal)<>24 THEN RAISE EXCEPTION 'Trava ausente'; END IF;
END $$;
ROLLBACK;
