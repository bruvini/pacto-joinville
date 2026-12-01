DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
ALTER TABLE public.emendas ADD COLUMN situacao text DEFAULT 'ativa';
ALTER TABLE public.emenda_subempenhos ALTER COLUMN id SET DEFAULT gen_random_uuid(), ALTER COLUMN status SET DEFAULT 'rascunho',
 ADD COLUMN competencia_id uuid DEFAULT '40000000-0000-0000-0000-000000000001',
 ADD COLUMN sequencia integer,ADD COLUMN chave_idempotencia uuid DEFAULT gen_random_uuid(),
 ADD COLUMN valor_solicitado numeric(16,2) DEFAULT 100,
 ADD COLUMN motivo_cancelamento text,ADD COLUMN registrado_por uuid DEFAULT '00000000-0000-0000-0000-000000000001',
 ADD COLUMN registrado_em timestamptz DEFAULT now(),ADD UNIQUE(emenda_id,chave_idempotencia);
UPDATE public.emenda_subempenhos SET sequencia=CASE WHEN id='20000000-0000-0000-0000-000000000003' THEN 2 ELSE 1 END;
ALTER TABLE public.emenda_solicitacoes ADD COLUMN status text DEFAULT 'emitida',ADD COLUMN valor_ne numeric(16,2) DEFAULT 300;
ALTER TABLE public.emenda_lancamentos ADD COLUMN solicitacao_id uuid,ADD COLUMN status text DEFAULT 'emitido',ADD COLUMN excluido_em timestamptz;
UPDATE public.emenda_lancamentos SET solicitacao_id=id;
ALTER TABLE public.emenda_lancamento_meses ADD COLUMN competencia_id uuid DEFAULT '40000000-0000-0000-0000-000000000001';
INSERT INTO public.emenda_lancamento_meses(emenda_id,lancamento_id) SELECT emenda_id,id FROM public.emenda_lancamentos;
ALTER TABLE public.emenda_encerramentos_sem_execucao ADD COLUMN competencia_id uuid;
ALTER TABLE public.emenda_ne_competencias ADD COLUMN solicitacao_id uuid,ADD COLUMN competencia_id uuid,ADD COLUMN valor_alocado numeric(16,2),ADD COLUMN status text DEFAULT 'ativa';
ALTER TABLE public.emenda_blocos_pagamento ADD COLUMN subempenho_id uuid;
CREATE FUNCTION public.emenda_subempenho_validar()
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
CREATE FUNCTION public.emenda_subempenho_criar(
 p_lancamento uuid,p_competencia uuid,p_valor_solicitado numeric,p_chave uuid
) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
DECLARE ator uuid:=auth.uid(); lanc public.emenda_lancamentos%ROWTYPE;
 atual public.emenda_subempenhos%ROWTYPE; seq integer; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
  ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para registrar subempenhos.' USING ERRCODE='42501'; END IF;
 IF p_chave IS NULL OR p_valor_solicitado IS NULL OR p_valor_solicitado<=0
   OR p_valor_solicitado<>round(p_valor_solicitado,2)
 THEN RAISE EXCEPTION 'Informe valor solicitado positivo em centavos e chave idempotente.' USING ERRCODE='23514'; END IF;
 SELECT * INTO lanc FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento não localizado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=lanc.emenda_id FOR UPDATE;
 SELECT * INTO lanc FROM public.emenda_lancamentos WHERE id=p_lancamento FOR UPDATE;
 SELECT * INTO atual FROM public.emenda_subempenhos
 WHERE emenda_id=lanc.emenda_id AND chave_idempotencia=p_chave;
 IF FOUND THEN
  IF atual.lancamento_id=p_lancamento AND atual.competencia_id=p_competencia
   AND atual.valor_solicitado=p_valor_solicitado
  THEN RETURN atual.id; END IF;
  RAISE EXCEPTION 'Chave idempotente já utilizada com outros dados.' USING ERRCODE='23514';
 END IF;
 IF lanc.status<>'emitido' OR lanc.solicitacao_id IS NULL THEN
  RAISE EXCEPTION 'A Nota de Empenho precisa estar emitida.' USING ERRCODE='23514'; END IF;
 SELECT coalesce(max(sequencia),0)+1 INTO seq
 FROM public.emenda_subempenhos WHERE lancamento_id=p_lancamento AND competencia_id=p_competencia;
 INSERT INTO public.emenda_subempenhos
 (emenda_id,lancamento_id,competencia_id,solicitacao_id,sequencia,
  chave_idempotencia,valor_solicitado,registrado_por)
 VALUES(lanc.emenda_id,p_lancamento,p_competencia,lanc.solicitacao_id,seq,
  p_chave,p_valor_solicitado,ator)
 RETURNING id INTO novo;
 RETURN novo;
