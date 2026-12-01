-- L2b: nova vigência documental de etapa concluída; NÃO reabre atos financeiros.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $$ BEGIN
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid)'::regprocedure)) IS DISTINCT FROM '5bc1b3c94b15caa3d2957d1f8efd49eb'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l_concluir_interno(uuid,text,uuid)'::regprocedure)) IS DISTINCT FROM 'db47f524326bb19b458f44245486343d'
 THEN RAISE EXCEPTION 'Contratos L2a divergentes. Não prosseguir.'; END IF;
END $$;
ALTER TABLE public.emenda_subempenho_revisoes ADD COLUMN conclusao_anterior_id uuid REFERENCES public.emenda_subempenho_conclusoes(id) ON DELETE RESTRICT;
CREATE INDEX emenda_l2b_revisao_concluida_idx ON public.emenda_subempenho_revisoes(subempenho_id,documento_novo_id) WHERE conclusao_anterior_id IS NOT NULL;

CREATE FUNCTION public.emenda_l2b_pendente(p_lancamento uuid)
RETURNS uuid LANGUAGE sql VOLATILE SET search_path='' AS $$
 SELECT r.documento_novo_id FROM public.emenda_subempenho_revisoes r
 JOIN public.emenda_subempenhos s ON s.id=r.subempenho_id
 WHERE s.lancamento_id=p_lancamento AND r.conclusao_anterior_id IS NOT NULL
 AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_conclusoes c WHERE c.documento_id=r.documento_novo_id)
 ORDER BY r.registrado_em,r.id LIMIT 1
$$;
REVOKE ALL ON FUNCTION public.emenda_l2b_pendente(uuid) FROM PUBLIC,anon,authenticated;

-- Trava transacional por NE. Todos os caminhos de escrita passam pelos triggers,
-- inclusive RPCs antigas e novas. Única exceção: evidências da versão em reconferência.
CREATE FUNCTION public.emenda_l2b_guard() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE linha jsonb; em uuid; lanc uuid; sub uuid; doc uuid; pend uuid;
BEGIN
 linha:=CASE WHEN TG_OP='DELETE' THEN to_jsonb(OLD) ELSE to_jsonb(NEW) END;
 em:=(linha->>'emenda_id')::uuid;
 IF em IS NULL THEN RAISE EXCEPTION 'Emenda não identificada na trava documental.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=em FOR UPDATE;
 IF TG_TABLE_NAME='emenda_ajustes_valor' THEN
  IF EXISTS(SELECT 1 FROM public.emenda_subempenhos s WHERE s.emenda_id=em AND public.emenda_l2b_pendente(s.lancamento_id) IS NOT NULL)
  THEN RAISE EXCEPTION 'Reconferência documental pendente nesta emenda.' USING ERRCODE='23514'; END IF;
 ELSIF TG_TABLE_NAME='emenda_solicitacoes' THEN
  IF EXISTS(SELECT 1 FROM public.emenda_subempenhos s WHERE s.solicitacao_id=(linha->>'id')::uuid AND public.emenda_l2b_pendente(s.lancamento_id) IS NOT NULL)
  THEN RAISE EXCEPTION 'Reconferência documental pendente nesta NE.' USING ERRCODE='23514'; END IF;
 ELSE
  lanc:=(linha->>'lancamento_id')::uuid;
  IF TG_TABLE_NAME='emenda_lancamentos' THEN lanc:=(linha->>'id')::uuid; END IF;
  IF lanc IS NULL THEN
   sub:=(linha->>'subempenho_id')::uuid;
   SELECT s.lancamento_id INTO lanc FROM public.emenda_subempenhos s WHERE s.id=sub;
  END IF;
  IF lanc IS NULL THEN RAISE EXCEPTION 'NE não identificada na trava documental.' USING ERRCODE='23514'; END IF;
  pend:=public.emenda_l2b_pendente(lanc);
  IF pend IS NOT NULL THEN
   doc:=CASE WHEN TG_TABLE_NAME='emenda_subempenho_documentos' THEN (linha->>'id')::uuid ELSE (linha->>'documento_id')::uuid END;
   IF TG_OP<>'INSERT' OR TG_TABLE_NAME NOT IN ('emenda_subempenho_documentos','emenda_subempenho_assinaturas','emenda_subempenho_encaminhamentos','emenda_subempenho_conclusoes','emenda_subempenho_retificacoes') OR doc IS DISTINCT FROM pend
   THEN RAISE EXCEPTION 'NE com reconferência documental pendente. Conclua a nova versão antes de movimentar ou encerrar.' USING ERRCODE='23514'; END IF;
  END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l2b_guard() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_anulacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_ne_competencias FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_liberacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_blocos_pagamento FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_encerramentos_sem_execucao FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_conciliacoes_ne FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_lancamento_meses FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_fluxo_documentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_parcelas FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_programacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_comprovantes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_ajustes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_retificacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_pagamento_conciliacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_documentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_assinaturas FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_conclusoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_retificacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenho_rascunhos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenhos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_solicitacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_lancamentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();
