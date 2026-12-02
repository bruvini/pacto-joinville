-- N: contratos de leitura separados por contexto. Não altera livros, RLS, RPCs financeiras ou valores.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
CREATE FUNCTION public.emenda_n_lancamento_v2(p_emenda uuid,p_lancamento uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
SELECT jsonb_build_object( 'lan',to_jsonb(l),
 'emenda',to_jsonb(e),
 'resumo',(SELECT to_jsonb(x) FROM public.emendas_resumo x WHERE x.id=e.id),
 'meses',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_lancamento_meses WHERE lancamento_id=l.id ORDER BY ordem,id LIMIT 5001) x),
 'competencias',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_competencias WHERE emenda_id=e.id AND id IN (SELECT m.competencia_id FROM public.emenda_lancamento_meses m WHERE m.lancamento_id=l.id) ORDER BY id LIMIT 5001) x),
 'etapas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_etapas_documentais WHERE lancamento_id=l.id ORDER BY id LIMIT 5001) x),
 'assinaturas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_assinaturas_conferidas WHERE lancamento_id=l.id ORDER BY id LIMIT 5001) x),
 'notas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_solicitacoes WHERE id=l.solicitacao_id ORDER BY id LIMIT 5001) x),
 'pareceres',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_pareceres_financeiros WHERE lancamento_id=l.id ORDER BY ocorrido_em DESC,id DESC LIMIT 5001) x),
 'envio',(SELECT to_jsonb(x) FROM public.emenda_envios_sefaz x WHERE x.lancamento_id=l.id),
 'documentosFluxo',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_fluxo_documentos WHERE lancamento_id=l.id AND contexto IN ('ne','anulacao') ORDER BY id LIMIT 5001) x),
 'assinaturasFluxo',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_fluxo_assinaturas WHERE emenda_id=e.id AND documento_id IN (SELECT d.id FROM public.emenda_fluxo_documentos d WHERE d.lancamento_id=l.id AND d.contexto IN ('ne','anulacao')) ORDER BY id LIMIT 5001) x),
 'conciliacao',(SELECT to_jsonb(x) FROM public.emenda_l4_conciliacoes_vigentes x WHERE x.lancamento_id=l.id),
 'conciliacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,emenda_id,solicitacao_id,competencia_total,conferido_em,conferido_por,link_sei,numero_sei,total_anulado,total_liberado,total_pago,valor_ne,modelo_financeiro,total_comprometido,total_pago_liquido,total_distribuido,competencias_sem_execucao FROM public.emenda_conciliacoes_ne WHERE lancamento_id=l.id ORDER BY conferido_em DESC,id DESC LIMIT 5001) x),
 'fechamentoNE',(SELECT to_jsonb(x) FROM public.emenda_f_ne_painel x WHERE x.lancamento_id=l.id),
 'fechamentoMeses',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_f_competencias_painel WHERE lancamento_id=l.id ORDER BY competencia,competencia_id LIMIT 5001) x),
 'programado',(SELECT coalesce(sum(p.valor_programado),0) FROM public.emenda_pagamento_subempenhos_painel p WHERE p.lancamento_id=l.id))
FROM public.emenda_lancamentos l JOIN public.emendas e ON e.id=l.emenda_id WHERE l.id=p_lancamento AND l.emenda_id=p_emenda AND l.excluido_em IS NULL AND e.excluida_em IS NULL AND auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role])
$fn$;

CREATE FUNCTION public.emenda_n_cadeia_v2(p_emenda uuid,p_lancamento uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
SELECT jsonb_build_object( 'aloc',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_ne_competencias_painel WHERE lancamento_id=l.id ORDER BY competencia_id LIMIT 5001) x),
 'sub',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenhos WHERE lancamento_id=l.id ORDER BY sequencia,id LIMIT 5001) x),
 'docs',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenho_documentos_painel WHERE emenda_id=l.emenda_id AND subempenho_id IN (SELECT s.id FROM public.emenda_subempenhos s WHERE s.lancamento_id=l.id) ORDER BY id LIMIT 5001) x),
 'ass',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenho_assinaturas WHERE emenda_id=l.emenda_id AND subempenho_id IN (SELECT s.id FROM public.emenda_subempenhos s WHERE s.lancamento_id=l.id) ORDER BY id LIMIT 5001) x),
 'pol',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenho_matrizes WHERE emenda_id=l.emenda_id ORDER BY id LIMIT 5001) x))
FROM public.emenda_lancamentos l JOIN public.emendas e ON e.id=l.emenda_id WHERE l.id=p_lancamento AND l.emenda_id=p_emenda AND l.excluido_em IS NULL AND e.excluida_em IS NULL AND auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role])
$fn$;

