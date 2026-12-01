-- L2a: substituição/reconferência de subetapa não concluída, sem alteração financeira.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $$ BEGIN
 IF to_regclass('public.emenda_subempenho_retificacoes') IS NULL OR to_regprocedure('public.emenda_k_confirmar_envio(uuid,text,text,date)') IS NULL THEN
 RAISE EXCEPTION 'Instale K1b/K4/L1 antes de L2.'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos GROUP BY subempenho_id,tipo HAVING count(*)>1)
 THEN RAISE EXCEPTION 'Há documentos duplicados; interromper.'; END IF;
END $$;
CREATE TABLE public.emenda_subempenho_revisoes(
 id uuid PRIMARY KEY,
 emenda_id uuid NOT NULL,
 subempenho_id uuid NOT NULL,
 tipo text NOT NULL CHECK(tipo IN ('solicitacao_liquidacao','movimento_liquidacao','aviso_subempenho')),
 versao integer NOT NULL CHECK(versao>=2),
 documento_anterior_id uuid NOT NULL UNIQUE,
 documento_novo_id uuid NOT NULL UNIQUE,
 motivo text NOT NULL CHECK(length(btrim(motivo)) BETWEEN 10 AND 2000),
 referencia_sei text NOT NULL CHECK(length(btrim(referencia_sei)) BETWEEN 1 AND 100),
 referencia_link text NOT NULL CHECK(referencia_link ~* '^https://[^[:space:]]+$' AND length(referencia_link)<=2048),
 snapshot_anterior jsonb NOT NULL,
 registrado_por uuid NOT NULL REFERENCES auth.users(id),
 registrado_em timestamptz NOT NULL DEFAULT now(),
 CHECK(documento_anterior_id<>documento_novo_id),
 UNIQUE(subempenho_id,tipo,versao),
 FOREIGN KEY(documento_anterior_id,emenda_id,subempenho_id) REFERENCES public.emenda_subempenho_documentos(id,emenda_id,subempenho_id) ON DELETE RESTRICT,
 FOREIGN KEY(documento_novo_id,emenda_id,subempenho_id) REFERENCES public.emenda_subempenho_documentos(id,emenda_id,subempenho_id) ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED
);
ALTER TABLE public.emenda_subempenho_revisoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_subempenho_revisoes FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_subempenho_revisoes TO authenticated;
CREATE POLICY emenda_l2_leitura ON public.emenda_subempenho_revisoes FOR SELECT TO authenticated
 USING(public.has_any_role((SELECT auth.uid()),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));
CREATE TRIGGER guard_emenda_l2_imutavel BEFORE UPDATE OR DELETE ON public.emenda_subempenho_revisoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_sub_evidencia_imutavel();
CREATE TRIGGER audit_emenda_l2 AFTER INSERT ON public.emenda_subempenho_revisoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_auditar_lancamento();
ALTER TABLE public.emenda_subempenho_documentos DROP CONSTRAINT emenda_subempenho_documentos_subempenho_id_tipo_key;
CREATE INDEX emenda_l2_doc_etapa_idx ON public.emenda_subempenho_documentos(subempenho_id,tipo);
CREATE FUNCTION public.emenda_l_guard_insercao_documento() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=NEW.subempenho_id AND d.tipo=NEW.tipo)
 AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r JOIN public.emenda_subempenho_documentos d ON d.id=r.documento_anterior_id
 WHERE r.documento_novo_id=NEW.id AND r.subempenho_id=NEW.subempenho_id AND r.emenda_id=NEW.emenda_id AND r.tipo=NEW.tipo
 AND d.tipo=NEW.tipo AND d.politica_id IS NOT DISTINCT FROM NEW.politica_id AND d.valor_documentado IS NOT DISTINCT FROM NEW.valor_documentado)
 THEN RAISE EXCEPTION 'Nova evidência exige revisão documental formal.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=NEW.subempenho_id AND d.tipo=NEW.tipo AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=d.id))
 THEN RAISE EXCEPTION 'Já existe documento vigente nesta subetapa.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l_guard_insercao_documento() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER guard_emenda_l2_insercao BEFORE INSERT ON public.emenda_subempenho_documentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l_guard_insercao_documento();
