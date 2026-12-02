DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
BEGIN;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
DO $test$
DECLARE sub uuid:='20000000-0000-0000-0000-000000000004'; lanc uuid:='30000000-0000-0000-0000-000000000004';
 em uuid; comp uuid; d uuid; pol uuid; g text; p uuid; comprovante uuid; c1 uuid; c2 uuid; k uuid:=gen_random_uuid(); original jsonb; antes jsonb; foto jsonb;
BEGIN
 SELECT emenda_id,competencia_id INTO em,comp FROM public.emenda_subempenhos WHERE id=sub;
 UPDATE public.emenda_solicitacoes SET valor_ne=100 WHERE id=lanc;
 INSERT INTO public.emenda_ne_competencias(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_alocado,status) VALUES(em,lanc,lanc,comp,100,'ativa');
 BEGIN PERFORM public.emenda_conciliar_encerrar_ne(lanc,'F0','https://example.org/f0'); RAISE EXCEPTION 'Fechamento com pendência'; EXCEPTION WHEN check_violation THEN NULL; END;
 d:=public.emenda_subempenho_documentar(sub,'solicitacao_liquidacao','961','https://example.org/961','2026-01-01');
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=d; SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','961','https://example.org/961','2026-01-01');
 PERFORM public.emenda_l_concluir_documento(d);
 d:=public.emenda_subempenho_documentar(sub,'movimento_liquidacao','962','https://example.org/962','2026-01-01');
 SELECT politica_id INTO pol FROM public.emenda_subempenho_documentos WHERE id=d; SELECT grupos_obrigatorios[1] INTO g FROM public.emenda_subempenho_matrizes WHERE id=pol;
 PERFORM public.emenda_subempenho_assinar(d,g,'Pessoa Sintética','Cargo Sintético','962','https://example.org/962','2026-01-01');
 PERFORM public.emenda_k_confirmar_envio(d,'963','https://example.org/963','2026-01-01');
 d:=public.emenda_subempenho_documentar(sub,'aviso_subempenho','964','https://example.org/964','2026-01-01',100);
 PERFORM public.emenda_l_concluir_documento(d);
 p:=public.emenda_pag_parcela_criar(sub,gen_random_uuid());
 PERFORM public.emenda_pag_programar(p,100,'2026-01-02','P1','https://example.org/p1','2026-01-01',NULL,gen_random_uuid());
 comprovante:=public.emenda_pag_comprovar(p,100,'2026-01-02','P2','https://example.org/p2','2026-01-02',gen_random_uuid());
 PERFORM public.emenda_pag_conciliar(sub,'conciliado','Q1','https://example.org/q1','2026-01-02','Conciliação sintética original',gen_random_uuid());
 c1:=public.emenda_conciliar_encerrar_ne(lanc,'F1','https://example.org/f1');
 SELECT to_jsonb(c) INTO original FROM public.emenda_conciliacoes_ne c WHERE id=c1;
 SELECT to_jsonb(s) INTO antes FROM public.emenda_subempenhos s WHERE id=sub;
 foto:=public.emenda_l3b_fotografia(sub);
 IF NOT EXISTS(SELECT 1 FROM public.emenda_f_ne_painel WHERE lancamento_id=lanc AND conciliada AND conciliacao_vigente_id=c1 AND status_ne='encerrada') THEN RAISE EXCEPTION 'Fechamento não projetado'; END IF;
 BEGIN PERFORM public.emenda_pag_conciliar(sub,'reaberto','Q2','https://example.org/q2','2026-01-03','Tentativa em NE fechada',gen_random_uuid()); RAISE EXCEPTION 'NE fechada movimentada'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_conciliar_encerrar_ne(lanc,'F2','https://example.org/f2'); RAISE EXCEPTION 'Dupla conciliação'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',true);
 BEGIN PERFORM public.emenda_l4_reabrir_ne(c1,'Reabertura não autorizada','R1','https://example.org/r1','2026-01-03',true,k); RAISE EXCEPTION 'ACP reabriu'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
 IF public.emenda_l4_reabrir_ne(c1,'Reabertura formal documentada','R1','https://example.org/r1','2026-01-03',true,k)<>k THEN RAISE EXCEPTION 'ID incorreto'; END IF;
 IF public.emenda_l4_reabrir_ne(c1,'Reabertura formal documentada','R1','https://example.org/r1','2026-01-03',true,k)<>k THEN RAISE EXCEPTION 'Idempotência'; END IF;
 SET CONSTRAINTS guard_l4_evento IMMEDIATE;
 IF NOT EXISTS(SELECT 1 FROM public.emenda_f_ne_painel WHERE lancamento_id=lanc AND NOT conciliada AND status_ne='emitida' AND conciliacao_vigente_id IS NULL)
 OR (SELECT to_jsonb(c) FROM public.emenda_conciliacoes_ne c WHERE id=c1) IS DISTINCT FROM original
 OR (SELECT to_jsonb(s) FROM public.emenda_subempenhos s WHERE id=sub) IS DISTINCT FROM antes
 OR public.emenda_l3b_fotografia(sub) IS DISTINCT FROM foto THEN RAISE EXCEPTION 'Reabertura alterou valores ou evidências'; END IF;
 BEGIN UPDATE public.emenda_solicitacoes SET valor_ne=200 WHERE id=lanc; RAISE EXCEPTION 'Alterou NE histórica'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_l4_reabrir_ne(c1,'Reabertura repetida diferente','R2','https://example.org/r2','2026-01-03',true,gen_random_uuid()); RAISE EXCEPTION 'Versão antiga reaberta'; EXCEPTION WHEN check_violation THEN NULL; END;
 -- Reabertura individual E2 continua necessária e possível após abrir a NE.
 PERFORM public.emenda_pag_conciliar(sub,'reaberto','Q2','https://example.org/q2','2026-01-03','Reabertura individual documentada',gen_random_uuid());
 BEGIN PERFORM public.emenda_conciliar_encerrar_ne(lanc,'F2','https://example.org/f2'); RAISE EXCEPTION 'Fechamento sem quitação vigente'; EXCEPTION WHEN check_violation THEN NULL; END;
 PERFORM public.emenda_pag_conciliar(sub,'conciliado','Q3','https://example.org/q3','2026-01-03','Nova quitação documentada',gen_random_uuid());
 c2:=public.emenda_conciliar_encerrar_ne(lanc,'F2','https://example.org/f2');
 IF c2=c1 OR (SELECT count(*) FROM public.emenda_conciliacoes_ne WHERE lancamento_id=lanc)<>2
 OR (SELECT count(*) FROM public.emenda_l4_conciliacoes_vigentes WHERE lancamento_id=lanc)<>1
 OR NOT EXISTS(SELECT 1 FROM public.emenda_f_ne_painel WHERE lancamento_id=lanc AND conciliada AND conciliacao_vigente_id=c2 AND pago_liquido_novo=100 AND compromissos_novos=100)
 OR (SELECT to_jsonb(c) FROM public.emenda_conciliacoes_ne c WHERE id=c1) IS DISTINCT FROM original
 THEN RAISE EXCEPTION 'Nova conciliação inconsistente'; END IF;
 BEGIN DELETE FROM public.emenda_conciliacoes_ne WHERE id=c1; RAISE EXCEPTION 'Histórico excluído'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.emenda_l4_reaberturas SET motivo='Tentativa de adulteração' WHERE id=k; RAISE EXCEPTION 'Reabertura mutável'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.emenda_pag_conciliar(sub,'reaberto','Q4','https://example.org/q4','2026-01-03','Tentativa em NE novamente fechada',gen_random_uuid()); RAISE EXCEPTION 'Novo fechamento não bloqueou'; EXCEPTION WHEN check_violation THEN NULL; END;
END $test$;
DO $$ BEGIN
 IF has_function_privilege('anon','public.emenda_l4_reabrir_ne(uuid,text,text,text,date,boolean,uuid)','EXECUTE')
 OR has_table_privilege('authenticated','public.emenda_l4_reaberturas','INSERT,UPDATE,DELETE')
 OR has_table_privilege('anon','public.emenda_l4_conciliacoes_vigentes','SELECT') THEN RAISE EXCEPTION 'Exposição indevida'; END IF;
END $$;
ROLLBACK;