CREATE FUNCTION public.emenda_n_detalhe_v2(p_emenda uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
SELECT jsonb_build_object('emenda',to_jsonb(e),'resumo',(SELECT to_jsonb(x) FROM public.emendas_resumo x WHERE x.id=e.id),'ajustes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_ajustes_valor WHERE emenda_id=e.id ORDER BY registrado_em DESC,id DESC LIMIT 5001) x))
FROM public.emendas e WHERE e.id=p_emenda AND e.excluida_em IS NULL AND auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role])
$fn$;

-- O recorte de histórico pode ser a NE vinculada ou toda a emenda, incluindo registros
-- que não possuem vínculo histórico recuperável. Cursor composto preserva empates.
CREATE FUNCTION public.emenda_n_historico_paginado(p_emenda uuid,p_lancamento uuid,p_antes_em timestamptz,p_antes_id uuid,p_limite integer) RETURNS SETOF public.emenda_historico
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
WITH
 alvo AS (SELECT l.id,l.solicitacao_id FROM public.emenda_lancamentos l WHERE l.id=p_lancamento AND l.emenda_id=p_emenda),
 h AS NOT MATERIALIZED (SELECT * FROM public.emenda_historico WHERE emenda_id=p_emenda),
 solicitacoes AS (
 SELECT solicitacao_id::text AS id FROM alvo WHERE solicitacao_id IS NOT NULL
 UNION SELECT v.j->>'solicitacao_id' FROM h CROSS JOIN LATERAL (VALUES(h.anterior),(h.novo)) v(j) WHERE h.tabela='emenda_lancamentos' AND h.registro_id=p_lancamento AND v.j->>'solicitacao_id' IS NOT NULL
 ),
 subs AS (
 SELECT s.id::text AS id FROM public.emenda_subempenhos s WHERE s.emenda_id=p_emenda AND s.lancamento_id=p_lancamento
 UNION SELECT h.registro_id::text FROM h WHERE h.tabela='emenda_subempenhos' AND (h.anterior->>'lancamento_id'=p_lancamento::text OR h.novo->>'lancamento_id'=p_lancamento::text)
 ),
 docs AS (
 SELECT d.id::text AS id FROM public.emenda_fluxo_documentos d WHERE d.emenda_id=p_emenda AND d.lancamento_id=p_lancamento
 UNION SELECT d.id::text FROM public.emenda_subempenho_documentos d WHERE d.emenda_id=p_emenda AND d.subempenho_id::text IN (SELECT id FROM subs)
 UNION SELECT h.registro_id::text FROM h WHERE h.tabela IN ('emenda_fluxo_documentos','emenda_subempenho_documentos') AND (h.anterior->>'lancamento_id'=p_lancamento::text OR h.novo->>'lancamento_id'=p_lancamento::text OR h.anterior->>'subempenho_id' IN (SELECT id FROM subs) OR h.novo->>'subempenho_id' IN (SELECT id FROM subs))
 )
 SELECT h.* FROM h WHERE auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role])
 AND EXISTS(SELECT 1 FROM public.emendas e WHERE e.id=p_emenda)
 AND (p_lancamento IS NULL OR EXISTS(SELECT 1 FROM alvo) AND (
 h.registro_id=p_lancamento OR h.registro_id::text IN (SELECT id FROM solicitacoes UNION SELECT id FROM subs UNION SELECT id FROM docs)
 OR h.tabela='emenda_subempenho_matrizes'
 OR EXISTS(SELECT 1 FROM (VALUES(h.anterior),(h.novo)) v(j) WHERE v.j->>'lancamento_id'=p_lancamento::text OR v.j->>'solicitacao_id' IN (SELECT id FROM solicitacoes) OR v.j->>'subempenho_id' IN (SELECT id FROM subs) OR v.j->>'documento_id' IN (SELECT id FROM docs))
 ))
 AND ((p_antes_em IS NULL AND p_antes_id IS NULL) OR (h.ocorrido_em,h.id)<(p_antes_em,p_antes_id))
 ORDER BY h.ocorrido_em DESC,h.id DESC LIMIT least(greatest(coalesce(p_limite,101),1),101)
$fn$;

