-- Piso P3 consolidada — autorização documental de saldo anterior e reserva no livro AFC único.
-- Requer P1a/P1b/P3a. Nenhum DML sobre registros existentes durante instalação.
-- A reserva NÃO libera atos financeiros. P4 integra consumo e execução.
BEGIN;
ALTER TABLE public.piso_afc_conciliacoes ADD COLUMN IF NOT EXISTS autorizacao_saldo_anterior jsonb;
-- Não criar uma identidade paralela quando uma conta legada ainda precisa ser conciliada.
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM public.piso_afc_contas_fms WHERE identificacao !~ '^[0-9]{3}/(0|[1-9][0-9]{0,7})/(0|[1-9][0-9]{0,19})-[0-9X]$') THEN
   RAISE EXCEPTION 'Existem contas AFC fora do formato canônico. Concilie as identidades antes da instalação, sem duplicar contas.';
 END IF;
END $$;

-- A conta tem identidade canônica; não criar aliases para o mesmo recurso.
-- Registros anteriores são preservados. Contas legadas fora do formato não são elegíveis para autorização excepcional.
CREATE OR REPLACE FUNCTION public.piso_p3_identidade_conta()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
 IF TG_OP='UPDATE' AND (NEW.id IS DISTINCT FROM OLD.id OR NEW.identificacao IS DISTINCT FROM OLD.identificacao) THEN
   RAISE EXCEPTION 'Identidade bancária imutável; não duplique a conta.' USING ERRCODE='23514';
 END IF;
 IF TG_OP='INSERT' AND NEW.identificacao !~ '^[0-9]{3}/(0|[1-9][0-9]{0,7})/(0|[1-9][0-9]{0,19})-[0-9X]$' THEN
   RAISE EXCEPTION 'Identifique a conta como banco/agência/conta-dígito, sem zeros de preenchimento na agência e conta.' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_identidade_conta() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p3_identidade_conta ON public.piso_afc_contas_fms;
CREATE TRIGGER trg_piso_p3_identidade_conta BEFORE INSERT OR UPDATE ON public.piso_afc_contas_fms FOR EACH ROW EXECUTE FUNCTION public.piso_p3_identidade_conta();

