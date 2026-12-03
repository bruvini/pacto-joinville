-- Testa as guardas reais com RPC, validações de escopo/valor e sincronização extraídas da migration histórica.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
INSERT INTO public.pvh_pagamentos(id,competencia_id,participante_id,programacao_sei_numero,programacao_sei_link,data_programacao)
VALUES('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','1','https://example.org/p','2026-12-02');
DO $$ BEGIN
 IF (SELECT valor_pago FROM public.pvh_participantes LIMIT 1) IS DISTINCT FROM 0::numeric THEN RAISE EXCEPTION 'Programação contabilizada como paga'; END IF;
 BEGIN UPDATE public.pvh_pagamentos SET valor_pago=100; RAISE EXCEPTION 'Pagamento prematuro aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.pvh_pagamentos SET data_pagamento='2026-12-03'; RAISE EXCEPTION 'Data prematura aceita'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.pvh_pagamentos SET comprovante_sei_numero='2'; RAISE EXCEPTION 'Comprovante prematuro aceito'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN INSERT INTO public.pvh_pagamentos(competencia_id,participante_id,valor_pago) VALUES('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001',1); RAISE EXCEPTION 'INSERT efetivo prematuro'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN PERFORM public.pvh_concluir_etapa5('10000000-0000-0000-0000-000000000001'); RAISE EXCEPTION 'Conclusão prematura'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.pvh_competencias SET etapas_concluidas='{"5":true}'; RAISE EXCEPTION 'Conclusão direta aceita'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
UPDATE public.pvh_competencias SET etapas_concluidas='{"2":true,"3":true,"4":true}', recurso_fms_data='2026-12-03', recurso_fms_valor=100,recurso_fms_referencia='3',recurso_fms_link='https://example.org/fms',etapas_reconferir=ARRAY[4];
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
UPDATE public.pvh_pagamentos SET programacao_sei_numero='4';
DO $$ BEGIN
 BEGIN UPDATE public.pvh_pagamentos SET valor_pago=100; RAISE EXCEPTION 'Reconferência ignorada'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
RESET ROLE;
UPDATE public.pvh_competencias SET etapas_reconferir='{}',recurso_fms_valor=99;
SET ROLE authenticated;
DO $$ BEGIN BEGIN UPDATE public.pvh_pagamentos SET valor_pago=100; RAISE EXCEPTION 'Crédito divergente aceito'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
RESET ROLE;
UPDATE public.pvh_competencias SET recurso_fms_valor=100;
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000003',false);
UPDATE public.pvh_pagamentos SET valor_pago=100,data_pagamento='2026-12-01',comprovante_sei_numero='2',comprovante_sei_link='https://example.org/c';
SELECT public.pvh_concluir_etapa5('10000000-0000-0000-0000-000000000001');
DO $$ BEGIN
 IF (SELECT etapas_concluidas->>'5' FROM public.pvh_competencias LIMIT 1) IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Conclusão falhou'; END IF;
 IF (SELECT valor_pago FROM public.pvh_participantes LIMIT 1) IS DISTINCT FROM 100::numeric THEN RAISE EXCEPTION 'Sincronização falhou'; END IF;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000004',false);
DO $$ BEGIN
 BEGIN INSERT INTO public.pvh_pagamentos(competencia_id,participante_id) VALUES('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001'); RAISE EXCEPTION 'Sem perfil escreveu'; EXCEPTION WHEN insufficient_privilege OR check_violation OR foreign_key_violation THEN NULL; END;
 BEGIN PERFORM public.pvh_concluir_etapa5('10000000-0000-0000-0000-000000000001'); RAISE EXCEPTION 'Sem perfil concluiu'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
RESET ROLE;
UPDATE public.pvh_competencias SET status='encerrada';
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ BEGIN BEGIN UPDATE public.pvh_pagamentos SET programacao_sei_numero='5'; RAISE EXCEPTION 'Encerrada editável'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
RESET ROLE;
DO $$ BEGIN
 IF has_function_privilege('anon','public.pvh_guard_pagamento_efetivo()','EXECUTE') OR has_function_privilege('authenticated','public.pvh_guard_conclusao_pagamento()','EXECUTE') THEN RAISE EXCEPTION 'Guardas expostas'; END IF;
END $$;