CREATE TRIGGER guard_l2b_reconferencia BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_ajustes_valor FOR EACH ROW EXECUTE FUNCTION public.emenda_l2b_guard();

CREATE OR REPLACE FUNCTION public.emenda_l_revisar_interno(p_documento uuid,p_numero text,p_link text,p_data date,p_motivo text,p_referencia_sei text,p_referencia_link text,p_confirmado boolean,p_chave uuid,p_concluida boolean)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); d public.emenda_subempenho_documentos%ROWTYPE; s public.emenda_subempenhos%ROWTYPE;
 r public.emenda_subempenho_revisoes%ROWTYPE; n public.emenda_subempenho_documentos%ROWTYPE; versao integer; esperado text; conclusao public.emenda_subempenho_conclusoes%ROWTYPE; resultante text;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Somente administrador pode autorizar revisão documental.' USING ERRCODE='42501'; END IF;
 IF p_confirmado IS DISTINCT FROM true OR p_chave IS NULL OR p_data IS NULL OR p_data>CURRENT_DATE
 OR length(btrim(coalesce(p_numero,''))) NOT BETWEEN 1 AND 100
 OR coalesce(btrim(p_link),'') !~* '^https://[^[:space:]]+$' OR length(btrim(p_link))>2048
 OR length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 10 AND 2000
 OR length(btrim(coalesce(p_referencia_sei,''))) NOT BETWEEN 1 AND 100
 OR coalesce(btrim(p_referencia_link),'') !~* '^https://[^[:space:]]+$' OR length(btrim(p_referencia_link))>2048
 THEN RAISE EXCEPTION 'Informe documento, data, justificativa, referência administrativa SEI e confirmação de reconferência.' USING ERRCODE='23514'; END IF;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Documento não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=d.emenda_id FOR UPDATE;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento FOR UPDATE;
 SELECT * INTO s FROM public.emenda_subempenhos WHERE id=d.subempenho_id FOR UPDATE;
 SELECT * INTO r FROM public.emenda_subempenho_revisoes WHERE id=p_chave;
 IF FOUND THEN
  SELECT * INTO n FROM public.emenda_subempenho_documentos WHERE id=r.documento_novo_id;
  IF r.documento_anterior_id=d.id AND (r.conclusao_anterior_id IS NOT NULL)=p_concluida AND r.registrado_por=ator AND r.motivo=btrim(p_motivo) AND r.referencia_sei=btrim(p_referencia_sei)
  AND r.referencia_link=btrim(p_referencia_link) AND n.numero_sei=btrim(p_numero) AND n.link_sei=btrim(p_link) AND n.data_documento=p_data THEN RETURN n.id; END IF;
  RAISE EXCEPTION 'Chave idempotente utilizada com outros dados.' USING ERRCODE='23514';
 END IF;
 esperado:=CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho' WHEN 'movimento_liquidacao' THEN 'solicitado' WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 IF p_concluida IS NULL OR d.politica_id IS NULL OR s.status='cancelado'
 OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=s.lancamento_id)
 THEN RAISE EXCEPTION 'NE encerrada, subempenho cancelado ou matriz inexistente.' USING ERRCODE='23514'; END IF;
 IF public.emenda_l2b_pendente(s.lancamento_id) IS NOT NULL THEN
 RAISE EXCEPTION 'Conclua a reconferência documental pendente nesta NE antes de iniciar outra revisão.' USING ERRCODE='23514'; END IF;
 SELECT * INTO conclusao FROM public.emenda_subempenho_conclusoes c WHERE c.documento_id=d.id;
 resultante:=CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 'solicitado' WHEN 'movimento_liquidacao' THEN 'em_liquidacao' WHEN 'aviso_subempenho' THEN 'subempenhado' END;
 IF p_concluida THEN
  IF conclusao.id IS NULL OR conclusao.status_resultante<>resultante
  OR NOT (CASE s.status WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 WHEN 'subempenhado' THEN 3 ELSE 0 END >=
          CASE resultante WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 ELSE 3 END)
  OR (d.tipo='aviso_subempenho' AND s.valor_subempenhado IS DISTINCT FROM d.valor_documentado)
  THEN RAISE EXCEPTION 'A etapa não possui conclusão compatível com o estado e valor atuais.' USING ERRCODE='23514'; END IF;
 ELSE
  IF s.status IS DISTINCT FROM esperado OR conclusao.id IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos x WHERE x.subempenho_id=d.subempenho_id AND x.tipo<>d.tipo AND
   CASE x.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END >
   CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END)
  THEN RAISE EXCEPTION 'Subetapa concluída ou indisponível; use a revisão específica para etapas concluídas.' USING ERRCODE='23514'; END IF;
 END IF;
 IF NOT (NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes rv WHERE rv.documento_anterior_id=d.id)) THEN RAISE EXCEPTION 'Documento substituído; atualize a prévia.' USING ERRCODE='40001'; END IF;
 SELECT coalesce(max(x.versao),1)+1 INTO versao FROM public.emenda_subempenho_revisoes x WHERE x.subempenho_id=d.subempenho_id AND x.tipo=d.tipo;
 INSERT INTO public.emenda_subempenho_revisoes(id,emenda_id,subempenho_id,tipo,versao,documento_anterior_id,documento_novo_id,motivo,referencia_sei,referencia_link,snapshot_anterior,registrado_por,conclusao_anterior_id)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,versao,d.id,p_chave,btrim(p_motivo),btrim(p_referencia_sei),btrim(p_referencia_link),
 jsonb_build_object('documento',to_jsonb(d),
 'link_vigente',coalesce((SELECT x.link_novo FROM public.emenda_subempenho_retificacoes x WHERE x.documento_id=d.id ORDER BY x.versao DESC LIMIT 1),d.link_sei),
 'assinaturas',coalesce((SELECT jsonb_agg(to_jsonb(a) ORDER BY a.grupo) FROM public.emenda_subempenho_assinaturas a WHERE a.documento_id=d.id),'[]'::jsonb),
 'encaminhamento',(SELECT to_jsonb(e) FROM public.emenda_subempenho_encaminhamentos e WHERE e.documento_id=d.id),
 'conclusao',CASE WHEN p_concluida THEN to_jsonb(conclusao) ELSE NULL END),ator,CASE WHEN p_concluida THEN conclusao.id ELSE NULL END);
 INSERT INTO public.emenda_subempenho_documentos(id,emenda_id,subempenho_id,tipo,numero_sei,link_sei,data_documento,valor_documentado,politica_id,registrado_por)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,btrim(p_numero),btrim(p_link),p_data,d.valor_documentado,d.politica_id,ator);
 RETURN p_chave;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_l_revisar_interno(uuid,text,text,date,text,text,text,boolean,uuid,boolean) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l_substituir_documento(p_documento uuid,p_numero text,p_link text,p_data date,p_motivo text,p_referencia_sei text,p_referencia_link text,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT public.emenda_l_revisar_interno(p_documento,p_numero,p_link,p_data,p_motivo,p_referencia_sei,p_referencia_link,p_confirmado,p_chave,false)
$$;
REVOKE ALL ON FUNCTION public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l_revisar_concluida(p_documento uuid,p_numero text,p_link text,p_data date,p_motivo text,p_referencia_sei text,p_referencia_link text,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT public.emenda_l_revisar_interno(p_documento,p_numero,p_link,p_data,p_motivo,p_referencia_sei,p_referencia_link,p_confirmado,p_chave,true)
$$;
REVOKE ALL ON FUNCTION public.emenda_l_revisar_concluida(uuid,text,text,date,text,text,text,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l_revisar_concluida(uuid,text,text,date,text,text,text,boolean,uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.emenda_l_concluir_interno(
 p_subempenho uuid,p_tipo text,p_documento_esperado uuid
) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); sub public.emenda_subempenhos%ROWTYPE;
 doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 pendentes integer; estado_esperado text; novo_estado text; anterior public.emenda_subempenho_conclusoes%ROWTYPE; em_reconferencia boolean; bloqueio uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para concluir subetapas.' USING ERRCODE='42501'; END IF;
 IF p_tipo IS NULL OR p_tipo NOT IN ('solicitacao_liquidacao','movimento_liquidacao','aviso_subempenho')
 THEN RAISE EXCEPTION 'Subetapa não reconhecida.' USING ERRCODE='23514'; END IF;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=sub.emenda_id FOR UPDATE;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho FOR UPDATE;
 SELECT * INTO doc FROM public.emenda_subempenho_documentos
 WHERE subempenho_id=sub.id AND tipo=p_tipo AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=emenda_subempenho_documentos.id);
 IF NOT FOUND THEN RAISE EXCEPTION 'Registre primeiro o documento desta subetapa.'
  USING ERRCODE='23514'; END IF;
 IF (p_documento_esperado IS NOT NULL AND p_documento_esperado<>doc.id)
 OR (p_documento_esperado IS NULL AND EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_novo_id=doc.id))
 THEN RAISE EXCEPTION 'A conclusão exige a versão documental vigente; atualize o painel.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_conclusoes WHERE documento_id=doc.id)
 THEN RETURN true; END IF;
 bloqueio:=public.emenda_l2b_pendente(sub.lancamento_id);
 IF bloqueio IS NOT NULL AND bloqueio<>doc.id THEN RAISE EXCEPTION 'Reconferência documental pendente nesta NE.' USING ERRCODE='23514'; END IF;
 SELECT c.* INTO anterior FROM public.emenda_subempenho_revisoes r JOIN public.emenda_subempenho_conclusoes c ON c.id=r.conclusao_anterior_id
 WHERE r.documento_novo_id=doc.id;
 em_reconferencia:=FOUND;
 IF em_reconferencia AND (p_documento_esperado IS DISTINCT FROM doc.id OR bloqueio IS DISTINCT FROM doc.id
 OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=sub.lancamento_id))
 THEN RAISE EXCEPTION 'Reconferência indisponível ou NE encerrada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO politica FROM public.emenda_subempenho_matrizes WHERE id=doc.politica_id;
 IF politica.id IS NULL THEN
  RAISE EXCEPTION 'Documento sem matriz homologada de assinaturas.' USING ERRCODE='23514'; END IF;

 estado_esperado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho'
  WHEN 'movimento_liquidacao' THEN 'solicitado'
  WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 novo_estado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'solicitado'
  WHEN 'movimento_liquidacao' THEN 'em_liquidacao'
  WHEN 'aviso_subempenho' THEN 'subempenhado' END;
 IF NOT em_reconferencia AND sub.status IS DISTINCT FROM estado_esperado THEN
  RAISE EXCEPTION 'A subetapa anterior precisa estar concluída.' USING ERRCODE='23514'; END IF;
 SELECT count(*) INTO pendentes FROM unnest(politica.grupos_obrigatorios) AS g(grupo_codigo)
 WHERE NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_assinaturas a
  WHERE a.documento_id=doc.id AND a.grupo=g.grupo_codigo);
 IF pendentes>0 THEN
  RAISE EXCEPTION 'Faltam assinaturas obrigatórias para esta subetapa.'
   USING ERRCODE='23514'; END IF;
 IF politica.exige_encaminhamento AND NOT EXISTS(
  SELECT 1 FROM public.emenda_subempenho_encaminhamentos e
  WHERE e.documento_id=doc.id AND e.destino=politica.destino_encaminhamento)
 THEN RAISE EXCEPTION 'Confirme o encaminhamento documental antes de concluir.'
  USING ERRCODE='23514'; END IF;
 IF p_tipo='aviso_subempenho' AND (doc.valor_documentado IS NULL OR doc.valor_documentado<=0)
 THEN RAISE EXCEPTION 'Aviso de Subempenho sem valor efetivo.' USING ERRCODE='23514'; END IF;

 IF em_reconferencia THEN
  IF anterior.status_resultante<>novo_estado
  OR (p_tipo='aviso_subempenho' AND sub.valor_subempenhado IS DISTINCT FROM doc.valor_documentado)
  OR NOT (CASE sub.status WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 WHEN 'subempenhado' THEN 3 ELSE 0 END >=
          CASE novo_estado WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 ELSE 3 END)
  THEN RAISE EXCEPTION 'Conclusão histórica incompatível com o estado financeiro atual.' USING ERRCODE='23514'; END IF;
 ELSE
  UPDATE public.emenda_subempenhos SET status=novo_estado,
   valor_subempenhado=CASE WHEN p_tipo='aviso_subempenho' THEN doc.valor_documentado ELSE NULL END,
   atualizado_em=now()
  WHERE id=sub.id;
 END IF;
 INSERT INTO public.emenda_subempenho_conclusoes
 (emenda_id,subempenho_id,documento_id,status_resultante,concluido_por)
 VALUES(sub.emenda_id,sub.id,doc.id,novo_estado,ator);
 RETURN true;