CREATE FUNCTION public.emenda_l_substituir_documento(p_documento uuid,p_numero text,p_link text,p_data date,p_motivo text,p_referencia_sei text,p_referencia_link text,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); d public.emenda_subempenho_documentos%ROWTYPE; s public.emenda_subempenhos%ROWTYPE;
 r public.emenda_subempenho_revisoes%ROWTYPE; n public.emenda_subempenho_documentos%ROWTYPE; versao integer; esperado text;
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
  IF r.documento_anterior_id=d.id AND r.registrado_por=ator AND r.motivo=btrim(p_motivo) AND r.referencia_sei=btrim(p_referencia_sei)
  AND r.referencia_link=btrim(p_referencia_link) AND n.numero_sei=btrim(p_numero) AND n.link_sei=btrim(p_link) AND n.data_documento=p_data THEN RETURN n.id; END IF;
  RAISE EXCEPTION 'Chave idempotente utilizada com outros dados.' USING ERRCODE='23514';
 END IF;
 esperado:=CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho' WHEN 'movimento_liquidacao' THEN 'solicitado' WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 IF s.status IS DISTINCT FROM esperado OR d.politica_id IS NULL
 OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=s.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_subempenho_conclusoes c WHERE c.documento_id=d.id)
 OR EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos x WHERE x.subempenho_id=d.subempenho_id AND x.tipo<>d.tipo AND
 CASE x.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END >
 CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END)
 THEN RAISE EXCEPTION 'Subetapa concluída, indisponível ou NE encerrada; revisão de etapas posteriores exige procedimento próprio.' USING ERRCODE='23514'; END IF;
 IF NOT (NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes rv WHERE rv.documento_anterior_id=d.id)) THEN RAISE EXCEPTION 'Documento substituído; atualize a prévia.' USING ERRCODE='40001'; END IF;
 SELECT coalesce(max(x.versao),1)+1 INTO versao FROM public.emenda_subempenho_revisoes x WHERE x.subempenho_id=d.subempenho_id AND x.tipo=d.tipo;
 INSERT INTO public.emenda_subempenho_revisoes(id,emenda_id,subempenho_id,tipo,versao,documento_anterior_id,documento_novo_id,motivo,referencia_sei,referencia_link,snapshot_anterior,registrado_por)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,versao,d.id,p_chave,btrim(p_motivo),btrim(p_referencia_sei),btrim(p_referencia_link),
 jsonb_build_object('documento',to_jsonb(d),
 'link_vigente',coalesce((SELECT x.link_novo FROM public.emenda_subempenho_retificacoes x WHERE x.documento_id=d.id ORDER BY x.versao DESC LIMIT 1),d.link_sei),
 'assinaturas',coalesce((SELECT jsonb_agg(to_jsonb(a) ORDER BY a.grupo) FROM public.emenda_subempenho_assinaturas a WHERE a.documento_id=d.id),'[]'::jsonb),
 'encaminhamento',(SELECT to_jsonb(e) FROM public.emenda_subempenho_encaminhamentos e WHERE e.documento_id=d.id)),ator);
 INSERT INTO public.emenda_subempenho_documentos(id,emenda_id,subempenho_id,tipo,numero_sei,link_sei,data_documento,valor_documentado,politica_id,registrado_por)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,btrim(p_numero),btrim(p_link),p_data,d.valor_documentado,d.politica_id,ator);
 RETURN p_chave;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l_substituir_documento(uuid,text,text,date,text,text,text,boolean,uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.emenda_subempenho_documentar(
 p_subempenho uuid,p_tipo text,p_numero text,p_link text,p_data date,
 p_valor_aviso numeric DEFAULT NULL
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); sub public.emenda_subempenhos%ROWTYPE;
 doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 esperado text; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
  ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para documentar subempenhos.' USING ERRCODE='42501'; END IF;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=sub.emenda_id FOR UPDATE;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho FOR UPDATE;

 IF p_tipo IS NULL OR p_tipo NOT IN ('solicitacao_liquidacao','movimento_liquidacao','aviso_subempenho')
  OR length(btrim(coalesce(p_numero,'')))=0 OR length(btrim(coalesce(p_numero,'')))>100
  OR coalesce(p_link,'') !~* '^https://[^[:space:]]+$'
  OR p_data IS NULL OR p_data>CURRENT_DATE
  OR (p_tipo='aviso_subempenho' AND
   (p_valor_aviso IS NULL OR p_valor_aviso<=0 OR p_valor_aviso<>round(p_valor_aviso,2)))
  OR (p_tipo<>'aviso_subempenho' AND p_valor_aviso IS NOT NULL)
 THEN RAISE EXCEPTION 'Documento, data ou valor efetivo inválidos.' USING ERRCODE='23514'; END IF;

 SELECT * INTO doc FROM public.emenda_subempenho_documentos
 WHERE subempenho_id=p_subempenho AND tipo=p_tipo AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=emenda_subempenho_documentos.id);
 IF FOUND THEN
  IF doc.numero_sei=btrim(p_numero) AND doc.link_sei=btrim(p_link)
   AND doc.data_documento=p_data AND doc.valor_documentado IS NOT DISTINCT FROM p_valor_aviso
  THEN RETURN doc.id; END IF;
  RAISE EXCEPTION 'Documento registrado com dados diferentes; retificação formal necessária.'
   USING ERRCODE='23514';
 END IF;

 esperado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho'
  WHEN 'movimento_liquidacao' THEN 'solicitado'
  WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 IF sub.status IS DISTINCT FROM esperado THEN
  RAISE EXCEPTION 'Subetapa indisponível: conclua a anterior.' USING ERRCODE='23514'; END IF;

 SELECT * INTO politica FROM public.emenda_k_resolver_matriz(sub.emenda_id,p_tipo);
 IF politica.id IS NULL THEN
  RAISE EXCEPTION 'Matriz de assinatura e encaminhamento não homologada para esta subetapa.'
   USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_subempenho_documentos
 (emenda_id,subempenho_id,tipo,numero_sei,link_sei,data_documento,valor_documentado,
  politica_id,registrado_por)
 VALUES(sub.emenda_id,sub.id,p_tipo,btrim(p_numero),btrim(p_link),p_data,
  p_valor_aviso,politica.id,ator) RETURNING id INTO novo;
 RETURN novo;
