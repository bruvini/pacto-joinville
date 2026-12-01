-- L3a: cancelamento formal documentado e retificação por substituição.
-- Sem alteração de registros na instalação. Não cancela atos no SEI/e-Pública.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $$ BEGIN
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_validar()'::regprocedure)) IS DISTINCT FROM 'f76fa95d2bb50cc1b3b78534eb040036'
 OR md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_criar(uuid,uuid,numeric,uuid)'::regprocedure)) IS DISTINCT FROM '487c3f47caec6c38246a41f752710e5b'
 OR to_regprocedure('public.emenda_l2b_pendente(uuid)') IS NULL
 THEN RAISE EXCEPTION 'Contratos B2/L2b divergentes. Interromper implantação.'; END IF;
END $$;
CREATE TABLE public.emenda_subempenho_cancelamentos(
 id uuid PRIMARY KEY,
 emenda_id uuid NOT NULL,
 subempenho_id uuid NOT NULL UNIQUE,
 tipo text NOT NULL CHECK(tipo IN ('cancelamento_formal','substituicao_financeira')),
 motivo text NOT NULL CHECK(length(btrim(motivo)) BETWEEN 10 AND 2000),
 numero_sei text NOT NULL CHECK(length(btrim(numero_sei)) BETWEEN 1 AND 100),
 link_sei text NOT NULL CHECK(link_sei ~* '^https://[^[:space:]]+$' AND length(link_sei)<=2048),
 data_documento date NOT NULL,
 valor_anterior numeric(16,2) NOT NULL CHECK(valor_anterior>0),
 valor_substituto numeric(16,2),
 substituicao_chave uuid,
 snapshot_anterior jsonb NOT NULL,
 registrado_por uuid NOT NULL REFERENCES auth.users(id),
 registrado_em timestamptz NOT NULL DEFAULT now(),
 CHECK((tipo='cancelamento_formal' AND valor_substituto IS NULL AND substituicao_chave IS NULL)
 OR (tipo='substituicao_financeira' AND valor_substituto>0 AND substituicao_chave=id)),
 FOREIGN KEY(subempenho_id,emenda_id) REFERENCES public.emenda_subempenhos(id,emenda_id) ON DELETE RESTRICT,
 FOREIGN KEY(emenda_id,substituicao_chave) REFERENCES public.emenda_subempenhos(emenda_id,chave_idempotencia) ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED
);
ALTER TABLE public.emenda_subempenho_cancelamentos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_subempenho_cancelamentos FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_subempenho_cancelamentos TO authenticated;
CREATE POLICY emenda_l3_leitura ON public.emenda_subempenho_cancelamentos FOR SELECT TO authenticated
 USING(public.has_any_role((SELECT auth.uid()),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));
CREATE TRIGGER guard_emenda_l3_imutavel BEFORE UPDATE OR DELETE ON public.emenda_subempenho_cancelamentos
 FOR EACH ROW EXECUTE FUNCTION public.emenda_sub_evidencia_imutavel();
CREATE TRIGGER audit_emenda_l3 AFTER INSERT ON public.emenda_subempenho_cancelamentos
 FOR EACH ROW EXECUTE FUNCTION public.emenda_auditar_lancamento();
CREATE FUNCTION public.emenda_l3_tem_pagamentos(p_sub uuid) RETURNS boolean LANGUAGE sql STABLE SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.emenda_pagamento_parcelas p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_pagamento_programacoes p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_pagamento_comprovantes p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_pagamento_ajustes p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_pagamento_retificacoes p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_pagamento_conciliacoes p WHERE p.subempenho_id=p_sub)
 OR EXISTS(SELECT 1 FROM public.emenda_blocos_pagamento p WHERE p.subempenho_id=p_sub)
$$;
REVOKE ALL ON FUNCTION public.emenda_l3_tem_pagamentos(uuid) FROM PUBLIC,anon,authenticated;

CREATE FUNCTION public.emenda_l3_validar_cancelamento(a public.emenda_subempenhos,n public.emenda_subempenhos)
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
 OR a.status='cancelado' OR public.emenda_l3_tem_pagamentos(a.id)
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

CREATE OR REPLACE FUNCTION public.emenda_subempenho_validar()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
DECLARE
 lanc public.emenda_lancamentos%ROWTYPE;
 nota public.emenda_solicitacoes%ROWTYPE;
 anulado numeric(16,2);
 outros numeric(16,2);
 reserva numeric(16,2);
