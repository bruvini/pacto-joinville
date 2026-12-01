-- PACTO · Fase K1b/K3 · implantação aditiva manual, sem reexecução de migrations antigas.
-- Não formaliza documentos, não cria assinaturas, não modifica valores existentes.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $pre$
BEGIN
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_documentar(uuid,text,text,text,date,numeric)'::regprocedure)) IS DISTINCT FROM 'e4c6d6c0b2401ee76cb5bd735c48d7f1'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_encaminhar(uuid,text,text,date)'::regprocedure)) IS DISTINCT FROM '551b7d651fbd3fada65eb684b45f5475'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_concluir_etapa(uuid,text)'::regprocedure)) IS DISTINCT FROM '3e873a4c3f9cf639981cc2dd296ec861'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_guard_documento()'::regprocedure)) IS DISTINCT FROM '646e4d8afd916e5b847a5d770b9048fe'
 THEN RAISE EXCEPTION 'Contratos documentais divergentes. Não executar antes da reconciliação.'; END IF;
END
$pre$;
-- BEGIN K FIXTURE CONTRACTS
CREATE TABLE public.emenda_subempenho_rascunhos(
 subempenho_id uuid NOT NULL,
 emenda_id uuid NOT NULL,
 tipo text NOT NULL CHECK(tipo IN ('solicitacao_liquidacao','movimento_liquidacao','aviso_subempenho')),
 campos jsonb NOT NULL CHECK(jsonb_typeof(campos)='object'),
 versao integer NOT NULL CHECK(versao>0),
 atualizado_por uuid NOT NULL REFERENCES auth.users(id),
 atualizado_em timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(subempenho_id,tipo),
 FOREIGN KEY(subempenho_id,emenda_id) REFERENCES public.emenda_subempenhos(id,emenda_id) ON DELETE RESTRICT
);
ALTER TABLE public.emenda_subempenho_rascunhos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_subempenho_rascunhos FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_subempenho_rascunhos TO authenticated;
CREATE POLICY emenda_k_rascunho_read ON public.emenda_subempenho_rascunhos FOR SELECT TO authenticated
 USING(public.has_any_role((SELECT auth.uid()),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));

CREATE FUNCTION public.emenda_k_rascunho_salvar(p_subempenho uuid,p_tipo text,p_versao integer,p_campos jsonb)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); sub public.emenda_subempenhos%ROWTYPE;
 anterior public.emenda_subempenho_rascunhos%ROWTYPE; esperado text; nova integer;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Sem permissão para editar rascunhos.' USING ERRCODE='42501'; END IF;
 esperado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho' WHEN 'movimento_liquidacao' THEN 'solicitado' WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 IF esperado IS NULL OR p_versao IS NULL OR p_versao<0 OR p_campos IS NULL OR jsonb_typeof(p_campos)<>'object'
 THEN RAISE EXCEPTION 'Rascunho inválido.' USING ERRCODE='23514'; END IF;
 IF NOT (p_campos ?& ARRAY['numero','link','data','valorAviso']) OR
 EXISTS(SELECT 1 FROM jsonb_each(p_campos) e WHERE e.key NOT IN ('numero','link','data','valorAviso') OR jsonb_typeof(e.value)<>'string') OR
 length(p_campos->>'numero')>100 OR length(p_campos->>'link')>2048 OR length(p_campos->>'data')>10 OR length(p_campos->>'valorAviso')>40
 THEN RAISE EXCEPTION 'Campos de rascunho inválidos.' USING ERRCODE='23514'; END IF;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=sub.emenda_id FOR UPDATE;
 SELECT * INTO sub FROM public.emenda_subempenhos WHERE id=p_subempenho FOR UPDATE;
 IF sub.status IS DISTINCT FROM esperado OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=sub.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=sub.id AND d.tipo=p_tipo)
 THEN RAISE EXCEPTION 'Subetapa não editável; documento formalizado ou execução encerrada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO anterior FROM public.emenda_subempenho_rascunhos r WHERE r.subempenho_id=sub.id AND r.tipo=p_tipo FOR UPDATE;
 IF FOUND THEN
  IF anterior.campos=p_campos THEN RETURN anterior.versao; END IF;
  IF anterior.versao<>p_versao THEN RAISE EXCEPTION 'Rascunho alterado por outra sessão. Reabra o registro antes de continuar.' USING ERRCODE='40001'; END IF;
  UPDATE public.emenda_subempenho_rascunhos SET campos=p_campos,versao=versao+1,atualizado_por=ator,atualizado_em=now()
   WHERE subempenho_id=sub.id AND tipo=p_tipo RETURNING versao INTO nova;
 ELSE
  IF p_versao<>0 THEN RAISE EXCEPTION 'Versão de rascunho divergente.' USING ERRCODE='40001'; END IF;
  INSERT INTO public.emenda_subempenho_rascunhos(subempenho_id,emenda_id,tipo,campos,versao,atualizado_por)
   VALUES(sub.id,sub.emenda_id,p_tipo,p_campos,1,ator) RETURNING versao INTO nova;
 END IF;
 RETURN nova;
