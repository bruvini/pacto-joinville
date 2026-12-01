DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
BEGIN;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE sub uuid:='20000000-0000-0000-0000-000000000003'; pago uuid:='20000000-0000-0000-0000-000000000002'; k uuid:=gen_random_uuid(); n uuid; orig jsonb; docs jsonb; lanc uuid; em uuid; comp uuid; d uuid; g text; pol uuid;
BEGIN
 SELECT to_jsonb(s),s.lancamento_id,s.emenda_id,s.competencia_id INTO orig,lanc,em,comp FROM public.emenda_subempenhos s WHERE id=sub;
 SELECT jsonb_agg(to_jsonb(x) ORDER BY x.id) INTO docs FROM public.emenda_subempenho_documentos x WHERE subempenho_id=sub;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
 BEGIN PERFORM public.emenda_l3_cancelar_formal(sub,'Cancelamento sem autorização','C1','https://example.org/c1','2026-01-01',NULL,true,k); RAISE EXCEPTION 'ACP cancelou'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
 BEGIN PERFORM public.emenda_l3_cancelar_formal(pago,'Cancelamento com pagamento','C1','https://example.org/c1','2026-01-01',NULL,true,k); RAISE EXCEPTION 'Pagamento ignorado'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l3_cancelar_formal(sub,'Sem confirmação do ato','C1','https://example.org/c1','2026-01-01',NULL,false,k); RAISE EXCEPTION 'Sem confirmação'; EXCEPTION WHEN check_violation THEN NULL; END;
 INSERT INTO public.emenda_ne_competencias(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_alocado) VALUES(em,lanc,lanc,comp,150);
 BEGIN PERFORM public.emenda_l3_cancelar_formal(sub,'Substituição acima da reserva','C1','https://example.org/c1','2026-01-01',51,true,k); RAISE EXCEPTION 'Reserva excedida'; EXCEPTION WHEN check_violation THEN NULL; END;
 IF (SELECT to_jsonb(s) FROM public.emenda_subempenhos s WHERE id=sub) IS DISTINCT FROM orig OR EXISTS(SELECT 1 FROM public.emenda_subempenho_cancelamentos WHERE id=k) THEN RAISE EXCEPTION 'Atomicidade perdida'; END IF;
 IF public.emenda_l3_cancelar_formal(sub,'Substituição financeira real','C1','https://example.org/c1','2026-01-01',50,true,k)<>k THEN RAISE EXCEPTION 'ID incorreto'; END IF;
 IF public.emenda_l3_cancelar_formal(sub,'Substituição financeira real','C1','https://example.org/c1','2026-01-01',50,true,k)<>k THEN RAISE EXCEPTION 'Idempotência perdida'; END IF;
 SELECT substituto_id INTO n FROM public.emenda_l3_cancelamentos_painel WHERE id=k;
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenhos WHERE id=n AND status='rascunho' AND valor_solicitado=50)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenhos WHERE id=sub AND status='cancelado')
 OR (SELECT jsonb_agg(to_jsonb(x) ORDER BY x.id) FROM public.emenda_subempenho_documentos x WHERE subempenho_id=sub) IS DISTINCT FROM docs
 OR (SELECT valor_alocado FROM public.emenda_ne_competencias WHERE lancamento_id=lanc)<>150
 THEN RAISE EXCEPTION 'Substituição não preservou evidências/reserva'; END IF;
 BEGIN INSERT INTO public.emenda_pagamento_parcelas(emenda_id,subempenho_id,valor) VALUES(em,sub,1); RAISE EXCEPTION 'Pagamento em cancelado'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.emenda_subempenho_cancelamentos SET motivo='Alteração proibida'; RAISE EXCEPTION 'Histórico mutável'; EXCEPTION WHEN check_violation THEN NULL; END;
 -- Segunda NE: documento formalizado até aviso confirmado, sem pagamentos.
 sub:='20000000-0000-0000-0000-000000000004';
 d:=public.emenda_subempenho_documentar(sub,'solicitacao_liquidacao','951','https://example.org/951','2026-01-01');
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=d;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','951','https://example.org/951','2026-01-01');
 PERFORM public.emenda_l_concluir_documento(d);
 d:=public.emenda_subempenho_documentar(sub,'movimento_liquidacao','952','https://example.org/952','2026-01-01');
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=d;
 SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','952','https://example.org/952','2026-01-01');
 PERFORM public.emenda_k_confirmar_envio(d,'953','https://example.org/953','2026-01-01');
 d:=public.emenda_subempenho_documentar(sub,'aviso_subempenho','954','https://example.org/954','2026-01-01',100);
 PERFORM public.emenda_l_concluir_documento(d);
 PERFORM public.emenda_l3_cancelar_formal(sub,'Cancelamento confirmado sem pagamentos','C2','https://example.org/c2','2026-01-01',NULL,true,gen_random_uuid());
 IF NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_cancelamentos WHERE subempenho_id=sub AND valor_anterior=100 AND snapshot_anterior->'subempenho'->>'status'='subempenhado')
 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos WHERE id=d AND valor_documentado=100)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_subempenhos WHERE id=sub AND status='cancelado' AND valor_subempenhado IS NULL)
 THEN RAISE EXCEPTION 'Cancelamento confirmado inconsistente'; END IF;
END $test$;
SET CONSTRAINTS ALL IMMEDIATE;
DO $$ BEGIN IF has_function_privilege('anon','public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)','EXECUTE') OR has_table_privilege('authenticated','public.emenda_subempenho_cancelamentos','INSERT,UPDATE,DELETE') THEN RAISE EXCEPTION 'Exposição indevida'; END IF; END $$;
ROLLBACK;