END;
$body$;
CREATE OR REPLACE FUNCTION public.emenda_subempenho_assinar(
 p_documento uuid,p_grupo text,p_signatario text,p_cargo text,
 p_numero_sei text,p_link_sei text,p_data date
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 anterior public.emenda_subempenho_assinaturas%ROWTYPE; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para conferir assinaturas.' USING ERRCODE='42501'; END IF;
 SELECT * INTO doc FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Documento não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=doc.emenda_id FOR UPDATE;
 SELECT * INTO doc FROM public.emenda_subempenho_documentos WHERE id=p_documento FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=doc.id)
 THEN RAISE EXCEPTION 'Documento substituído; atualize a subetapa e reconfira a versão vigente.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_conclusoes WHERE documento_id=doc.id)
 THEN RAISE EXCEPTION 'Etapa já concluída: assinatura adicional exige revisão formal.'
  USING ERRCODE='23514'; END IF;
 SELECT * INTO politica FROM public.emenda_subempenho_matrizes WHERE id=doc.politica_id;
 IF politica.id IS NULL
  OR NOT (p_grupo=ANY(politica.grupos_obrigatorios)
          OR p_grupo=ANY(politica.grupos_opcionais))
  OR length(btrim(coalesce(p_signatario,'')))<3
  OR length(btrim(coalesce(p_cargo,'')))<3
  OR length(btrim(coalesce(p_numero_sei,'')))=0
  OR coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
  OR p_data IS NULL OR p_data>CURRENT_DATE OR p_data<doc.data_documento
 THEN RAISE EXCEPTION 'Grupo, signatário ou evidência de assinatura inválidos.'
  USING ERRCODE='23514'; END IF;
 SELECT * INTO anterior FROM public.emenda_subempenho_assinaturas
 WHERE documento_id=doc.id AND grupo=p_grupo;
 IF FOUND THEN
  IF anterior.signatario_nome=btrim(p_signatario) AND anterior.cargo_signatario=btrim(p_cargo)
   AND anterior.numero_sei=btrim(p_numero_sei) AND anterior.link_sei=btrim(p_link_sei)
   AND anterior.data_assinatura=p_data THEN RETURN anterior.id; END IF;
  RAISE EXCEPTION 'Assinatura deste grupo já conferida. Retificação formal necessária.'
   USING ERRCODE='23514';
 END IF;
 INSERT INTO public.emenda_subempenho_assinaturas
 (emenda_id,subempenho_id,documento_id,grupo,signatario_nome,cargo_signatario,
  numero_sei,link_sei,data_assinatura,registrado_por)
 VALUES(doc.emenda_id,doc.subempenho_id,doc.id,p_grupo,btrim(p_signatario),
  btrim(p_cargo),btrim(p_numero_sei),btrim(p_link_sei),p_data,ator)
 RETURNING id INTO novo;
 RETURN novo;
