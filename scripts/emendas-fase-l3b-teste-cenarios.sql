DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
BEGIN;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE s uuid:='20000000-0000-0000-0000-000000000002'; p uuid; p2 uuid; c uuid; k uuid:=gen_random_uuid(); n uuid; em uuid; lanc uuid; comp uuid; antes jsonb; foto jsonb; valor numeric;
BEGIN
 SELECT emenda_id,lancamento_id,competencia_id,valor_subempenhado INTO em,lanc,comp,valor FROM public.emenda_subempenhos WHERE id=s;
 IF valor IS NULL OR valor<=0 THEN RAISE EXCEPTION 'Fixture deve possuir subempenho confirmado'; END IF;
 -- RPCs E2 reais, não INSERT de pagamento simulado.
 p:=public.emenda_pag_parcela_criar(s,gen_random_uuid());
 p2:=public.emenda_pag_parcela_criar(s,gen_random_uuid());
 PERFORM public.emenda_pag_programar(p,valor,'2026-01-02','P1','https://example.org/p1','2026-01-01',NULL,gen_random_uuid());
 c:=public.emenda_pag_comprovar(p,valor,'2026-01-02','C1','https://example.org/c1','2026-01-02',gen_random_uuid());
 PERFORM public.emenda_pag_conciliar(s,'conciliado','Q1','https://example.org/q1','2026-01-02','Quitação original documentada',gen_random_uuid());
 SELECT to_jsonb(x) INTO antes FROM public.emenda_subempenhos x WHERE id=s;
 BEGIN PERFORM public.emenda_l3b_cancelar_formal(s,'Cancelamento com quitação','X1','https://example.org/x1','2026-01-03',NULL,true,k); RAISE EXCEPTION 'Aceitou quitação'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_pag_conciliar(s,'reaberto','Q2','https://example.org/q2','2026-01-03','Reabertura formal da quitação',gen_random_uuid());
 PERFORM public.emenda_pag_ajustar(c,'devolucao',valor/2,'2026-01-03','D1','https://example.org/d1','2026-01-03','Devolução parcial comprovada',gen_random_uuid());
 BEGIN PERFORM public.emenda_l3b_cancelar_formal(s,'Cancelamento com saldo pago','X1','https://example.org/x1','2026-01-03',NULL,true,k); RAISE EXCEPTION 'Aceitou saldo pago'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_pag_ajustar(c,'estorno',valor/2,'2026-01-03','E1','https://example.org/e1','2026-01-03','Estorno restante comprovado',gen_random_uuid());
 BEGIN PERFORM public.emenda_l3b_cancelar_formal(s,'Cancelamento com programação','X1','https://example.org/x1','2026-01-03',NULL,true,k); RAISE EXCEPTION 'Aceitou programação'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_pag_programar(p,0,'2026-01-03','P2','https://example.org/p2','2026-01-03','Cancelamento da programação',gen_random_uuid());
 IF NOT public.emenda_l3b_regularizado(s) THEN RAISE EXCEPTION 'Regularização não reconhecida'; END IF;
 SELECT public.emenda_l3b_fotografia(s) INTO foto;
 BEGIN PERFORM public.emenda_l3_cancelar_formal(s,'Cliente antigo não confirma histórico','X1','https://example.org/x1','2026-01-03',NULL,true,k); RAISE EXCEPTION 'L3a aceitou histórico'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
 BEGIN PERFORM public.emenda_l3b_cancelar_formal(s,'ACP não pode cancelar ato','X1','https://example.org/x1','2026-01-03',NULL,true,k); RAISE EXCEPTION 'ACP cancelou'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
 BEGIN PERFORM public.emenda_l3b_cancelar_formal(s,'Substituição acima do saldo','X1','https://example.org/x1','2026-01-03',1000000,true,k); RAISE EXCEPTION 'Saldo excedido'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF (SELECT to_jsonb(x) FROM public.emenda_subempenhos x WHERE id=s) IS DISTINCT FROM antes OR EXISTS(SELECT 1 FROM public.emenda_subempenho_cancelamentos WHERE id=k) OR public.emenda_l3b_fotografia(s) IS DISTINCT FROM foto THEN RAISE EXCEPTION 'Rollback não preservou ato'; END IF;
 IF public.emenda_l3b_cancelar_formal(s,'Substituição formal regularizada','X1','https://example.org/x1','2026-01-03',50,true,k)<>k THEN RAISE EXCEPTION 'ID'; END IF;
 IF public.emenda_l3b_cancelar_formal(s,'Substituição formal regularizada','X1','https://example.org/x1','2026-01-03',50,true,k)<>k THEN RAISE EXCEPTION 'Idempotência'; END IF;
 SELECT substituto_id INTO n FROM public.emenda_l3_cancelamentos_painel WHERE id=k;
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenhos WHERE id=n AND status='rascunho' AND valor_solicitado=50)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenhos WHERE id=s AND status='cancelado')
 OR (SELECT snapshot_anterior->'recuperacao_financeira' FROM public.emenda_subempenho_cancelamentos WHERE id=k) IS DISTINCT FROM foto
 OR public.emenda_l3b_fotografia(s) IS DISTINCT FROM foto
 OR NOT EXISTS(SELECT 1 FROM public.emenda_pagamento_comprovantes WHERE id=c AND valor_pago=valor)
 THEN RAISE EXCEPTION 'Histórico ou substituição inconsistente'; END IF;
 BEGIN PERFORM public.emenda_pag_parcela_criar(s,gen_random_uuid()); RAISE EXCEPTION 'Pagamento após cancelamento'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.emenda_pagamento_comprovantes SET valor_pago=1 WHERE id=c; RAISE EXCEPTION 'Comprovante mutável'; EXCEPTION WHEN check_violation THEN NULL; END;
END $test$;
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN
 IF has_function_privilege('anon','public.emenda_l3b_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE') OR has_function_privilege('authenticated','public.emenda_l3b_cancelar_interno(uuid,text,text,text,date,numeric,boolean,uuid,boolean)','EXECUTE') OR has_table_privilege('anon','public.emenda_l3b_recuperacao_painel','SELECT') THEN RAISE EXCEPTION 'Exposição indevida'; END IF;
END $$;
ROLLBACK;
