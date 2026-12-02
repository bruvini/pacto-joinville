BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000001',true);
DO $test$ DECLARE n jsonb;c jsonb;ids uuid[]:='{}';a public.emenda_historico%ROWTYPE;cursor_em timestamptz;cursor_id uuid;total int; BEGIN
 n:=public.emenda_n_lancamento_v2('10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001');
 IF n->'fechamentoNE'->>'ne_liquida'<>'510000' OR n->>'programado'<>'500' OR jsonb_array_length(n->'competencias')<>1 THEN RAISE EXCEPTION 'Projeção divergente: %',n; END IF;
 IF public.emenda_n_lancamento_v2('10000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001') IS NOT NULL OR public.emenda_n_detalhe_v2('20000000-0000-0000-0000-000000000001') IS NOT NULL OR public.emenda_n_cadeia_v2('20000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001') IS NOT NULL THEN RAISE EXCEPTION 'Escopo/RLS'; END IF;
 n:=public.emenda_n_dashboard_v2(ARRAY['10000000-0000-0000-0000-000000000001'::uuid]);
 IF jsonb_array_length(n->'nes')<>1 OR jsonb_array_length(n->'resumos')<>1 OR n->'nes'->0->>'ne_liquida'<>'510000' OR (n->>'institucionalAtiva')::boolean IS DISTINCT FROM true THEN RAISE EXCEPTION 'Dashboard divergente: %',n; END IF;
 IF public.emenda_n_dashboard_v2(ARRAY['10000000-0000-0000-0000-000000000001'::uuid,'20000000-0000-0000-0000-000000000001'::uuid]) IS NOT NULL THEN RAISE EXCEPTION 'Dashboard parcial'; END IF;
 n:=public.emenda_n_execucao_v2('10000000-0000-0000-0000-000000000001');
 IF jsonb_array_length(n->'lancamentos')<>1 OR jsonb_array_length(n->'meses')<>1 THEN RAISE EXCEPTION 'Listagem divergente'; END IF;
 c:=public.emenda_n_cadeia_v2('10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001');
 IF jsonb_array_length(c->'docs')<>1 OR jsonb_array_length(c->'sub')<>1 THEN RAISE EXCEPTION 'Cadeia divergente'; END IF;
 LOOP
  total:=0;
  FOR a IN SELECT * FROM public.emenda_n_historico_paginado('10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001',cursor_em,cursor_id,100) LOOP
   IF a.id=ANY(ids) THEN RAISE EXCEPTION 'Duplicação no cursor'; END IF;
   ids:=array_append(ids,a.id);cursor_em:=a.ocorrido_em;cursor_id:=a.id;total:=total+1;
  END LOOP;
  EXIT WHEN total<100;
 END LOOP;
 IF cardinality(ids)<>206 THEN RAISE EXCEPTION 'Eventos omitidos: %',cardinality(ids); END IF;
 IF (SELECT count(*) FROM public.emenda_n_historico_paginado('20000000-0000-0000-0000-000000000001',NULL,NULL,NULL,100))<>0 THEN RAISE EXCEPTION 'Vazamento'; END IF;
 PERFORM set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000001',true);
 IF public.emenda_n_lancamento_v2('10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001') IS NOT NULL OR (SELECT count(*) FROM public.emenda_n_historico_paginado('10000000-0000-0000-0000-000000000001',NULL,NULL,NULL,100))<>0 THEN RAISE EXCEPTION 'Perfil indevido'; END IF;
END $test$;
RESET ROLE;
DO $$ BEGIN IF has_function_privilege('anon','public.emenda_n_lancamento_v2(uuid,uuid)','EXECUTE') OR has_function_privilege('anon','public.emenda_n_historico_paginado(uuid,uuid,timestamptz,uuid,integer)','EXECUTE') THEN RAISE EXCEPTION 'Anon exposto'; END IF; END $$;
ROLLBACK;
