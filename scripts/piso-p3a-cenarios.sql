-- A fixture anterior deixou a competência excepcional em reconferência, com os valores federais nulos.
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',false);
DO $$ BEGIN
 BEGIN UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"em_analise","justificativa":"Manifestação documental em análise","numero_sei":"123","link_sei":"https://sei.example.org/123"}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'ACP registrou decisão'; EXCEPTION WHEN insufficient_privilege THEN NULL; END;
END $$;
SELECT set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002',false);
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"em_analise","justificativa":"Manifestação documental em análise","numero_sei":"123","link_sei":"https://sei.example.org/123"}' WHERE id='10000000-0000-0000-0000-000000000001';
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"sem_saldo","justificativa":"Indisponibilidade informada pela área financeira","numero_sei":"124","link_sei":"https://sei.example.org/124"}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN
 BEGIN UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_em_avaliacao","conta_id":"60000000-0000-0000-0000-000000000001","valor_proposto":11000,"justificativa":"Manifestação documental em análise","numero_sei":"123","link_sei":"https://sei.example.org/123","fundamentacao":"norma fixture","referencia_orcamentaria":"dotação fixture"}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'Proposta acima do apurado'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"em_analise","justificativa":"Manifestação documental em análise","numero_sei":"123","link_sei":"https://sei.example.org/123","autoriza_execucao":true}' WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'Autorização fabricada'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
UPDATE public.piso_competencias SET manifestacao_financeira_afc='{"situacao":"saldo_em_avaliacao","conta_id":"60000000-0000-0000-0000-000000000001","valor_proposto":10099.68,"justificativa":"Manifestação documental em análise","numero_sei":"123","link_sei":"https://sei.example.org/123","fundamentacao":"norma fixture","referencia_orcamentaria":"dotação fixture"}' WHERE id='10000000-0000-0000-0000-000000000001';
DO $$ BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.piso_competencias WHERE id='10000000-0000-0000-0000-000000000001' AND manifestacao_financeira_afc->>'autoriza_execucao'='false' AND manifestacao_financeira_afc->>'reserva_efetuada'='false' AND manifestacao_financeira_afc->>'registrado_por'=auth.uid()::text AND (manifestacao_financeira_afc->'extrato'->>'disponibilidade')::numeric=12000 AND valor_homologado IS NULL AND valor_apurado_investsus=10099.68) THEN RAISE EXCEPTION 'Manifestação incorreta'; END IF;
 BEGIN UPDATE public.piso_obrigacoes SET valor_pago=10099.68; RAISE EXCEPTION 'Pagamento indevido'; EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN UPDATE public.piso_competencias SET manifestacao_financeira_afc=NULL WHERE id='10000000-0000-0000-0000-000000000001'; RAISE EXCEPTION 'Manifestação apagada'; EXCEPTION WHEN check_violation THEN NULL; END;
END $$;
RESET ROLE;
DO $$ BEGIN IF (SELECT sum(valor_reservado) FROM public.piso_afc_conciliacoes)<>2000 THEN RAISE EXCEPTION 'Reserva alterada'; END IF; END $$;