END;
$body$;
CREATE OR REPLACE VIEW public.emenda_subempenho_documentos_painel
WITH (security_invoker=true) AS
SELECT
 d.id,d.emenda_id,d.subempenho_id,d.tipo,d.numero_sei,coalesce(r.link_novo,d.link_sei) AS link_sei,d.data_documento,
 d.valor_documentado,d.registrado_em,d.politica_id,
 m.versao AS matriz_versao,m.grupos_obrigatorios,m.exige_encaminhamento,
 m.destino_encaminhamento,m.referencia_sei,
 coalesce(a.total_assinaturas,0)::integer AS assinaturas_conferidas,
 coalesce(f.grupos_pendentes,ARRAY[]::text[]) AS grupos_pendentes,
 e.id AS encaminhamento_id,e.data_encaminhamento,e.numero_sei AS encaminhamento_numero_sei,
 e.link_sei AS encaminhamento_link_sei,e.confirmado_em,
 c.id AS conclusao_id,c.concluido_em,c.status_resultante,
 CASE
  WHEN c.id IS NOT NULL THEN 'concluido'
  WHEN coalesce(cardinality(f.grupos_pendentes),0)>0 THEN 'aguardando_assinaturas'
  WHEN m.exige_encaminhamento AND e.id IS NULL THEN 'aguardando_encaminhamento'
  ELSE 'pronto_concluir'
 END AS status_documental,
 coalesce(v.versao,1) AS revisao_documental,
 (v.conclusao_anterior_id IS NOT NULL) AS revisao_de_concluida,
 (v.conclusao_anterior_id IS NOT NULL AND c.id IS NULL) AS reconferencia_pendente