END;
$body$;

-- Formalização explícita do snapshot persistido. Mantém a RPC original como autoridade.
CREATE FUNCTION public.emenda_k_documentar_rascunho(p_subempenho uuid,p_tipo text,p_versao integer)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); em uuid; r public.emenda_subempenho_rascunhos%ROWTYPE; valor numeric; texto text;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Sem permissão para formalizar documentos.' USING ERRCODE='42501'; END IF;
 SELECT emenda_id INTO em FROM public.emenda_subempenhos WHERE id=p_subempenho;
 IF em IS NULL THEN RAISE EXCEPTION 'Subempenho inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=em FOR UPDATE;
 SELECT * INTO r FROM public.emenda_subempenho_rascunhos WHERE subempenho_id=p_subempenho AND tipo=p_tipo FOR UPDATE;
 IF NOT FOUND OR r.versao IS DISTINCT FROM p_versao THEN RAISE EXCEPTION 'Rascunho não salvo ou versão divergente.' USING ERRCODE='40001'; END IF;
 IF p_tipo='aviso_subempenho' THEN
  texto:=regexp_replace(regexp_replace(btrim(r.campos->>'valorAviso'),'^R\$[[:space:]]*',''),'[[:space:]]','','g');
  IF texto ~ '^[0-9]{1,3}(\.[0-9]{3})+(,[0-9]{1,2})?$' THEN
   texto:=replace(replace(texto,'.',''),',','.');
  ELSIF texto ~ '^[0-9]+([,.][0-9]{1,2})?$' THEN texto:=replace(texto,',','.');
  ELSE RAISE EXCEPTION 'Valor efetivo inválido.' USING ERRCODE='23514'; END IF;
  valor:=texto::numeric;
  IF valor<=0 OR valor>99999999999999.99 THEN RAISE EXCEPTION 'Valor efetivo inválido.' USING ERRCODE='23514'; END IF;
 END IF;
 RETURN public.emenda_subempenho_documentar(p_subempenho,p_tipo,r.campos->>'numero',r.campos->>'link',nullif(r.campos->>'data','')::date,valor);
END;
$body$;

-- A confirmação real de envio do aviso de liquidação e a liberação da etapa 3
-- passam a ser uma única transação. Nenhuma evidência é presumida.
CREATE FUNCTION public.emenda_k_confirmar_envio(p_documento uuid,p_numero_sei text,p_link_sei text,p_data date)
RETURNS boolean LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $body$
DECLARE d public.emenda_subempenho_documentos%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT coalesce(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role,'acp'::public.app_role]),false)
 THEN RAISE EXCEPTION 'Sem permissão para confirmar encaminhamento.' USING ERRCODE='42501'; END IF;
 SELECT * INTO d FROM public.emenda_subempenho_documentos WHERE id=p_documento;
 IF NOT FOUND OR d.tipo<>'movimento_liquidacao' THEN RAISE EXCEPTION 'Aviso de liquidação não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM public.emenda_subempenho_encaminhar(p_documento,p_numero_sei,p_link_sei,p_data);
 RETURN public.emenda_subempenho_concluir_etapa(d.subempenho_id,d.tipo);
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_k_rascunho_salvar(uuid,text,integer,jsonb),public.emenda_k_documentar_rascunho(uuid,text,integer),public.emenda_k_confirmar_envio(uuid,text,text,date) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_k_rascunho_salvar(uuid,text,integer,jsonb),public.emenda_k_documentar_rascunho(uuid,text,integer),public.emenda_k_confirmar_envio(uuid,text,text,date) TO authenticated;
-- END K FIXTURE CONTRACTS
NOTIFY pgrst, 'reload schema';
COMMIT;