END;
$body$;
CREATE OR REPLACE FUNCTION public.emenda_subempenho_encaminhar(
 p_documento uuid,p_numero_sei text,p_link_sei text,p_data date
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 enviado public.emenda_subempenho_encaminhamentos%ROWTYPE; pendentes integer; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para confirmar encaminhamento.' USING ERRCODE='42501'; END IF;
 SELECT * INTO doc FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Documento não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=doc.emenda_id FOR UPDATE;
 SELECT * INTO doc FROM public.emenda_subempenho_documentos WHERE id=p_documento FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=doc.id)
 THEN RAISE EXCEPTION 'Documento substituído; atualize a subetapa e reconfira a versão vigente.' USING ERRCODE='23514'; END IF;
 SELECT * INTO politica FROM public.emenda_subempenho_matrizes WHERE id=doc.politica_id;
 IF politica.id IS NULL OR NOT politica.exige_encaminhamento THEN
  RAISE EXCEPTION 'Esta subetapa não exige confirmação de encaminhamento.'
   USING ERRCODE='23514'; END IF;
 IF coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
  OR length(btrim(coalesce(p_numero_sei,'')))=0
  OR p_data IS NULL OR p_data<doc.data_documento OR p_data>CURRENT_DATE
 THEN RAISE EXCEPTION 'Comprovante de encaminhamento inválido.' USING ERRCODE='23514'; END IF;

 SELECT count(*) INTO pendentes FROM unnest(politica.grupos_obrigatorios) AS g(grupo_codigo)
 WHERE NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_assinaturas a
  WHERE a.documento_id=doc.id AND a.grupo=g.grupo_codigo);
 IF pendentes>0 THEN
  RAISE EXCEPTION 'Confira todos os grupos de assinatura antes de confirmar o encaminhamento.'
   USING ERRCODE='23514'; END IF;

 SELECT * INTO enviado FROM public.emenda_subempenho_encaminhamentos WHERE documento_id=doc.id;
 IF FOUND THEN
  IF enviado.numero_sei=btrim(p_numero_sei) AND enviado.link_sei=btrim(p_link_sei)
   AND enviado.data_encaminhamento=p_data THEN RETURN enviado.id; END IF;
  RAISE EXCEPTION 'Encaminhamento já confirmado com outra evidência.'
   USING ERRCODE='23514';
 END IF;
 INSERT INTO public.emenda_subempenho_encaminhamentos
 (emenda_id,subempenho_id,documento_id,destino,numero_sei,link_sei,
  data_encaminhamento,confirmado_por)
 VALUES(doc.emenda_id,doc.subempenho_id,doc.id,politica.destino_encaminhamento,
  btrim(p_numero_sei),btrim(p_link_sei),p_data,ator)
 RETURNING id INTO novo;
 RETURN novo;
END;
$body$;
CREATE OR REPLACE FUNCTION public.emenda_l_retificar_link(p_documento uuid,p_versao_esperada integer,p_link_novo text,p_motivo text,
 p_numero_sei text,p_data_documento date,p_mesmo_documento boolean,p_chave uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); d public.emenda_subempenho_documentos%ROWTYPE;
 s public.emenda_subempenhos%ROWTYPE; anterior public.emenda_subempenho_retificacoes%ROWTYPE;
 existente public.emenda_subempenho_retificacoes%ROWTYPE; link_atual text;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Somente administrador pode retificar o link documental.' USING ERRCODE='42501'; END IF;
 IF p_mesmo_documento IS DISTINCT FROM true OR p_chave IS NULL OR p_versao_esperada IS NULL OR p_versao_esperada<0
 OR coalesce(btrim(p_link_novo),'') !~* '^https://[^[:space:]]+$' OR length(btrim(p_link_novo))>2048
 OR length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 10 AND 2000
 THEN RAISE EXCEPTION 'Confirme o mesmo documento, informe link HTTPS e motivo de 10 a 2000 caracteres.' USING ERRCODE='23514'; END IF;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Documento não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=d.emenda_id FOR UPDATE;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento FOR UPDATE;
 SELECT * INTO s FROM public.emenda_subempenhos WHERE id=d.subempenho_id FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes r WHERE r.documento_anterior_id=d.id)
 THEN RAISE EXCEPTION 'Documento substituído; retifique somente a versão vigente.' USING ERRCODE='23514'; END IF;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho não localizado.' USING ERRCODE='23514'; END IF;
 IF d.numero_sei IS DISTINCT FROM btrim(p_numero_sei) OR d.data_documento IS DISTINCT FROM p_data_documento
 THEN RAISE EXCEPTION 'Número ou data não correspondem ao documento original; substituição exige revisão própria.' USING ERRCODE='23514'; END IF;
 SELECT * INTO existente FROM public.emenda_subempenho_retificacoes WHERE id=p_chave;
 IF FOUND THEN
  IF existente.documento_id=d.id AND existente.registrado_por=ator AND existente.versao=p_versao_esperada+1
   AND existente.link_novo=btrim(p_link_novo) AND existente.motivo=btrim(p_motivo)
  THEN RETURN existente.id; END IF;
  RAISE EXCEPTION 'Chave idempotente já usada com outros dados.' USING ERRCODE='23514';
 END IF;
 IF s.status='cancelado' OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=s.lancamento_id)
 THEN RAISE EXCEPTION 'Execução cancelada ou NE encerrada; aguarde o fluxo próprio de revisão.' USING ERRCODE='23514'; END IF;
 SELECT * INTO anterior FROM public.emenda_subempenho_retificacoes WHERE documento_id=d.id ORDER BY versao DESC LIMIT 1;
 IF coalesce(anterior.versao,0)<>p_versao_esperada THEN RAISE EXCEPTION 'Outra retificação foi registrada; atualize a prévia.' USING ERRCODE='40001'; END IF;
 link_atual:=coalesce(anterior.link_novo,d.link_sei);
 IF link_atual=btrim(p_link_novo) THEN RAISE EXCEPTION 'O novo link é igual ao vigente.' USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_subempenho_retificacoes
 (id,emenda_id,subempenho_id,documento_id,versao,anterior_id,link_anterior,link_novo,motivo,numero_sei_conferido,data_documento_conferida,registrado_por)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.id,p_versao_esperada+1,anterior.id,link_atual,btrim(p_link_novo),btrim(p_motivo),d.numero_sei,d.data_documento,ator);
 RETURN p_chave;