CREATE FUNCTION public.emenda_n_execucao_v2(p_emenda uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
SELECT jsonb_build_object( 'lancamentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_lancamentos WHERE emenda_id=e.id ORDER BY created_at DESC,id DESC LIMIT 5001) x),
 'meses',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_lancamento_meses WHERE emenda_id=e.id ORDER BY ordem,id LIMIT 5001) x),
 'competencias',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_competencias WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'etapas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_etapas_documentais WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'assinaturas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_assinaturas_conferidas WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'solicitacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_solicitacoes WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'comprovantes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_comprovantes WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'liberacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_liberacoes WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'pagamentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_blocos_pagamento WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'encerramentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,competencia_id FROM public.emenda_encerramentos_sem_execucao WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'pareceres',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_pareceres_financeiros WHERE emenda_id=e.id ORDER BY ocorrido_em DESC,id DESC LIMIT 5001) x),
 'conciliacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_conciliacoes_ne WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'anulacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_anulacoes WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'fluxoDocumentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,contexto FROM public.emenda_fluxo_documentos WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'envios',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id FROM public.emenda_envios_sefaz WHERE emenda_id=e.id ORDER BY id LIMIT 5001) x),
 'consolidado',(SELECT to_jsonb(x) FROM public.emenda_f_emenda_painel x WHERE x.emenda_id=e.id),
 'nesFechamento',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_f_ne_painel WHERE emenda_id=e.id ORDER BY lancamento_id LIMIT 5001) x)) FROM public.emendas e WHERE e.id=p_emenda AND e.excluida_em IS NULL AND auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role])
$fn$;
CREATE FUNCTION public.emenda_n_dashboard_v2(p_emendas uuid[]) RETURNS jsonb
LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $fn$
WITH escopo AS (SELECT id FROM public.emendas WHERE id=ANY(p_emendas) AND excluida_em IS NULL)
SELECT jsonb_build_object( 'nes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_f_ne_painel WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY lancamento_id LIMIT 10001) x),
 'subempenhos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenhos WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'pagamentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_pagamento_subempenhos_painel WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY subempenho_id LIMIT 10001) x),
 'parcelas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_pagamento_parcelas_painel WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'documentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_subempenho_documentos_painel WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'competencias',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_f_competencias_painel WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY lancamento_id,competencia_id LIMIT 10001) x),
 'solicitacoes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_solicitacoes WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'lancamentos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emenda_lancamentos WHERE emenda_id IN (SELECT id FROM escopo) AND excluido_em IS NULL ORDER BY id LIMIT 10001) x),
 'etapas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,etapa,coord_orcamentos_confirmada,dotacao,fonte,conferido_em,numero_sei,link_sei,valor_solicitado FROM public.emenda_etapas_documentais WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'pareceres',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,desfecho,ocorrido_em FROM public.emenda_pareceres_financeiros WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'assinaturas',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,papel FROM public.emenda_assinaturas_conferidas WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'fluxos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,lancamento_id,contexto,reaberto_em,enviado_em,anulacao_id FROM public.emenda_fluxo_documentos WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'assinaturasFluxo',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,documento_id,papel FROM public.emenda_fluxo_assinaturas WHERE emenda_id IN (SELECT id FROM escopo) ORDER BY id LIMIT 10001) x),
 'matrizes',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT id,emenda_id,tipo,ativa FROM public.emenda_subempenho_matrizes WHERE emenda_id IN (SELECT id FROM escopo) AND ativa ORDER BY id LIMIT 10001) x),
 'institucionalAtiva',EXISTS(SELECT 1 FROM public.emenda_sub_matriz_institucional WHERE ativa),
 'resumos',(SELECT coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) FROM (SELECT * FROM public.emendas_resumo WHERE id IN (SELECT id FROM escopo) ORDER BY id LIMIT 41) x))
WHERE auth.uid() IS NOT NULL AND public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]) AND cardinality(p_emendas) BETWEEN 1 AND 40 AND (SELECT count(*) FROM escopo)=cardinality(p_emendas)
$fn$;
CREATE INDEX emenda_n_historico_cursor_idx ON public.emenda_historico(emenda_id,ocorrido_em DESC,id DESC);
REVOKE ALL ON FUNCTION public.emenda_n_lancamento_v2(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_n_lancamento_v2(uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.emenda_n_cadeia_v2(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_n_cadeia_v2(uuid,uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.emenda_n_detalhe_v2(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_n_detalhe_v2(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.emenda_n_historico_paginado(uuid,uuid,timestamptz,uuid,integer) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_n_historico_paginado(uuid,uuid,timestamptz,uuid,integer) TO authenticated;
REVOKE ALL ON FUNCTION public.emenda_n_execucao_v2(uuid),public.emenda_n_dashboard_v2(uuid[]) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_n_execucao_v2(uuid),public.emenda_n_dashboard_v2(uuid[]) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