BEGIN
 IF TG_OP='DELETE' THEN
  RAISE EXCEPTION 'Subempenhos possuem histórico; utilize cancelamento controlado.'
   USING ERRCODE='23514';
 END IF;
 IF TG_OP='UPDATE' AND NEW.status='cancelado' AND OLD.status<>'cancelado'
 AND EXISTS(SELECT 1 FROM public.emenda_subempenho_cancelamentos c WHERE c.subempenho_id=OLD.id) THEN
  PERFORM public.emenda_l3_validar_cancelamento(OLD,NEW);
  RETURN NEW;
 END IF;
 IF TG_OP='UPDATE' THEN
  IF ROW(NEW.emenda_id,NEW.lancamento_id,NEW.competencia_id,NEW.solicitacao_id,
         NEW.sequencia,NEW.chave_idempotencia,NEW.registrado_por,NEW.registrado_em)
     IS DISTINCT FROM
     ROW(OLD.emenda_id,OLD.lancamento_id,OLD.competencia_id,OLD.solicitacao_id,
         OLD.sequencia,OLD.chave_idempotencia,OLD.registrado_por,OLD.registrado_em)
  THEN RAISE EXCEPTION 'Identidade, NE e competência do subempenho são imutáveis.' USING ERRCODE='23514'; END IF;
  IF OLD.status IN ('cancelado','subempenhado') THEN
   RAISE EXCEPTION 'Subempenho cancelado ou confirmado não admite alteração direta.' USING ERRCODE='23514';
  END IF;
  IF OLD.valor_solicitado IS DISTINCT FROM NEW.valor_solicitado
     AND OLD.status<>'rascunho' THEN
   RAISE EXCEPTION 'Valor solicitado somente pode ser corrigido no rascunho.' USING ERRCODE='23514';
  END IF;
  IF NEW.status<>OLD.status AND NOT (
     (OLD.status='rascunho' AND NEW.status IN ('solicitado','cancelado'))
     OR (OLD.status='solicitado' AND NEW.status='em_liquidacao')
     OR (OLD.status='em_liquidacao' AND NEW.status='subempenhado')
  ) THEN RAISE EXCEPTION 'Transição inválida no subempenho.' USING ERRCODE='23514'; END IF;
 END IF;

 -- Mesma linha de serialização utilizada pelas RPCs financeiras legadas.
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id
  AND situacao IN ('ativa','cadastrada') FOR UPDATE;
 IF NOT FOUND THEN
  RAISE EXCEPTION 'Emenda não está ativa para novos compromissos.' USING ERRCODE='23514';
 END IF;
 SELECT * INTO lanc FROM public.emenda_lancamentos WHERE id=NEW.lancamento_id;
 SELECT * INTO nota FROM public.emenda_solicitacoes WHERE id=NEW.solicitacao_id;
 IF lanc.id IS NULL OR nota.id IS NULL OR lanc.emenda_id<>NEW.emenda_id
  OR lanc.solicitacao_id IS DISTINCT FROM nota.id
  OR nota.emenda_id<>NEW.emenda_id OR lanc.status<>'emitido'
  OR lanc.excluido_em IS NOT NULL OR nota.status<>'emitida' OR nota.valor_ne IS NULL
 THEN RAISE EXCEPTION 'NE ou lançamento indisponível para subempenho.' USING ERRCODE='23514'; END IF;
 IF NOT EXISTS(
  SELECT 1 FROM public.emenda_lancamento_meses m
  WHERE m.lancamento_id=NEW.lancamento_id AND m.competencia_id=NEW.competencia_id
 ) OR EXISTS(
  SELECT 1 FROM public.emenda_encerramentos_sem_execucao x
  WHERE x.lancamento_id=NEW.lancamento_id AND x.competencia_id=NEW.competencia_id
 ) OR EXISTS(
  SELECT 1 FROM public.emenda_conciliacoes_ne x WHERE x.lancamento_id=NEW.lancamento_id
 ) THEN RAISE EXCEPTION 'Competência encerrada ou não vinculada à NE.' USING ERRCODE='23514'; END IF;

 IF NEW.status='cancelado' THEN
  IF TG_OP='INSERT' OR OLD.status<>'rascunho'
   OR EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=NEW.id)
  THEN RAISE EXCEPTION 'Cancelamento simples permitido apenas para rascunho sem documentos.' USING ERRCODE='23514'; END IF;
  RETURN NEW;
 END IF;

 -- Não misturar o Aviso de Movimento do fluxo legado com o novo livro.
 IF EXISTS (SELECT 1 FROM public.emenda_liberacoes lib WHERE lib.lancamento_id=NEW.lancamento_id)
 THEN RAISE EXCEPTION 'Há liberação do modelo anterior: concilie antes de iniciar subempenhos.' USING ERRCODE='23514'; END IF;

 IF NEW.status IN ('solicitado','em_liquidacao','subempenhado') AND NOT EXISTS (
  SELECT 1 FROM public.emenda_subempenho_documentos d
  WHERE d.subempenho_id=NEW.id AND d.tipo='solicitacao_liquidacao'
 ) THEN RAISE EXCEPTION 'Solicitação de Subempenho/Liquidação não documentada.' USING ERRCODE='23514'; END IF;
 IF NEW.status IN ('em_liquidacao','subempenhado') AND NOT EXISTS (
  SELECT 1 FROM public.emenda_subempenho_documentos d
  WHERE d.subempenho_id=NEW.id AND d.tipo='movimento_liquidacao'
 ) THEN RAISE EXCEPTION 'Aviso de Movimento - Empenho em Liquidação não documentado.' USING ERRCODE='23514'; END IF;
 IF NEW.status='subempenhado' AND NOT EXISTS (
  SELECT 1 FROM public.emenda_subempenho_documentos d
  WHERE d.subempenho_id=NEW.id AND d.tipo='aviso_subempenho'
   AND d.valor_documentado=NEW.valor_subempenhado
 ) THEN RAISE EXCEPTION 'Valor e documento do Aviso de Movimento - Subempenho não conferem.' USING ERRCODE='23514'; END IF;

 SELECT coalesce(sum(x.valor),0) INTO anulado
 FROM public.emenda_anulacoes x WHERE x.lancamento_id=NEW.lancamento_id;
 SELECT coalesce(sum(CASE WHEN x.status='subempenhado'
                         THEN x.valor_subempenhado ELSE x.valor_solicitado END),0)
 INTO outros FROM public.emenda_subempenhos x
 WHERE x.lancamento_id=NEW.lancamento_id AND x.id<>NEW.id AND x.status<>'cancelado';
 reserva:=CASE WHEN NEW.status='subempenhado'
  THEN NEW.valor_subempenhado ELSE NEW.valor_solicitado END;
 IF (anulado+outros+reserva)>nota.valor_ne THEN
  RAISE EXCEPTION 'Soma dos compromissos supera a NE líquida de anulações.'
   USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END;