-- Guardas de autorização no mesmo livro. A RPC não recebe autoria, saldo, reserva ou estado arbitrário.
CREATE OR REPLACE FUNCTION public.piso_p3_autorizar_saldo(p_competencia uuid,p_manifestacao_em timestamptz,p_decisao_anterior text,p_distribuicao jsonb,p_confirmo boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE;
 r public.piso_afc_conciliacoes%ROWTYPE; m jsonb; pdf public.piso_arquivos%ROWTYPE;
 prop numeric; devido numeric; outras numeric; livre numeric; reserva numeric; total numeric:=0;
 q integer; pend integer; i record; v numeric; linhas jsonb:='{}'; foto jsonb; decisao jsonb;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_role(auth.uid(),'aco'::public.app_role) THEN RAISE EXCEPTION 'Autorização de cobertura exclusiva da ACO.' USING ERRCODE='42501'; END IF;
 IF p_confirmo IS DISTINCT FROM true OR current_setting('transaction_isolation')<>'read committed' THEN RAISE EXCEPTION 'Confirme a decisão formal em transação READ COMMITTED.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=p_competencia FOR UPDATE;
 IF NOT FOUND OR c.status='encerrada' OR c.tipo_parcela<>'mensal' OR c.portaria_conferencia->>'situacao' IS DISTINCT FROM 'nao_relacionado'
    OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true'
    OR c.etapas_concluidas->>'1' IS DISTINCT FROM 'true' OR c.etapas_concluidas->>'2' IS DISTINCT FROM 'true'
    OR COALESCE(c.etapas_reconferir,'{}'::integer[]) && ARRAY[1,2]
    OR c.valor_homologado IS NOT NULL OR c.desconto_saldo IS NOT NULL OR c.acerto_contas IS NOT NULL OR c.valor_transferido IS NOT NULL
    OR c.valor_apurado_investsus IS NULL OR c.valor_apurado_investsus<=0 OR COALESCE(c.credito_fms_valor,0)<>0 THEN
   RAISE EXCEPTION 'Reconcilie a apuração, a publicação vigente e os créditos antes de autorizar saldo anterior.' USING ERRCODE='23514';
 END IF;
 SELECT * INTO pdf FROM public.piso_arquivos p WHERE p.competencia_id=c.id AND p.categoria='portaria_gm' AND p.sha256 ~* '^[a-f0-9]{64}$' ORDER BY p.enviado_em DESC NULLS LAST,p.id DESC LIMIT 1;
 IF NOT FOUND OR c.portaria_conferencia->>'arquivo_id' IS DISTINCT FROM pdf.id::text OR c.portaria_conferencia->>'sha256' IS DISTINCT FROM pdf.sha256
    OR c.portaria_conferencia->'publicacao' IS DISTINCT FROM public.piso_p1b_publicacao(c) THEN RAISE EXCEPTION 'PDF vigente não conferido.' USING ERRCODE='23514'; END IF;
 m:=c.manifestacao_financeira_afc;
 IF m->>'situacao' IS DISTINCT FROM 'saldo_em_avaliacao' OR (m->>'registrado_em')::timestamptz IS DISTINCT FROM p_manifestacao_em OR p_manifestacao_em IS NULL
    OR m->'conferencia_federal' IS DISTINCT FROM c.portaria_conferencia
    OR m->>'registrado_por' IS NULL OR m->>'numero_sei' IS NULL OR m->>'link_sei' IS NULL
    OR NULLIF(btrim(m->>'fundamentacao'),'') IS NULL OR NULLIF(btrim(m->>'referencia_orcamentaria'),'') IS NULL THEN
   RAISE EXCEPTION 'Registre uma manifestação financeira atual e completa.' USING ERRCODE='23514';
 END IF;
 prop:=(m->>'valor_proposto')::numeric;
 IF prop IS NULL OR prop<=0 OR prop>c.valor_apurado_investsus THEN RAISE EXCEPTION 'Valor proposto inválido.' USING ERRCODE='23514'; END IF;
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=c.id FOR UPDATE;
 IF r.autorizacao_saldo_anterior->>'id' IS DISTINCT FROM p_decisao_anterior THEN RAISE EXCEPTION 'Decisão alterada; recarregue antes de confirmar.' USING ERRCODE='40001'; END IF;
 IF r.autorizacao_saldo_anterior IS NOT NULL AND r.situacao='confirmada' THEN RAISE EXCEPTION 'Reabra a autorização vigente antes de nova decisão.' USING ERRCODE='23514'; END IF;
 IF COALESCE(r.valor_reservado,0)>0 AND (r.autorizacao_saldo_anterior IS NULL OR r.conta_id::text IS DISTINCT FROM m->>'conta_id') THEN
    RAISE EXCEPTION 'Reserva anterior exige conciliação formal; não transfira a cobertura entre contas.' USING ERRCODE='23514';
 END IF;
 -- Mesmo lock utilizado pela conciliação regular. A soma é refeita DEPOIS do lock.
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id::text=m->>'conta_id' FOR UPDATE;
 IF NOT FOUND OR a.identificacao !~ '^[0-9]{3}/(0|[1-9][0-9]{0,7})/(0|[1-9][0-9]{0,19})-[0-9X]$'
    OR a.saldo_bancario IS NULL OR a.compromissos_preexistentes IS NULL OR a.data_saldo IS NULL OR a.data_saldo>current_date
    OR NULLIF(btrim(a.documento_sei),'') IS NULL OR COALESCE(a.documento_link,'') !~ '^https://' THEN
    RAISE EXCEPTION 'Conta AFC com extrato e identificação canônica obrigatórios.' USING ERRCODE='23514';
 END IF;
 IF m->'extrato'->>'conta_id' IS DISTINCT FROM a.id::text
   OR m->'extrato'->>'identificacao' IS DISTINCT FROM a.identificacao
   OR (m->'extrato'->>'data_saldo')::date IS DISTINCT FROM a.data_saldo
   OR (m->'extrato'->>'saldo_bancario')::numeric IS DISTINCT FROM a.saldo_bancario
   OR (m->'extrato'->>'compromissos_preexistentes')::numeric IS DISTINCT FROM a.compromissos_preexistentes
   OR m->'extrato'->>'documento_sei' IS DISTINCT FROM a.documento_sei
   OR m->'extrato'->>'documento_link' IS DISTINCT FROM a.documento_link THEN RAISE EXCEPTION 'Extrato alterado; registre nova manifestação.' USING ERRCODE='23514'; END IF;
 SELECT COALESCE(sum(valor_devido),0),count(*),count(*) FILTER(WHERE valor_devido IS NULL OR valor_devido<0) INTO devido,q,pend
 FROM public.piso_participantes WHERE competencia_id=c.id AND NOT sem_elegiveis;
 IF q=0 OR pend>0 OR devido IS DISTINCT FROM c.valor_apurado_investsus THEN RAISE EXCEPTION 'Distribuição institucional não conciliada ao InvestSUS.' USING ERRCODE='23514'; END IF;
 IF p_distribuicao IS NULL OR jsonb_typeof(p_distribuicao)<>'object' OR (SELECT count(*) FROM jsonb_object_keys(p_distribuicao))<>q THEN RAISE EXCEPTION 'Informe o valor autorizado individual de cada instituição elegível, inclusive zero.' USING ERRCODE='23514'; END IF;
 FOR i IN SELECT id,valor_devido FROM public.piso_participantes WHERE competencia_id=c.id AND NOT sem_elegiveis ORDER BY id LOOP
   IF COALESCE(p_distribuicao->>i.id::text,'') !~ '^[0-9]{1,14}(\.[0-9]{1,2})?$' THEN RAISE EXCEPTION 'Distribuição individual inválida.' USING ERRCODE='23514'; END IF;
   v:=(p_distribuicao->>i.id::text)::numeric;
   IF v>i.valor_devido THEN RAISE EXCEPTION 'Valor individual acima do devido.' USING ERRCODE='23514'; END IF;
   total:=total+v; linhas:=linhas||jsonb_build_object(i.id::text,jsonb_build_object('devido',i.valor_devido,'autorizado',v));
 END LOOP;
 IF total IS DISTINCT FROM prop THEN RAISE EXCEPTION 'Soma da distribuição deve corresponder ao valor proposto.' USING ERRCODE='23514'; END IF;
 SELECT COALESCE(sum(valor_reservado),0) INTO outras FROM public.piso_afc_conciliacoes WHERE conta_id=a.id AND competencia_id<>c.id AND situacao IN ('confirmada','reconferir');
 livre:=a.saldo_bancario-a.compromissos_preexistentes-outras;
 -- Reconferência ou redução da decisão não liberam saldo já comprometido.
 reserva:=greatest(total,COALESCE(r.valor_reservado,0));
 IF reserva>livre THEN RAISE EXCEPTION 'Disponibilidade insuficiente após reservas concorrentes.' USING ERRCODE='23514'; END IF;
 foto:=jsonb_build_object('conta_id',a.id,'identificacao',a.identificacao,'data_saldo',a.data_saldo,'saldo_bancario',a.saldo_bancario,'compromissos_preexistentes',a.compromissos_preexistentes,'documento_sei',a.documento_sei,'documento_link',a.documento_link,'outras_reservas',outras,'disponibilidade',livre);
 decisao:=jsonb_build_object('id',gen_random_uuid(),'autorizado_por',auth.uid(),'autorizado_em',now(),'valor_autorizado',total,'valor_reservado',reserva,'saldo_nao_coberto',devido-total,'distribuicao',linhas,'extrato',foto,'manifestacao',m,'conferencia_federal',c.portaria_conferencia,'apurado',c.valor_apurado_investsus,'origem','saldo_anterior','autoriza_execucao',false);
 INSERT INTO public.piso_afc_conciliacoes(competencia_id,conta_id,situacao,valor_reservado,justificativa,autorizacao_saldo_anterior)
 VALUES(c.id,a.id,'confirmada',reserva,m->>'justificativa',decisao)
 ON CONFLICT(competencia_id) DO UPDATE SET conta_id=excluded.conta_id,situacao=excluded.situacao,valor_reservado=excluded.valor_reservado,justificativa=excluded.justificativa,autorizacao_saldo_anterior=excluded.autorizacao_saldo_anterior;
 RETURN decisao;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_autorizar_saldo(uuid,timestamptz,text,jsonb,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p3_autorizar_saldo(uuid,timestamptz,text,jsonb,boolean) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p3_reconferir_saldo(p_competencia uuid,p_decisao text,p_justificativa text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_role(auth.uid(),'aco'::public.app_role) THEN RAISE EXCEPTION 'Reconferência financeira restrita à ACO.' USING ERRCODE='42501'; END IF;
 IF COALESCE(length(btrim(p_justificativa)),0)<20 OR p_decisao IS NULL THEN RAISE EXCEPTION 'Justifique a reconferência.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=p_competencia FOR UPDATE;
 IF NOT FOUND OR c.status='encerrada' OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Competência excepcional indisponível.' USING ERRCODE='23514'; END IF;
 UPDATE public.piso_afc_conciliacoes SET situacao='reconferir',justificativa=btrim(p_justificativa)
 WHERE competencia_id=c.id AND autorizacao_saldo_anterior->>'id'=p_decisao AND situacao='confirmada';
 IF NOT FOUND THEN RAISE EXCEPTION 'Decisão não vigente; recarregue.' USING ERRCODE='40001'; END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_reconferir_saldo(uuid,text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p3_reconferir_saldo(uuid,text,text) TO authenticated;

-- A política RLS do livro continua ACP/Admin para conciliações ordinárias.
-- A escrita excepcional é exclusivamente pelas RPCs ou reconferência automática.
CREATE OR REPLACE FUNCTION public.piso_p3_guardar_livro()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE cid uuid; excepcional boolean; dono name;
BEGIN
 IF TG_OP='UPDATE' AND (NEW.competencia_id IS DISTINCT FROM OLD.competencia_id OR NEW.id IS DISTINCT FROM OLD.id) THEN RAISE EXCEPTION 'Não mova conciliações entre competências.' USING ERRCODE='23514'; END IF;
 cid:=CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END;
 SELECT c.portaria_conferencia->>'bloqueio_financeiro'='true' INTO excepcional FROM public.piso_competencias c WHERE c.id=cid FOR NO KEY UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Competência AFC indisponível.' USING ERRCODE='23514'; END IF;
 IF excepcional IS TRUE OR (TG_OP<>'INSERT' AND OLD.autorizacao_saldo_anterior IS NOT NULL) OR (TG_OP<>'DELETE' AND NEW.autorizacao_saldo_anterior IS NOT NULL) THEN
   SELECT pg_get_userbyid(p.proowner) INTO dono FROM pg_proc p WHERE p.oid='public.piso_p3_autorizar_saldo(uuid,timestamptz,text,jsonb,boolean)'::regprocedure;
   IF TG_OP='DELETE' OR current_user<>dono OR excepcional IS NOT TRUE OR NEW.autorizacao_saldo_anterior IS NULL THEN RAISE EXCEPTION 'Livro excepcional protegido; utilize as decisões financeiras da ACO.' USING ERRCODE='42501'; END IF;
   IF NEW.situacao='confirmada' AND NOT public.has_role(auth.uid(),'aco'::public.app_role) THEN RAISE EXCEPTION 'Somente ACO autoriza cobertura.' USING ERRCODE='42501'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_guardar_livro() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_afc_conciliacoes;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_afc_conciliacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p3_guardar_livro();
CREATE OR REPLACE FUNCTION public.piso_afc_validar_conciliacao()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  v_comp public.piso_competencias%ROWTYPE;
  v_conta public.piso_afc_contas_fms%ROWTYPE;
  v_outras numeric(16,2);
  v_devido numeric(16,2);
BEGIN

  -- A autorização excepcional usa o mesmo livro, mas não exige homologação/crédito fictícios.
  -- A RPC e a guarda invoker controlam integralmente a escrita desta modalidade.
  IF NEW.autorizacao_saldo_anterior IS NOT NULL THEN
    SELECT * INTO v_comp FROM public.piso_competencias WHERE id=NEW.competencia_id FOR UPDATE;
    IF NOT FOUND OR v_comp.status='encerrada' OR v_comp.tipo_parcela='decimo_terceiro'
       OR v_comp.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN
       RAISE EXCEPTION 'Autorização excepcional fora do escopo.' USING ERRCODE='23514';
    END IF;
    IF TG_OP='UPDATE' AND OLD.autorizacao_saldo_anterior IS NOT NULL AND NEW.situacao='reconferir' THEN
      IF NEW.conta_id IS DISTINCT FROM OLD.conta_id OR NEW.competencia_id IS DISTINCT FROM OLD.competencia_id
        OR NEW.autorizacao_saldo_anterior IS DISTINCT FROM OLD.autorizacao_saldo_anterior THEN
        RAISE EXCEPTION 'Reconferência não pode alterar a cobertura anterior.' USING ERRCODE='23514';
      END IF;
      NEW.valor_reservado:=OLD.valor_reservado;
      NEW.confirmada_em:=NULL; NEW.confirmada_por:=NULL;
    ELSIF NEW.situacao='confirmada' AND public.has_role(auth.uid(),'aco'::public.app_role) THEN
      IF NEW.valor_reservado<=0 OR NEW.conta_id IS NULL
        OR NEW.autorizacao_saldo_anterior->>'autoriza_execucao' IS DISTINCT FROM 'false' THEN
        RAISE EXCEPTION 'Reserva excepcional inválida.' USING ERRCODE='23514';
      END IF;
      NEW.confirmada_por:=auth.uid(); NEW.confirmada_em:=now();
    ELSE RAISE EXCEPTION 'Utilize a decisão financeira excepcional da ACO.' USING ERRCODE='42501';
    END IF;
    NEW.atualizado_por:=auth.uid(); NEW.updated_at:=now();
    RETURN NEW;
  END IF;
  IF TG_OP='UPDATE' AND OLD.autorizacao_saldo_anterior IS NOT NULL THEN
    RAISE EXCEPTION 'Histórico de autorização excepcional protegido.' USING ERRCODE='23514';
  END IF;
  IF auth.uid() IS NOT NULL AND
     NOT public.has_any_role(auth.uid(), ARRAY['admin','acp']::public.app_role[])
     AND NOT (TG_OP='UPDATE' AND OLD.situacao='confirmada'
       AND NEW.situacao='reconferir'
       AND NEW.justificativa='Reconferência automática por alteração de evidência financeira.') THEN
    RAISE EXCEPTION 'Somente ACP e administradores podem alterar conciliações da AFC.'
      USING ERRCODE='42501';
  END IF;

  SELECT * INTO v_comp FROM public.piso_competencias WHERE id=NEW.competencia_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Competência não encontrada.'; END IF;
  IF v_comp.status='encerrada' THEN
    RAISE EXCEPTION 'Competência encerrada. Reabra formalmente antes de alterar a conciliação.';
  END IF;
  IF v_comp.tipo_parcela='decimo_terceiro' THEN
    RAISE EXCEPTION 'A 13ª parcela exige conciliação específica; não utilizar a conciliação mensal.';
  END IF;
  IF TG_OP='UPDATE' AND OLD.situacao IN ('confirmada','excecao_autorizada')
     AND (NEW.situacao IS DISTINCT FROM OLD.situacao OR NEW.conta_id IS DISTINCT FROM OLD.conta_id)
     AND length(btrim(COALESCE(NEW.justificativa,''))) < 20 THEN
    RAISE EXCEPTION 'Revisão de conciliação confirmada exige justificativa com pelo menos 20 caracteres.';
  END IF;

  IF NEW.situacao='confirmada' THEN
    IF current_setting('transaction_isolation')<>'read committed' THEN RAISE EXCEPTION 'Concilie em READ COMMITTED.' USING ERRCODE='25000'; END IF;
    IF NEW.conta_id IS NULL THEN RAISE EXCEPTION 'Informe a conta vinculada ao FMS.'; END IF;
    SELECT * INTO v_conta FROM public.piso_afc_contas_fms WHERE id=NEW.conta_id FOR UPDATE;
    IF NOT FOUND OR v_conta.saldo_bancario IS NULL
      OR v_conta.compromissos_preexistentes IS NULL OR v_conta.data_saldo IS NULL
      OR nullif(btrim(v_conta.documento_sei),'') IS NULL
      OR coalesce(v_conta.documento_link,'') !~* '^https://'
    THEN RAISE EXCEPTION 'Extrato, data, saldo, compromissos anteriores e evidência SEI são obrigatórios.'; END IF;
    IF v_comp.credito_fms_valor IS NULL OR v_comp.credito_fms_data IS NULL
      OR nullif(btrim(v_comp.credito_fms_referencia),'') IS NULL
      OR coalesce(v_comp.credito_fms_link,'') !~* '^https://'
    THEN RAISE EXCEPTION 'Registre o crédito efetivo do FMS, inclusive evidência documental, na Etapa 4.'; END IF;
    IF v_conta.data_saldo < v_comp.credito_fms_data THEN
      RAISE EXCEPTION 'O extrato da disponibilidade deve ser posterior ou igual ao registro do crédito do FMS.';
    END IF;
    IF v_comp.valor_homologado IS NULL OR v_comp.valor_transferido IS NULL THEN
      RAISE EXCEPTION 'Não é possível confirmar disponibilidade sem homologação federal.';
    END IF;
    IF v_comp.valor_transferido IS NOT NULL AND
      abs(v_comp.credito_fms_valor - v_comp.valor_transferido) > 0.02 AND
      length(btrim(coalesce(v_comp.justificativa_credito,''))) < 20 THEN
      RAISE EXCEPTION 'Crédito divergente do previsto exige justificativa documental detalhada.';
    END IF;
    SELECT round(coalesce(sum(p.valor_devido),0),2) INTO v_devido
      FROM public.piso_participantes p
      WHERE p.competencia_id=NEW.competencia_id AND NOT p.sem_elegiveis;
    IF abs(v_devido - v_comp.valor_homologado) > 0.02 THEN
      RAISE EXCEPTION 'Soma institucional não confere com o valor homologado.';
    END IF;
    SELECT coalesce(sum(valor_reservado),0) INTO v_outras FROM public.piso_afc_conciliacoes
      WHERE conta_id=NEW.conta_id AND competencia_id<>NEW.competencia_id
        AND situacao IN ('confirmada','reconferir');
    IF v_devido > v_conta.saldo_bancario - v_conta.compromissos_preexistentes - v_outras + 0.009 THEN
      RAISE EXCEPTION 'Disponibilidade insuficiente: esta conta já possui compromissos ou reservas de outras competências.';
    END IF;
    NEW.valor_reservado:=v_devido;
    NEW.confirmada_em:=now();
    NEW.confirmada_por:=auth.uid();
  ELSIF NEW.situacao='excecao_autorizada' THEN
    IF NOT public.has_role(auth.uid(),'admin'::public.app_role) THEN
      RAISE EXCEPTION 'Somente administrador registra decisão institucional excepcional.';
    END IF;
    IF length(btrim(coalesce(NEW.justificativa,'')))<20
      OR nullif(btrim(coalesce(NEW.autorizacao_excecao_sei,'')),'') IS NULL
      OR coalesce(NEW.autorizacao_excecao_link,'') !~* '^https://'
      OR nullif(btrim(coalesce(NEW.responsavel_excecao,'')),'') IS NULL
    THEN RAISE EXCEPTION 'Exceção exige autorização institucional, responsável, SEI e justificativa formal.'; END IF;
    NEW.valor_reservado:=0;
    NEW.confirmada_em:=now();
    NEW.confirmada_por:=auth.uid();
  ELSIF NEW.situacao='reconferir' AND TG_OP='UPDATE' THEN
    -- Reserva já alocada permanece indisponível até revisão explícita.
    NEW.valor_reservado:=OLD.valor_reservado;
    NEW.confirmada_em:=null;
    NEW.confirmada_por:=null;
  ELSE
    NEW.valor_reservado:=0;
    NEW.confirmada_em:=null;
    NEW.confirmada_por:=null;
  END IF;
  NEW.atualizado_por:=auth.uid();
  NEW.updated_at:=now();
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_afc_validar_conciliacao() FROM PUBLIC, anon, authenticated;


-- Corrige o contrato instalado: a tabela de contas não possui competencia_id.
CREATE OR REPLACE FUNCTION public.piso_afc_auditar()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE v_nome text; cid uuid;
BEGIN
  SELECT nome INTO v_nome FROM public.profiles WHERE id=auth.uid();
  IF TG_TABLE_NAME='piso_afc_conciliacoes' THEN cid:=(to_jsonb(NEW)->>'competencia_id')::uuid; END IF;
  INSERT INTO public.historico_logs(piso_competencia_id,usuario_id,usuario_nome,acao,detalhes)
  VALUES(cid,auth.uid(),coalesce(v_nome,'Sistema'),'Piso · AFC FMS '||lower(TG_OP)||' · '||TG_TABLE_NAME,
    jsonb_build_object('anterior',CASE WHEN TG_OP='UPDATE' THEN to_jsonb(OLD) ELSE NULL END,'posterior',to_jsonb(NEW)));
  -- Preserva a decisão de 16/11: não reabre conclusão operacional.
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_afc_auditar() FROM PUBLIC,anon,authenticated;

-- Mudanças materiais invalidam a decisão, não liberam reservas.
CREATE OR REPLACE FUNCTION public.piso_p3_reconferir_competencia()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF NEW.portaria_conferencia IS DISTINCT FROM OLD.portaria_conferencia OR NEW.manifestacao_financeira_afc IS DISTINCT FROM OLD.manifestacao_financeira_afc
 OR NEW.valor_apurado_investsus IS DISTINCT FROM OLD.valor_apurado_investsus
 OR NEW.credito_fms_valor IS DISTINCT FROM OLD.credito_fms_valor
 OR NEW.credito_fms_data IS DISTINCT FROM OLD.credito_fms_data
 OR (COALESCE(NEW.etapas_reconferir,'{}'::integer[]) && ARRAY[1,2] AND NOT (COALESCE(OLD.etapas_reconferir,'{}'::integer[]) && ARRAY[1,2]))
 OR (OLD.etapas_concluidas->>'2'='true' AND NEW.etapas_concluidas->>'2' IS DISTINCT FROM 'true') THEN
   UPDATE public.piso_afc_conciliacoes SET situacao='reconferir',justificativa='Reconferência automática por alteração de evidência financeira.'
     WHERE competencia_id=NEW.id AND situacao='confirmada' AND autorizacao_saldo_anterior IS NOT NULL;
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_reconferir_competencia() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p3_reconferir_competencia ON public.piso_competencias;
CREATE TRIGGER trg_piso_p3_reconferir_competencia AFTER UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p3_reconferir_competencia();

CREATE OR REPLACE FUNCTION public.piso_p3_reconferir_participante()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE cid uuid;
BEGIN
 IF TG_OP='UPDATE' AND NEW.valor_devido IS NOT DISTINCT FROM OLD.valor_devido AND NEW.sem_elegiveis IS NOT DISTINCT FROM OLD.sem_elegiveis AND NEW.competencia_id IS NOT DISTINCT FROM OLD.competencia_id AND NEW.prestador_id IS NOT DISTINCT FROM OLD.prestador_id THEN RETURN NEW; END IF;
 cid:=CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END;
 PERFORM 1 FROM public.piso_competencias WHERE id=cid FOR UPDATE;
 UPDATE public.piso_afc_conciliacoes SET situacao='reconferir',justificativa='Reconferência automática por alteração da distribuição institucional.'
 WHERE competencia_id=cid AND situacao='confirmada' AND autorizacao_saldo_anterior IS NOT NULL;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3_reconferir_participante() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p3_reconferir_participante ON public.piso_participantes;
CREATE TRIGGER trg_piso_p3_reconferir_participante BEFORE INSERT OR UPDATE OF valor_devido,sem_elegiveis,competencia_id,prestador_id OR DELETE ON public.piso_participantes FOR EACH ROW EXECUTE FUNCTION public.piso_p3_reconferir_participante();
COMMIT;
