-- L3b: recuperação após regularização integral pelo livro E. Nenhuma movimentação na instalação.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $$ BEGIN
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid)'::regprocedure)) IS DISTINCT FROM '45066660e3905ad6ec469ae9e54776fb'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l3_validar_cancelamento(public.emenda_subempenhos,public.emenda_subempenhos)'::regprocedure)) IS DISTINCT FROM '12e266bf95b887700acd1599d550c228'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_pag_pago_liquido_parcela(uuid)'::regprocedure)) IS DISTINCT FROM '36cc5143e52989abf0712faabe606c56'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_pag_total_programado(uuid,uuid)'::regprocedure)) IS DISTINCT FROM '6dd274b4ce37d776f76227d4e537da17'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_pag_conciliado(uuid)'::regprocedure)) IS DISTINCT FROM '5b3235eeecb9d4aad4d6be6ecd7c5775'
 THEN RAISE EXCEPTION 'Contratos L3a/E divergentes. Interromper implantação.'; END IF;
END $$;

-- Diagnóstico usa o painel E3, não um livro paralelo. A validação da RPC
-- repete a leitura sob a mesma trava da emenda utilizada por E2 e L3a.
CREATE VIEW public.emenda_l3b_recuperacao_painel WITH (security_invoker=true) AS
SELECT s.id AS subempenho_id,s.emenda_id,s.lancamento_id,
 (p.quantidade_parcelas>0 OR p.ultimo_evento_conciliacao IS NOT NULL OR x.legado) AS historico,
 x.legado,p.conciliado,
 p.quantidade_parcelas,p.valor_programado,p.valor_pago_bruto,p.valor_pago_liquido,p.valor_devolvido,p.valor_estornado,
 x.parcelas_pendentes,
 (s.status='subempenhado' AND NOT x.legado AND NOT p.conciliado
 AND x.parcelas_pendentes=0 AND p.valor_pago_liquido=0 AND p.valor_programado=0
 AND NOT EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=s.lancamento_id)
 AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos_painel d JOIN public.emenda_subempenhos z ON z.id=d.subempenho_id WHERE z.lancamento_id=s.lancamento_id AND d.reconferencia_pendente)
 AND (p.quantidade_parcelas>0 OR p.ultimo_evento_conciliacao IS NOT NULL)) AS apto
FROM public.emenda_subempenhos s
JOIN public.emenda_pagamento_subempenhos_painel p ON p.subempenho_id=s.id
CROSS JOIN LATERAL (SELECT
 (EXISTS(SELECT 1 FROM public.emenda_liberacoes a WHERE a.lancamento_id=s.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_blocos_pagamento b WHERE b.lancamento_id=s.lancamento_id OR b.subempenho_id=s.id)) AS legado,
 (SELECT count(*) FROM public.emenda_pagamento_parcelas_painel q WHERE q.subempenho_id=s.id
 AND (q.valor_pago_liquido IS DISTINCT FROM 0::numeric OR q.valor_programado IS DISTINCT FROM 0::numeric)) AS parcelas_pendentes
) x;
REVOKE ALL ON public.emenda_l3b_recuperacao_painel FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_l3b_recuperacao_painel TO authenticated;

CREATE FUNCTION public.emenda_l3b_regularizado(p_sub uuid) RETURNS boolean
LANGUAGE sql STABLE SET search_path='' AS $$
 SELECT coalesce((SELECT apto FROM public.emenda_l3b_recuperacao_painel WHERE subempenho_id=p_sub),false)
$$;
REVOKE ALL ON FUNCTION public.emenda_l3b_regularizado(uuid) FROM PUBLIC,anon,authenticated;
-- Fotografia derivada, sem replicar os atos financeiros: os IDs e valores
-- dos comprovantes/programações permanecem consultáveis no próprio livro E.
CREATE FUNCTION public.emenda_l3b_fotografia(p_sub uuid) RETURNS jsonb
LANGUAGE sql STABLE SET search_path='' AS $$
 SELECT jsonb_build_object('parcelas',p.quantidade_parcelas,'programado',p.valor_programado,
 'pago_bruto',p.valor_pago_bruto,'pago_liquido',p.valor_pago_liquido,
 'devolvido',p.valor_devolvido,'estornado',p.valor_estornado,'conciliado',p.conciliado,
 'ultimo_evento_conciliacao',p.ultimo_evento_conciliacao,
 'evidencias',(SELECT coalesce(jsonb_agg(jsonb_build_object('parcela_id',q.id,'programacao_id',q.programacao_id,'comprovante_id',q.comprovante_id,'programado',q.valor_programado,'pago_liquido',q.valor_pago_liquido) ORDER BY q.id),'[]'::jsonb) FROM public.emenda_pagamento_parcelas_painel q WHERE q.subempenho_id=p_sub))
 FROM public.emenda_pagamento_subempenhos_painel p WHERE p.subempenho_id=p_sub
