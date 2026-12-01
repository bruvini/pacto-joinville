-- K4: aprovação institucional explícita, sem migração de registros financeiros.
-- Execute após K1b. Nenhuma política é aprovada pela instalação.
BEGIN;
DO $pre$
BEGIN
 IF to_regclass('public.emenda_subempenho_rascunhos') IS NULL THEN RAISE EXCEPTION 'Aplique K1b primeiro.'; END IF;
 IF (SELECT md5(prosrc) FROM pg_proc WHERE oid='public.emenda_subempenho_documentar(uuid,text,text,text,date,numeric)'::regprocedure) IS DISTINCT FROM 'e4c6d6c0b2401ee76cb5bd735c48d7f1'
 OR (SELECT md5(prosrc) FROM pg_proc WHERE oid='public.emenda_sub_matriz_guard()'::regprocedure) IS DISTINCT FROM '46913fd391660ae238eaef6d3023ebbc'
 OR (SELECT md5(prosrc) FROM pg_proc WHERE oid='public.emenda_sub_matriz_padrao_homologar(uuid,text,text,text)'::regprocedure) IS DISTINCT FROM '9906aa308f8870503b28dc4a621c74b7'
 THEN RAISE EXCEPTION 'Contrato divergente: nenhuma alteração efetuada.'; END IF;
END
$pre$;
CREATE TABLE public.emenda_sub_matriz_institucional (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 versao integer NOT NULL UNIQUE CHECK(versao>0),
 ativa boolean NOT NULL DEFAULT true,
 regras jsonb NOT NULL CHECK(jsonb_typeof(regras)='object'),
 referencia_sei text NOT NULL CHECK(length(btrim(referencia_sei)) BETWEEN 1 AND 100),
 referencia_link_sei text NOT NULL CHECK(referencia_link_sei ~* '^https://[^[:space:]]+$'),
 justificativa text NOT NULL CHECK(length(btrim(justificativa))>=10),
 homologada_por uuid NOT NULL REFERENCES auth.users(id),
 homologada_em timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX emenda_k_institucional_ativa ON public.emenda_sub_matriz_institucional(ativa) WHERE ativa;
ALTER TABLE public.emenda_sub_matriz_institucional ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_sub_matriz_institucional FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_sub_matriz_institucional TO authenticated;
CREATE POLICY emenda_k_institucional_leitura ON public.emenda_sub_matriz_institucional FOR SELECT TO authenticated
 USING(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));
ALTER TABLE public.emenda_subempenho_matrizes ADD COLUMN politica_institucional_id uuid REFERENCES public.emenda_sub_matriz_institucional(id);
CREATE OR REPLACE FUNCTION public.emenda_sub_matriz_guard()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Matriz homologada não pode ser excluída.' USING ERRCODE='23514'; END IF;
 IF NOT (OLD.ativa AND NOT NEW.ativa) OR (to_jsonb(NEW)-'ativa') IS DISTINCT FROM (to_jsonb(OLD)-'ativa') THEN
  RAISE EXCEPTION 'Matriz homologada é imutável: crie nova versão.' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END;
$body$;
CREATE TRIGGER emenda_k_guard_institucional BEFORE UPDATE OR DELETE ON public.emenda_sub_matriz_institucional FOR EACH ROW EXECUTE FUNCTION public.emenda_sub_matriz_guard();

