-- Cenário sintético: valores históricos de referência, sem acesso a produção.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
UPDATE public.piso_competencias SET portaria_conferencia=jsonb_build_object('situacao','nao_relacionado','arquivo_id','20000000-0000-0000-0000-000000000001') WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"2":true}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: auditoria sem disponibilidade informada'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"sem_saldo","referencia":"Informação recebida da área financeira"}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"2":true}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN BEGIN UPDATE public.piso_obrigacoes SET valor_pago=1 WHERE id='40000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: pagamento sem autorização'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero,numero_sei,link_sei,data_documento) VALUES('70000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-000000000001','portaria_municipal','123','125','https://sei.example.org/125','2026-12-04');
UPDATE public.piso_competencias SET total_publicado_municipal=10099.68,municipal_config=jsonb_build_object('portaria_numero','123','publicacao_conferida',jsonb_build_object('origem','conferencia_manual_documental','documento_id','70000000-0000-0000-0000-000000000003','numero_sei','125','valor',10099.68)) WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"3":true}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"4":true}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: concluir disponibilidade sem ACO'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_confirmado"}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: confirmação sem fonte'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_confirmado","referencia":"Confirmação recebida da área financeira"}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_reconferir=array_remove(array_remove(etapas_reconferir,2),3) WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"4":true}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_reconferir=array_remove(etapas_reconferir,5) WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN IF (public.piso_p4_estado('10000000-0000-0000-0000-000000000001')->'cobertura'->>'autorizado')::numeric IS DISTINCT FROM 10099.68::numeric OR EXISTS(SELECT 1 FROM public.piso_afc_conciliacoes WHERE competencia_id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Disponibilidade criou reserva ou limite incorreto'; END IF; END $$;
DO $$ BEGIN BEGIN INSERT INTO public.piso_obrigacoes(id,participante_id,valor_empenhado) VALUES(gen_random_uuid(),'30000000-0000-0000-0000-000000000001',1); RAISE EXCEPTION 'FALHA: novo empenho excedente'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
DO $$ BEGIN BEGIN INSERT INTO public.piso_subempenhos(id,competencia_id,participante_id,obrigacao_id,valor) VALUES(gen_random_uuid(),'10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001',10100); RAISE EXCEPTION 'FALHA: subempenho excedente'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
INSERT INTO public.piso_subempenhos(id,competencia_id,participante_id,obrigacao_id,valor) VALUES('80000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001',10099.68);
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero_sei,link_sei,data_documento,obrigacao_id,subempenho_id) VALUES
('70000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-000000000001','solicitacao_liquidacao','126','https://sei.example.org/126','2026-12-04','40000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001'),
('70000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-000000000001','aviso_liquidacao','127','https://sei.example.org/127','2026-12-04','40000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001');
INSERT INTO public.piso_encaminhamentos(id,documento_id,acao) VALUES(gen_random_uuid(),'70000000-0000-0000-0000-000000000005','encaminhado');
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero_sei,link_sei,data_documento,obrigacao_id,subempenho_id) VALUES('70000000-0000-0000-0000-000000000006','10000000-0000-0000-0000-000000000001','aviso_subempenho','128','https://sei.example.org/128','2026-12-04','40000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001');
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"6":true}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: etapa 6 sem assinaturas'; EXCEPTION WHEN raise_exception THEN IF SQLERRM='FALHA: etapa 6 sem assinaturas' THEN RAISE; END IF; END; END $$;
INSERT INTO public.piso_documento_assinaturas(documento_id,slot) VALUES ('70000000-0000-0000-0000-000000000004','comissao'),('70000000-0000-0000-0000-000000000005','comissao');
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"6":true}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN BEGIN UPDATE public.piso_obrigacoes SET valor_pago=10099.68,data_pagamento='2026-12-04' WHERE id='40000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: pagamento sem documentos'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
DO $$ BEGIN BEGIN PERFORM public.piso_p4_programar('80000000-0000-0000-0000-000000000001',(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),10100,'129','https://sei.example.org/129','2026-12-04'); RAISE EXCEPTION 'FALHA: programação excedente'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
SELECT public.piso_p4_programar('80000000-0000-0000-0000-000000000001',(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),8000,'129','https://sei.example.org/129','2026-12-04');
DO $$ BEGIN IF (SELECT COALESCE(valor_pago,0) FROM public.piso_obrigacoes WHERE id='40000000-0000-0000-0000-000000000001')<>0 THEN RAISE EXCEPTION 'Programação virou pagamento'; END IF; END $$;
SELECT public.piso_p4_confirmar_pagamento((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='129'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'130','https://sei.example.org/130','2026-12-04');
DO $$ BEGIN BEGIN PERFORM public.piso_p4_confirmar_pagamento((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='129'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'130','https://sei.example.org/130','2026-12-04'); RAISE EXCEPTION 'FALHA: repetição de pagamento'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"7":true}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: pagamento incompleto'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
SELECT public.piso_p4_programar('80000000-0000-0000-0000-000000000001',(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),2099.68,'144','https://sei.example.org/144','2026-12-04');
DO $$ BEGIN BEGIN PERFORM public.piso_p4_confirmar_pagamento((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='144'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'130','https://sei.example.org/130','2026-12-04'); RAISE EXCEPTION 'FALHA: comprovante duplicado'; EXCEPTION WHEN unique_violation THEN NULL; END; END $$;
SELECT public.piso_p4_confirmar_pagamento((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='144'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'145','https://sei.example.org/145','2026-12-04');
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"7":true}' WHERE id='10000000-0000-0000-0000-000000000001';
SELECT public.piso_p4_comunicar((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='129'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'146','https://sei.example.org/146','2026-12-04',ARRAY['teste@example.org'],'Programação inicial','Comunicação inicial');
SELECT public.piso_p4_comunicar((SELECT id FROM public.piso_p4_pagamentos WHERE programacao_sei='144'),(SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001'),'147','https://sei.example.org/147','2026-12-04',ARRAY['teste@example.org'],'Programação complementar','Comunicação complementar');
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"8":true}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN IF (SELECT valor_pago FROM public.piso_obrigacoes WHERE id='40000000-0000-0000-0000-000000000001')<>10099.68 OR EXISTS(SELECT 1 FROM public.piso_afc_conciliacoes WHERE competencia_id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Pagamento agregado ou reserva indevida'; END IF; END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"em_analise"}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN IF (public.piso_p4_estado('10000000-0000-0000-0000-000000000001')->>'vigente') IS DISTINCT FROM 'false' OR (SELECT valor_pago FROM public.piso_obrigacoes WHERE id='40000000-0000-0000-0000-000000000001')<>10099.68 OR NOT (SELECT etapas_reconferir @> ARRAY[2,3,4,7,8] FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Reconferência ou histórico incorretos'; END IF; END $$;
RESET ROLE;
SELECT 'P4: disponibilidade documental, ausência de reserva, execução e reconferência verificadas' AS resultado;

-- P5: trilha de seis marcos, idempotência e mudança de evidência com mesmo valor.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ DECLARE anterior text; BEGIN
 IF (SELECT count(*) FROM public.historico_logs WHERE piso_competencia_id='10000000-0000-0000-0000-000000000001' AND acao LIKE 'Piso · Evento documental:%')<>6 THEN RAISE EXCEPTION 'Trilha de eventos incompleta'; END IF;
 SELECT manifestacao_financeira_afc->>'id' INTO anterior FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001';
 UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"em_analise"}' WHERE id='10000000-0000-0000-0000-000000000001';
 IF (SELECT manifestacao_financeira_afc->>'id' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001') IS DISTINCT FROM anterior THEN RAISE EXCEPTION 'Gravação idêntica não deve gerar nova manifestação'; END IF;
END $$;
INSERT INTO public.piso_arquivos(id,competencia_id,categoria,sha256,mime,nome_original,enviado_em) VALUES('20000000-0000-0000-0000-000000000099','10000000-0000-0000-0000-000000000001','investsus',repeat('b',64),'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','investsus-revisado.xlsx','2026-12-05');
DO $$ BEGIN IF NOT (SELECT (public.piso_p4_estado(id)->'motivos_reconferencia') ? 'apuracao_alterada' AND (public.piso_p4_estado(id)->>'disponibilidade_vigente')='false' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Nova evidência com mesmo valor deveria invalidar disponibilidade'; END IF; END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_confirmado","referencia":"Nova informação da área financeira"}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_participantes SET valor_devido=valor_devido+1 WHERE id='30000000-0000-0000-0000-000000000001';
DO $$ BEGIN IF NOT (SELECT (public.piso_p4_estado(id)->'motivos_reconferencia') ? 'distribuicao_alterada' AND (public.piso_p4_estado(id)->>'vigente')='false' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Distribuição alterada sem reconferência'; END IF; END $$;
RESET ROLE;
SELECT 'P5: evidências, idempotência e histórico verificados' AS resultado;

-- Reconferência de etapas concluídas após revalidação da apuração.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
UPDATE public.piso_participantes SET valor_devido=valor_devido-1 WHERE id='30000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_confirmado","referencia":"Nova informação após revisão"}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ DECLARE n integer; BEGIN
 FOREACH n IN ARRAY ARRAY[2,3,4,5,6,7,8] LOOP
 UPDATE public.piso_competencias SET etapas_reconferir=array_remove(etapas_reconferir,n) WHERE id='10000000-0000-0000-0000-000000000001';
 END LOOP;
 IF (SELECT cardinality(etapas_reconferir) FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001')<>0 THEN RAISE EXCEPTION 'Reconferência sequencial não concluída'; END IF;
END $$;
INSERT INTO public.piso_arquivos(id,competencia_id,categoria,sha256,mime,nome_original,enviado_em) VALUES('20000000-0000-0000-0000-000000000098','10000000-0000-0000-0000-000000000001','investsus',repeat('c',64),'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','investsus-novo.xlsx','2026-12-06');
DO $$ BEGIN
 IF NOT (SELECT etapas_reconferir @> ARRAY[2,3,4,5,6,7,8] AND etapas_concluidas->>'7'='true' FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'Reconferência não persistida ou conclusão histórica apagada'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.historico_logs WHERE piso_competencia_id='10000000-0000-0000-0000-000000000001' AND acao='Piso · Reconferência sinalizada' AND detalhes->'motivos' ? 'apuracao_alterada') OR NOT EXISTS(SELECT 1 FROM public.historico_logs WHERE piso_competencia_id='10000000-0000-0000-0000-000000000001' AND acao='Piso · Reconferência confirmada') THEN RAISE EXCEPTION 'Histórico de reconferência não registrado'; END IF;
END $$;
RESET ROLE;

-- P6: anulação, encerramento e trilha reservada ao servidor.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ BEGIN BEGIN INSERT INTO public.historico_logs(piso_competencia_id,usuario_id,acao,detalhes) VALUES('10000000-0000-0000-0000-000000000001',auth.uid(),'Piso · Reconferência confirmada','{}'); RAISE EXCEPTION 'FALHA: trilha forjada'; EXCEPTION WHEN insufficient_privilege THEN NULL; END; END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_confirmado","referencia":"Conferência final da disponibilidade"}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ DECLARE n integer; BEGIN FOREACH n IN ARRAY ARRAY[2,3,4,5,6,7,8] LOOP UPDATE public.piso_competencias SET etapas_reconferir=array_remove(etapas_reconferir,n) WHERE id='10000000-0000-0000-0000-000000000001'; END LOOP; END $$;
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"9":true}',status='encerrada' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'FALHA: encerrou antes da anulação'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero_sei,link_sei,data_documento,obrigacao_id) VALUES('70000000-0000-0000-0000-000000000020','10000000-0000-0000-0000-000000000001','solicitacao_anulacao','160','https://sei.example.org/160','2026-12-04','40000000-0000-0000-0000-000000000001');
DO $$ BEGIN BEGIN INSERT INTO public.piso_encaminhamentos(id,documento_id,acao,destino) VALUES(gen_random_uuid(),'70000000-0000-0000-0000-000000000020','encaminhado','SEFAZ.UCG.AEO'); RAISE EXCEPTION 'FALHA: envio sem quatro assinaturas'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
INSERT INTO public.piso_documento_assinaturas(documento_id,slot) SELECT '70000000-0000-0000-0000-000000000020',slot_key FROM public.piso_assinatura_matriz WHERE tipo_documento='solicitacao_anulacao' AND NOT opcional;
INSERT INTO public.piso_encaminhamentos(id,documento_id,acao,destino) VALUES(gen_random_uuid(),'70000000-0000-0000-0000-000000000020','encaminhado','SEFAZ.UCG.AEO');
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero_sei,link_sei,data_documento,obrigacao_id) VALUES('70000000-0000-0000-0000-000000000021','10000000-0000-0000-0000-000000000001','aviso_anulacao','161','https://sei.example.org/161','2026-12-04','40000000-0000-0000-0000-000000000001');
UPDATE public.piso_obrigacoes SET valor_anulado=5900.32 WHERE id='40000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"10":true}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET etapas_concluidas=etapas_concluidas||'{"9":true}',relatorio_gerado_em=now(),status='encerrada' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN IF NOT EXISTS(SELECT 1 FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001' AND status='encerrada') OR (SELECT valor_pago FROM public.piso_obrigacoes WHERE id='40000000-0000-0000-0000-000000000001')<>10099.68 THEN RAISE EXCEPTION 'Encerramento ou valor pago incorreto'; END IF; END $$;
RESET ROLE;
SELECT 'P6: anulação e encerramento testados com as dependências e os quatro slots obrigatórios' AS resultado;
