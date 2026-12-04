SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
DO $$ BEGIN
 BEGIN UPDATE public.piso_competencias SET portaria_conferencia='{"situacao":"nao_relacionado","arquivo_id":"20000000-0000-0000-0000-000000000001"}'; RAISE EXCEPTION 'ACO confirmou ausência indevidamente'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ BEGIN
 BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"2":true}'; RAISE EXCEPTION 'Conclusão sem ausência conferida'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET portaria_conferencia='{"situacao":"nao_relacionado","arquivo_id":"20000000-0000-0000-0000-000000000001","conferido_por":"falso"}'; RAISE EXCEPTION 'Autoria fabricada'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
UPDATE public.piso_competencias SET portaria_conferencia='{"situacao":"nao_relacionado","arquivo_id":"20000000-0000-0000-0000-000000000001"}';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"2":true,"3":true}';
UPDATE public.piso_obrigacoes SET observacao='rascunho',valor_solicitado=10099.68;
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.piso_competencias WHERE valor_apurado_investsus=10099.68 AND valor_homologado IS NULL AND valor_transferido IS NULL AND portaria_conferencia->>'conferido_por'=auth.uid()::text AND etapas_concluidas->>'2'='true') THEN RAISE EXCEPTION 'Preservação falhou'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.piso_obrigacoes WHERE valor_empenhado=16000 AND valor_pago IS NULL) THEN RAISE EXCEPTION 'Histórico alterado'; END IF;
 BEGIN UPDATE public.piso_obrigacoes SET valor_pago=10099.68; RAISE EXCEPTION 'Pagamento aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_obrigacoes SET valor_empenhado=17000; RAISE EXCEPTION 'Empenho aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"4":true}'; RAISE EXCEPTION 'Etapa financeira concluída'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET portaria_conferencia=NULL; RAISE EXCEPTION 'Trava removida'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.piso_subempenhos VALUES('50000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',1); RAISE EXCEPTION 'Subempenho aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.piso_afc_conciliacoes VALUES('50000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','excecao_autorizada'); RAISE EXCEPTION 'Exceção AFC aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN DELETE FROM public.piso_arquivos; RAISE EXCEPTION 'PDF removido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN DELETE FROM public.piso_obrigacoes; RAISE EXCEPTION 'Empenho histórico removido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN DELETE FROM public.piso_participantes; RAISE EXCEPTION 'Participante removido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_participantes SET competencia_id='10000000-0000-0000-0000-000000000099'; RAISE EXCEPTION 'Participante movido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN DELETE FROM public.piso_competencias; RAISE EXCEPTION 'Competência removida'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET status='encerrada'; RAISE EXCEPTION 'Encerramento aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
INSERT INTO public.piso_arquivos VALUES ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','portaria_gm',repeat('b',64),'application/pdf','retificacao.pdf','2026-12-05');
DO $$ BEGIN IF NOT EXISTS(SELECT 1 FROM public.piso_competencias WHERE 2=ANY(etapas_reconferir)) THEN RAISE EXCEPTION 'Novo PDF sem reconferência'; END IF; BEGIN UPDATE public.piso_competencias SET etapas_reconferir='{}'; RAISE EXCEPTION 'PDF antigo aceito'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
UPDATE public.piso_competencias SET portaria_gm_numero='retificação';
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.piso_competencias WHERE portaria_conferencia->>'situacao'='pendente' AND portaria_conferencia->>'bloqueio_financeiro'='true' AND 2=ANY(etapas_reconferir)) THEN RAISE EXCEPTION 'Reconferência perdida'; END IF;
 BEGIN UPDATE public.piso_competencias SET etapas_reconferir='{}'; RAISE EXCEPTION 'Reconferência ignorada'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
RESET ROLE;
INSERT INTO public.piso_competencias(id,valor_homologado,tipo_parcela) VALUES('10000000-0000-0000-0000-000000000002',100,'mensal');
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"2":true,"4":true}' WHERE id='10000000-0000-0000-0000-000000000002';
DO $$ BEGIN IF has_function_privilege('anon','public.piso_p1b_guarda_execucao()','EXECUTE') OR has_function_privilege('authenticated','public.piso_p1b_guarda_competencia()','EXECUTE') THEN RAISE EXCEPTION 'Guarda exposta'; END IF; END $$;