$body$;
REVOKE ALL ON FUNCTION public.emenda_subempenho_validar() FROM PUBLIC,anon,authenticated;

-- Evita qualquer nova evidência ou movimento financeiro vinculado a ato cancelado.
CREATE FUNCTION public.emenda_l3_guard_cancelado() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE sub uuid; em uuid; estado text;
BEGIN
 sub:=(to_jsonb(NEW)->>'subempenho_id')::uuid;
 IF sub IS NULL THEN RETURN NEW; END IF;
 SELECT emenda_id INTO em FROM public.emenda_subempenhos WHERE id=sub;
 IF em IS NULL THEN RAISE EXCEPTION 'Subempenho inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=em FOR UPDATE;
 SELECT status INTO estado FROM public.emenda_subempenhos WHERE id=sub;
 IF estado='cancelado' THEN RAISE EXCEPTION 'Ato cancelado: novas evidências e pagamentos não são permitidos.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l3_guard_cancelado() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_parcelas FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_programacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_comprovantes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_ajustes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_retificacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_pagamento_conciliacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_blocos_pagamento FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_documentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_assinaturas FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_conclusoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_retificacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();
CREATE TRIGGER guard_l3_cancelado BEFORE INSERT OR UPDATE ON public.emenda_subempenho_rascunhos FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_guard_cancelado();

CREATE FUNCTION public.emenda_l3_evento_validar() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
DECLARE a public.emenda_subempenhos%ROWTYPE; n public.emenda_subempenhos%ROWTYPE;
BEGIN
 SELECT * INTO a FROM public.emenda_subempenhos WHERE id=NEW.subempenho_id;
 IF a.status IS DISTINCT FROM 'cancelado' OR a.motivo_cancelamento IS DISTINCT FROM NEW.motivo
 THEN RAISE EXCEPTION 'Evento formal exige cancelamento efetivado na mesma transação.' USING ERRCODE='23514'; END IF;
 IF NEW.tipo='substituicao_financeira' THEN
  SELECT * INTO n FROM public.emenda_subempenhos WHERE emenda_id=NEW.emenda_id AND chave_idempotencia=NEW.substituicao_chave;
  IF n.id IS NULL OR n.id=a.id OR n.lancamento_id<>a.lancamento_id OR n.competencia_id<>a.competencia_id OR n.solicitacao_id<>a.solicitacao_id
  OR n.valor_solicitado<>NEW.valor_substituto OR n.status<>'rascunho'
  THEN RAISE EXCEPTION 'Substituição deve gerar solicitação nova em rascunho com o valor corrigido.' USING ERRCODE='23514'; END IF;
 END IF;
 RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l3_evento_validar() FROM PUBLIC,anon,authenticated;