$$;
REVOKE ALL ON FUNCTION public.emenda_l3b_fotografia(uuid) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.emenda_l3_validar_cancelamento(a public.emenda_subempenhos,n public.emenda_subempenhos)
RETURNS void LANGUAGE plpgsql SET search_path='' AS $$
DECLARE c public.emenda_subempenho_cancelamentos%ROWTYPE;
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=a.emenda_id AND situacao IN ('ativa','cadastrada') FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Emenda indisponível.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.emenda_subempenho_cancelamentos WHERE subempenho_id=a.id;
 IF auth.uid() IS NULL OR NOT coalesce(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Cancelamento formal exige administrador.' USING ERRCODE='42501'; END IF;
 IF c.id IS NULL OR c.registrado_por IS DISTINCT FROM auth.uid() OR c.snapshot_anterior->'subempenho' IS DISTINCT FROM to_jsonb(a)
 OR c.valor_anterior IS DISTINCT FROM (CASE WHEN a.status='subempenhado' THEN a.valor_subempenhado ELSE a.valor_solicitado END)
 OR n.status<>'cancelado' OR n.valor_subempenhado IS NOT NULL OR n.motivo_cancelamento IS DISTINCT FROM c.motivo
 OR (to_jsonb(n)-ARRAY['status','valor_subempenhado','motivo_cancelamento','atualizado_em']) IS DISTINCT FROM (to_jsonb(a)-ARRAY['status','valor_subempenhado','motivo_cancelamento','atualizado_em'])
 OR a.status='cancelado'
 OR (public.emenda_l3_tem_pagamentos(a.id) AND (
   a.status<>'subempenhado' OR NOT public.emenda_l3b_regularizado(a.id)
   OR c.snapshot_anterior->'recuperacao_financeira' IS DISTINCT FROM public.emenda_l3b_fotografia(a.id)
 ))
 OR (NOT public.emenda_l3_tem_pagamentos(a.id) AND c.snapshot_anterior->>'recuperacao_financeira' IS NOT NULL)
 OR public.emenda_l2b_pendente(a.lancamento_id) IS NOT NULL
 OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne x WHERE x.lancamento_id=a.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_liberacoes x WHERE x.lancamento_id=a.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao x WHERE x.lancamento_id=a.lancamento_id AND x.competencia_id=a.competencia_id)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamentos l JOIN public.emenda_solicitacoes s ON s.id=l.solicitacao_id
 WHERE l.id=a.lancamento_id AND l.emenda_id=a.emenda_id AND s.id=a.solicitacao_id AND s.emenda_id=a.emenda_id AND l.status='emitido' AND l.excluido_em IS NULL AND s.status='emitida' AND s.valor_ne IS NOT NULL)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses m WHERE m.lancamento_id=a.lancamento_id AND m.competencia_id=a.competencia_id)
 THEN RAISE EXCEPTION 'Cancelamento formal incompatível com o histórico, a NE, os valores ou movimentos de pagamento.' USING ERRCODE='23514'; END IF;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l3_validar_cancelamento(public.emenda_subempenhos,public.emenda_subempenhos) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l3b_cancelar_interno(p_subempenho uuid,p_motivo text,p_numero text,p_link text,p_data date,p_valor_substituto numeric,p_confirmado boolean,p_chave uuid,p_recuperacao boolean)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ator uuid:=auth.uid(); s public.emenda_subempenhos%ROWTYPE; c public.emenda_subempenho_cancelamentos%ROWTYPE; novo uuid;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Somente administrador pode registrar cancelamento formal.' USING ERRCODE='42501'; END IF;
 IF p_chave IS NULL OR p_confirmado IS DISTINCT FROM true OR p_data IS NULL OR p_data>CURRENT_DATE
 OR length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 10 AND 2000 OR length(btrim(coalesce(p_numero,''))) NOT BETWEEN 1 AND 100
 OR coalesce(btrim(p_link),'') !~* '^https://[^[:space:]]+$' OR length(btrim(p_link))>2048
 OR (p_valor_substituto IS NOT NULL AND (p_valor_substituto<=0 OR p_valor_substituto<>round(p_valor_substituto,2) OR p_valor_substituto>99999999999999.99))
 THEN RAISE EXCEPTION 'Informe ato real de cancelamento, referência SEI, data, justificativa e valor corrigido válido quando houver.' USING ERRCODE='23514'; END IF;
 SELECT * INTO s FROM public.emenda_subempenhos WHERE id=p_subempenho;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=s.emenda_id FOR UPDATE;
 SELECT * INTO s FROM public.emenda_subempenhos WHERE id=p_subempenho FOR UPDATE;
 SELECT * INTO c FROM public.emenda_subempenho_cancelamentos WHERE id=p_chave;
 IF FOUND THEN
  IF c.subempenho_id=s.id AND c.registrado_por=ator AND c.motivo=btrim(p_motivo) AND c.numero_sei=btrim(p_numero) AND c.link_sei=btrim(p_link)
  AND c.data_documento=p_data AND c.valor_substituto IS NOT DISTINCT FROM p_valor_substituto AND (c.snapshot_anterior->>'recuperacao_financeira' IS NOT NULL)=p_recuperacao THEN RETURN c.id; END IF;
  RAISE EXCEPTION 'Chave idempotente usada com dados diferentes.' USING ERRCODE='23514';
 END IF;
 IF s.status='cancelado' OR (s.status='rascunho' AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=s.id))
 THEN RAISE EXCEPTION 'Ato cancelado ou rascunho sem documento; use cancelamento simples para rascunho.' USING ERRCODE='23514'; END IF;
 IF p_recuperacao IS NULL OR p_recuperacao IS DISTINCT FROM public.emenda_l3_tem_pagamentos(s.id)
 THEN RAISE EXCEPTION 'Selecione o procedimento compatível com o histórico financeiro do ato.' USING ERRCODE='23514'; END IF;
 IF p_recuperacao AND (s.status<>'subempenhado' OR NOT public.emenda_l3b_regularizado(s.id))
 THEN RAISE EXCEPTION 'Regularize primeiro todas as parcelas: reabra a conciliação vigente, registre estornos/devoluções reais e cancele as programações. Execução legada não é elegível.' USING ERRCODE='23514'; END IF;
 IF p_valor_substituto IS NOT NULL AND EXISTS(SELECT 1 FROM public.emenda_subempenhos x WHERE x.emenda_id=s.emenda_id AND x.chave_idempotencia=p_chave)
 THEN RAISE EXCEPTION 'Chave da substituição já utilizada.' USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_subempenho_cancelamentos(id,emenda_id,subempenho_id,tipo,motivo,numero_sei,link_sei,data_documento,valor_anterior,valor_substituto,substituicao_chave,snapshot_anterior,registrado_por)
 VALUES(p_chave,s.emenda_id,s.id,CASE WHEN p_valor_substituto IS NULL THEN 'cancelamento_formal' ELSE 'substituicao_financeira' END,btrim(p_motivo),btrim(p_numero),btrim(p_link),p_data,
 CASE WHEN s.status='subempenhado' THEN s.valor_subempenhado ELSE s.valor_solicitado END,p_valor_substituto,CASE WHEN p_valor_substituto IS NULL THEN NULL ELSE p_chave END,
 jsonb_build_object('subempenho',to_jsonb(s),'documentos',(SELECT coalesce(jsonb_agg(to_jsonb(d) ORDER BY d.id),'[]'::jsonb) FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=s.id),
 'conclusoes',(SELECT coalesce(jsonb_agg(to_jsonb(d) ORDER BY d.id),'[]'::jsonb) FROM public.emenda_subempenho_conclusoes d WHERE d.subempenho_id=s.id),
 'recuperacao_financeira',CASE WHEN p_recuperacao THEN public.emenda_l3b_fotografia(s.id) ELSE NULL END),ator);
 UPDATE public.emenda_subempenhos SET status='cancelado',valor_subempenhado=NULL,motivo_cancelamento=btrim(p_motivo),atualizado_em=now() WHERE id=s.id;
 IF p_valor_substituto IS NOT NULL THEN
  novo:=public.emenda_subempenho_criar(s.lancamento_id,s.competencia_id,p_valor_substituto,p_chave);
 END IF;
 RETURN p_chave;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l3b_cancelar_interno(uuid,text,text,text,date,numeric,boolean,uuid,boolean) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l3_cancelar_formal(p_subempenho uuid,p_motivo text,p_numero text,p_link text,p_data date,p_valor_substituto numeric,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT public.emenda_l3b_cancelar_interno(p_subempenho,p_motivo,p_numero,p_link,p_data,p_valor_substituto,p_confirmado,p_chave,false)
$$;
REVOKE ALL ON FUNCTION public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l3b_cancelar_formal(p_subempenho uuid,p_motivo text,p_numero text,p_link text,p_data date,p_valor_substituto numeric,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT public.emenda_l3b_cancelar_interno(p_subempenho,p_motivo,p_numero,p_link,p_data,p_valor_substituto,p_confirmado,p_chave,true)
$$;
REVOKE ALL ON FUNCTION public.emenda_l3b_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l3b_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