FROM public.emenda_subempenho_documentos d
LEFT JOIN public.emenda_subempenho_matrizes m ON m.id=d.politica_id
LEFT JOIN LATERAL (
 SELECT x.link_novo FROM public.emenda_subempenho_retificacoes x
 WHERE x.documento_id=d.id ORDER BY x.versao DESC LIMIT 1
) r ON true
LEFT JOIN LATERAL (
 SELECT count(*) AS total_assinaturas
 FROM public.emenda_subempenho_assinaturas x WHERE x.documento_id=d.id
) a ON true
LEFT JOIN LATERAL (
 SELECT array_agg(g.grupo ORDER BY g.pos) AS grupos_pendentes
 FROM unnest(coalesce(m.grupos_obrigatorios,ARRAY[]::text[]))
 WITH ORDINALITY AS g(grupo,pos)
 WHERE NOT EXISTS (
  SELECT 1 FROM public.emenda_subempenho_assinaturas x
  WHERE x.documento_id=d.id AND x.grupo=g.grupo
 )
) f ON true
LEFT JOIN public.emenda_subempenho_encaminhamentos e ON e.documento_id=d.id
LEFT JOIN public.emenda_subempenho_conclusoes c ON c.documento_id=d.id
LEFT JOIN public.emenda_subempenho_revisoes v ON v.documento_novo_id=d.id
WHERE NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=d.id);


NOTIFY pgrst, 'reload schema';
COMMIT;