END;
$body$;


CREATE OR REPLACE FUNCTION public.emenda_c_guard_subempenho_distribuicao()
RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $body$
DECLARE teto numeric; comprometido numeric; valor_novo numeric; demais numeric; liquida numeric;
BEGIN
 IF NEW.status='cancelado' THEN RETURN NEW; END IF;
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 SELECT s.valor_ne-coalesce((SELECT sum(a.valor) FROM public.emenda_anulacoes a
   WHERE a.lancamento_id=NEW.lancamento_id),0) INTO liquida
 FROM public.emenda_solicitacoes s JOIN public.emenda_lancamentos l ON l.solicitacao_id=s.id
 WHERE l.id=NEW.lancamento_id AND s.id=NEW.solicitacao_id AND s.emenda_id=NEW.emenda_id;
 SELECT valor_alocado INTO teto FROM public.emenda_ne_competencias
 WHERE solicitacao_id=NEW.solicitacao_id AND lancamento_id=NEW.lancamento_id
 AND competencia_id=NEW.competencia_id AND status='ativa';
 SELECT coalesce(sum(CASE WHEN x.status='subempenhado'
  THEN x.valor_subempenhado ELSE x.valor_solicitado END),0) INTO comprometido
 FROM public.emenda_subempenhos x WHERE x.lancamento_id=NEW.lancamento_id
 AND x.competencia_id=NEW.competencia_id AND x.id<>NEW.id AND x.status<>'cancelado';
 valor_novo:=CASE WHEN NEW.status='subempenhado' THEN NEW.valor_subempenhado ELSE NEW.valor_solicitado END;
 IF teto IS NOT NULL AND comprometido+valor_novo>teto THEN
  RAISE EXCEPTION 'Valor supera a reserva ativa desta competência. Revise o limite facultativo.'
   USING ERRCODE='23514'; END IF;
 SELECT coalesce(sum(greatest(r,c)),0)
 INTO demais
 FROM (
  SELECT movimentos.competencia_id,sum(movimentos.reservado) AS r,sum(movimentos.comprometido) AS c
  FROM (
   SELECT x.competencia_id,x.valor_alocado AS reservado,0::numeric AS comprometido
   FROM public.emenda_ne_competencias x
   WHERE x.lancamento_id=NEW.lancamento_id AND x.status='ativa'
   UNION ALL
   SELECT x.competencia_id,0::numeric,CASE WHEN x.status='subempenhado'
    THEN x.valor_subempenhado ELSE x.valor_solicitado END
   FROM public.emenda_subempenhos x
   WHERE x.lancamento_id=NEW.lancamento_id AND x.status<>'cancelado'
  ) movimentos
  WHERE movimentos.competencia_id<>NEW.competencia_id
  GROUP BY movimentos.competencia_id
 ) protecao;
 IF liquida IS NULL OR valor_novo IS NULL OR
    demais+greatest(coalesce(teto,0),comprometido+valor_novo)>liquida THEN
  RAISE EXCEPTION 'Saldo insuficiente na NE após proteger reservas e compromissos de todas as competências.'
   USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$body$;


CREATE TRIGGER guard_emenda_subempenhos BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_subempenhos FOR EACH ROW EXECUTE FUNCTION public.emenda_subempenho_validar();
CREATE TRIGGER guard_emenda_c_subempenho_distribuicao BEFORE INSERT OR UPDATE ON public.emenda_subempenhos FOR EACH ROW EXECUTE FUNCTION public.emenda_c_guard_subempenho_distribuicao();
CREATE VIEW public.emenda_f_ne_painel AS SELECT s.id AS lancamento_id,s.valor_ne-coalesce((SELECT sum(CASE WHEN x.status='subempenhado' THEN x.valor_subempenhado ELSE x.valor_solicitado END) FROM public.emenda_subempenhos x WHERE x.solicitacao_id=s.id AND x.status<>'cancelado'),0) AS saldo_disponivel_anular FROM public.emenda_solicitacoes s;