END;
$body$;
CREATE OR REPLACE FUNCTION public.emenda_l_concluir_interno(
 p_subempenho uuid,p_tipo text,p_documento_esperado uuid
) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); sub public.emenda_subempenhos%ROWTYPE;
 doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 pendentes integer; estado_esperado text; novo_estado text;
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
 SELECT * INTO politica FROM public.emenda_subempenho_matrizes WHERE id=doc.politica_id;
 IF politica.id IS NULL THEN
  RAISE EXCEPTION 'Documento sem matriz homologada de assinaturas.' USING ERRCODE='23514'; END IF;

 estado_esperado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho'
  WHEN 'movimento_liquidacao' THEN 'solicitado'
  WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 novo_estado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'solicitado'
  WHEN 'movimento_liquidacao' THEN 'em_liquidacao'
  WHEN 'aviso_subempenho' THEN 'subempenhado' END;
 IF sub.status IS DISTINCT FROM estado_esperado THEN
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

 UPDATE public.emenda_subempenhos SET status=novo_estado,
  valor_subempenhado=CASE WHEN p_tipo='aviso_subempenho' THEN doc.valor_documentado ELSE NULL END,
  atualizado_em=now()
 WHERE id=sub.id;
 INSERT INTO public.emenda_subempenho_conclusoes
 (emenda_id,subempenho_id,documento_id,status_resultante,concluido_por)
 VALUES(sub.emenda_id,sub.id,doc.id,novo_estado,ator);
 RETURN true;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_l_concluir_interno(uuid,text,uuid) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.emenda_subempenho_concluir_etapa(p_subempenho uuid,p_tipo text) RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path='' AS $$
 SELECT public.emenda_l_concluir_interno(p_subempenho,p_tipo,NULL::uuid)
$$;
CREATE FUNCTION public.emenda_l_concluir_documento(p_documento uuid) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE d public.emenda_subempenho_documentos%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT coalesce(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Sem permissão.' USING ERRCODE='42501'; END IF;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Documento não localizado.' USING ERRCODE='23514'; END IF;
 RETURN public.emenda_l_concluir_interno(d.subempenho_id,d.tipo,d.id);
END $$;
REVOKE ALL ON FUNCTION public.emenda_l_concluir_documento(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l_concluir_documento(uuid) TO authenticated;
CREATE OR REPLACE FUNCTION public.emenda_k_confirmar_envio(p_documento uuid,p_numero_sei text,p_link_sei text,p_data date)
RETURNS boolean LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $body$
DECLARE d public.emenda_subempenho_documentos%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT coalesce(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Sem permissão para confirmar encaminhamento.' USING ERRCODE='42501'; END IF;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND OR d.tipo<>'movimento_liquidacao' THEN RAISE EXCEPTION 'Aviso de liquidação não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM public.emenda_subempenho_encaminhar(p_documento,p_numero_sei,p_link_sei,p_data);
 RETURN public.emenda_l_concluir_documento(d.id);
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
 coalesce(v.versao,1) AS revisao_documental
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