CREATE CONSTRAINT TRIGGER guard_l3_evento_consistente AFTER INSERT ON public.emenda_subempenho_cancelamentos DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION public.emenda_l3_evento_validar();

CREATE FUNCTION public.emenda_l3_cancelar_formal(p_subempenho uuid,p_motivo text,p_numero text,p_link text,p_data date,p_valor_substituto numeric,p_confirmado boolean,p_chave uuid)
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
  AND c.data_documento=p_data AND c.valor_substituto IS NOT DISTINCT FROM p_valor_substituto THEN RETURN c.id; END IF;
  RAISE EXCEPTION 'Chave idempotente usada com dados diferentes.' USING ERRCODE='23514';
 END IF;
 IF s.status='cancelado' OR (s.status='rascunho' AND NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=s.id))
 THEN RAISE EXCEPTION 'Ato cancelado ou rascunho sem documento; use cancelamento simples para rascunho.' USING ERRCODE='23514'; END IF;
 IF public.emenda_l3_tem_pagamentos(s.id) THEN RAISE EXCEPTION 'Existe histórico de parcelas/pagamentos. Cancelamento financeiro com histórico exige procedimento específico.' USING ERRCODE='23514'; END IF;
 IF p_valor_substituto IS NOT NULL AND EXISTS(SELECT 1 FROM public.emenda_subempenhos x WHERE x.emenda_id=s.emenda_id AND x.chave_idempotencia=p_chave)
 THEN RAISE EXCEPTION 'Chave da substituição já utilizada.' USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_subempenho_cancelamentos(id,emenda_id,subempenho_id,tipo,motivo,numero_sei,link_sei,data_documento,valor_anterior,valor_substituto,substituicao_chave,snapshot_anterior,registrado_por)
 VALUES(p_chave,s.emenda_id,s.id,CASE WHEN p_valor_substituto IS NULL THEN 'cancelamento_formal' ELSE 'substituicao_financeira' END,btrim(p_motivo),btrim(p_numero),btrim(p_link),p_data,
 CASE WHEN s.status='subempenhado' THEN s.valor_subempenhado ELSE s.valor_solicitado END,p_valor_substituto,CASE WHEN p_valor_substituto IS NULL THEN NULL ELSE p_chave END,
 jsonb_build_object('subempenho',to_jsonb(s),'documentos',(SELECT coalesce(jsonb_agg(to_jsonb(d) ORDER BY d.id),'[]'::jsonb) FROM public.emenda_subempenho_documentos d WHERE d.subempenho_id=s.id),
 'conclusoes',(SELECT coalesce(jsonb_agg(to_jsonb(d) ORDER BY d.id),'[]'::jsonb) FROM public.emenda_subempenho_conclusoes d WHERE d.subempenho_id=s.id)),ator);
 UPDATE public.emenda_subempenhos SET status='cancelado',valor_subempenhado=NULL,motivo_cancelamento=btrim(p_motivo),atualizado_em=now() WHERE id=s.id;
 IF p_valor_substituto IS NOT NULL THEN
  novo:=public.emenda_subempenho_criar(s.lancamento_id,s.competencia_id,p_valor_substituto,p_chave);
 END IF;
 RETURN p_chave;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l3_cancelar_formal(uuid,text,text,text,date,numeric,boolean,uuid) TO authenticated;
CREATE VIEW public.emenda_l3_cancelamentos_painel WITH (security_invoker=true) AS
 SELECT c.*,n.id AS substituto_id,n.sequencia AS substituto_sequencia
 FROM public.emenda_subempenho_cancelamentos c LEFT JOIN public.emenda_subempenhos n ON n.emenda_id=c.emenda_id AND n.chave_idempotencia=c.substituicao_chave;
REVOKE ALL ON public.emenda_l3_cancelamentos_painel FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_l3_cancelamentos_painel TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