CREATE FUNCTION public.emenda_k_matriz_institucional_homologar(p_numero_sei text,p_link_sei text,p_justificativa text)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); anterior public.emenda_sub_matriz_institucional%ROWTYPE; ver integer; regras_novas jsonb;
 comissao constant text:='Membro da Comissão de Gestão e Controle de Despesa';
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role]) THEN
  RAISE EXCEPTION 'Somente administrador homologa a política institucional.' USING ERRCODE='42501'; END IF;
 IF length(btrim(coalesce(p_numero_sei,''))) NOT BETWEEN 1 AND 100 OR coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
 OR length(btrim(coalesce(p_justificativa,'')))<10 THEN
  RAISE EXCEPTION 'Informe referência SEI e justificativa formal.' USING ERRCODE='23514'; END IF;
 regras_novas:=jsonb_build_object(
  'solicitacao_liquidacao',jsonb_build_object('obrigatorios',ARRAY[comissao],'opcionais',ARRAY['Fiscal'],'envio',false,'destino',NULL::text),
  'movimento_liquidacao',jsonb_build_object('obrigatorios',ARRAY[comissao],'opcionais',ARRAY['Fiscal'],'envio',true,'destino','SEFAZ.UAF.ADE'),
  'aviso_subempenho',jsonb_build_object('obrigatorios',ARRAY[]::text[],'opcionais',ARRAY[]::text[],'envio',false,'destino',NULL::text));
 PERFORM pg_advisory_xact_lock(611271405);
 SELECT * INTO anterior FROM public.emenda_sub_matriz_institucional WHERE ativa;
 IF anterior.id IS NOT NULL AND anterior.regras=regras_novas AND anterior.referencia_sei=btrim(p_numero_sei)
  AND anterior.referencia_link_sei=btrim(p_link_sei) AND anterior.justificativa=btrim(p_justificativa) THEN RETURN anterior.versao; END IF;
 SELECT coalesce(max(versao),0)+1 INTO ver FROM public.emenda_sub_matriz_institucional;
 UPDATE public.emenda_sub_matriz_institucional SET ativa=false WHERE ativa;
 INSERT INTO public.emenda_sub_matriz_institucional(versao,regras,referencia_sei,referencia_link_sei,justificativa,homologada_por)
 VALUES(ver,regras_novas,btrim(p_numero_sei),btrim(p_link_sei),btrim(p_justificativa),ator);
 RETURN ver;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_k_matriz_institucional_homologar(text,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_k_matriz_institucional_homologar(text,text,text) TO authenticated;

-- Resolução somente no servidor, sob o bloqueio da emenda. Matriz local sem origem institucional é exceção.
CREATE FUNCTION public.emenda_k_resolver_matriz(p_emenda uuid,p_tipo text)
RETURNS public.emenda_subempenho_matrizes LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $body$
DECLARE corrente public.emenda_subempenho_matrizes%ROWTYPE;
 institucional public.emenda_sub_matriz_institucional%ROWTYPE;
 regra jsonb; ver integer;
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=p_emenda FOR UPDATE;
 SELECT * INTO corrente FROM public.emenda_subempenho_matrizes WHERE emenda_id=p_emenda AND tipo=p_tipo AND ativa FOR UPDATE;
 IF corrente.id IS NOT NULL AND corrente.politica_institucional_id IS NULL THEN RETURN corrente; END IF;
 PERFORM pg_advisory_xact_lock(611271405);
 SELECT * INTO institucional FROM public.emenda_sub_matriz_institucional WHERE ativa;
 IF institucional.id IS NULL THEN RETURN NULL; END IF;
 IF corrente.politica_institucional_id=institucional.id THEN RETURN corrente; END IF;
 regra:=institucional.regras->p_tipo;
 IF regra IS NULL THEN RAISE EXCEPTION 'Subetapa sem regra institucional.' USING ERRCODE='23514'; END IF;
 SELECT coalesce(max(versao),0)+1 INTO ver FROM public.emenda_subempenho_matrizes WHERE emenda_id=p_emenda AND tipo=p_tipo;
 UPDATE public.emenda_subempenho_matrizes SET ativa=false WHERE emenda_id=p_emenda AND tipo=p_tipo AND ativa;
 INSERT INTO public.emenda_subempenho_matrizes(emenda_id,tipo,versao,grupos_obrigatorios,grupos_opcionais,exige_encaminhamento,destino_encaminhamento,referencia_sei,referencia_link_sei,justificativa,homologada_por,homologada_em,politica_institucional_id)
 VALUES(p_emenda,p_tipo,ver,ARRAY(SELECT jsonb_array_elements_text(regra->'obrigatorios')),ARRAY(SELECT jsonb_array_elements_text(regra->'opcionais')),
 (regra->>'envio')::boolean,regra->>'destino',institucional.referencia_sei,institucional.referencia_link_sei,institucional.justificativa,institucional.homologada_por,institucional.homologada_em,institucional.id)
 RETURNING * INTO corrente;
 RETURN corrente;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_k_resolver_matriz(uuid,text) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.emenda_sub_matriz_padrao_homologar(
 p_emenda uuid,p_numero_sei text,p_link_sei text,p_justificativa text
) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE
 ator uuid:=auth.uid();
 passo record;
 versao_atual integer;
 modelo_obrigatorios text[];
 modelo_opcionais text[];
 destino text;
 exige boolean;
 corrente public.emenda_subempenho_matrizes%ROWTYPE;
 alteracoes integer:=0;
 comissao constant text:='Membro da Comissão de Gestão e Controle de Despesa';
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role]) THEN
  RAISE EXCEPTION 'A matriz estruturada de Emendas só pode ser homologada por administrador.'
  USING ERRCODE='42501';
 END IF;
 IF nullif(btrim(coalesce(p_numero_sei,'')),'') IS NULL
    OR coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
    OR length(btrim(coalesce(p_justificativa,'')))<10 THEN
  RAISE EXCEPTION 'Informe número, link HTTPS do SEI e justificativa formal (mínimo 10 caracteres).'
  USING ERRCODE='23514';
 END IF;

 PERFORM 1 FROM public.emendas WHERE id=p_emenda FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Emenda não localizada.' USING ERRCODE='23514'; END IF;

 FOR passo IN SELECT t.tipo FROM
  (VALUES ('solicitacao_liquidacao'),('movimento_liquidacao'),('aviso_subempenho')) AS t(tipo)
 LOOP
  IF passo.tipo='aviso_subempenho' THEN
   modelo_obrigatorios:=ARRAY[]::text[];
   modelo_opcionais:=ARRAY[]::text[];
   exige:=false; destino:=NULL;
  ELSE
   modelo_obrigatorios:=ARRAY[comissao]::text[];
   modelo_opcionais:=ARRAY['Fiscal']::text[];
   exige:=passo.tipo='movimento_liquidacao';
   destino:=CASE WHEN exige THEN 'SEFAZ.UAF.ADE' ELSE NULL END;
  END IF;

  SELECT * INTO corrente FROM public.emenda_subempenho_matrizes
   WHERE emenda_id=p_emenda AND tipo=passo.tipo AND ativa
   FOR UPDATE;

  -- Reexecução idempotente com a mesma deliberação, sem apagar o histórico.
  IF FOUND
    AND corrente.politica_institucional_id IS NULL
    AND corrente.grupos_obrigatorios=modelo_obrigatorios
    AND corrente.grupos_opcionais=modelo_opcionais
    AND corrente.exige_encaminhamento=exige
    AND corrente.destino_encaminhamento IS NOT DISTINCT FROM destino
    AND corrente.referencia_sei=btrim(p_numero_sei)
    AND corrente.referencia_link_sei=btrim(p_link_sei)
    AND corrente.justificativa=btrim(p_justificativa)
  THEN
   CONTINUE;
  END IF;

  SELECT coalesce(max(versao),0)+1 INTO versao_atual
  FROM public.emenda_subempenho_matrizes
  WHERE emenda_id=p_emenda AND tipo=passo.tipo;

  UPDATE public.emenda_subempenho_matrizes SET ativa=false
  WHERE emenda_id=p_emenda AND tipo=passo.tipo AND ativa;

  INSERT INTO public.emenda_subempenho_matrizes
   (emenda_id,tipo,versao,grupos_obrigatorios,grupos_opcionais,
    exige_encaminhamento,destino_encaminhamento,referencia_sei,
    referencia_link_sei,justificativa,homologada_por)
  VALUES
   (p_emenda,passo.tipo,versao_atual,modelo_obrigatorios,modelo_opcionais,
    exige,destino,btrim(p_numero_sei),btrim(p_link_sei),
    btrim(p_justificativa),ator);
  alteracoes:=alteracoes+1;
 END LOOP;
 RETURN alteracoes;
END;
$body$;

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
 WHERE subempenho_id=p_subempenho AND tipo=p_tipo;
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

NOTIFY pgrst, 'reload schema';
COMMIT;
