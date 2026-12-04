-- PACTO Piso — instalação consolidada P4/P5, homologação P6.
BEGIN;
-- Instalação P6: execute integralmente, em janela sem edições simultâneas.
-- O preflight e o pós-flight internos estão na mesma transação.
SET LOCAL lock_timeout='10s';
LOCK TABLE public.piso_competencias,public.piso_participantes,public.piso_obrigacoes,public.piso_subempenhos,public.piso_documentos,public.piso_documento_assinaturas,public.piso_encaminhamentos,public.piso_arquivos,public.piso_notificacoes_email,public.piso_afc_conciliacoes,public.piso_afc_contas_fms IN SHARE ROW EXCLUSIVE MODE;
DO $p6$ BEGIN
 IF to_regclass('public.piso_p4_pagamentos') IS NOT NULL THEN RAISE EXCEPTION 'P6 já instalada ou instalação parcial detectada; não reaplicar.'; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_competencias WHERE manifestacao_financeira_afc IS NOT NULL) OR EXISTS(SELECT 1 FROM public.piso_afc_conciliacoes WHERE autorizacao_saldo_anterior IS NOT NULL) THEN RAISE EXCEPTION 'Existem decisões AFC anteriores; revisar migração antes de instalar.'; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_documentos d JOIN public.piso_competencias c ON c.id=d.competencia_id WHERE c.portaria_conferencia->>'bloqueio_financeiro'='true' AND d.tipo IN ('programacao_pagamento','comprovante_pagamento')) OR EXISTS(SELECT 1 FROM public.piso_notificacoes_email d JOIN public.piso_competencias c ON c.id=d.competencia_id WHERE c.portaria_conferencia->>'bloqueio_financeiro'='true') THEN RAISE EXCEPTION 'Existem eventos excepcionais legados; concilie antes de instalar.'; END IF;
 IF current_database()<>'piso_p1b_fixture' AND NOT (SELECT count(*)=12 AND bool_and(c.relrowsecurity) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relname IN ('piso_competencias','piso_participantes','piso_obrigacoes','piso_subempenhos','piso_documentos','piso_encaminhamentos','piso_documento_assinaturas','piso_afc_conciliacoes','piso_afc_contas_fms','piso_notificacoes_email','piso_arquivos','piso_assinatura_matriz')) THEN RAISE EXCEPTION 'RLS das tabelas existentes diverge do catálogo homologado.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_p3a_guardar_manifestacao()')),'[[:space:]]+','','g')) IS DISTINCT FROM 'e45fb167b5bdc85d33694f76774dc02a' THEN RAISE EXCEPTION 'Contrato divergente: piso_p3a_guardar_manifestacao.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_programacao_pagamento_pronta(uuid)')),'[[:space:]]+','','g')) IS DISTINCT FROM '65b1159b26ff0a610a0c3125e816e427' THEN RAISE EXCEPTION 'Contrato divergente: piso_programacao_pagamento_pronta.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_guarda_competencia()')),'[[:space:]]+','','g')) IS DISTINCT FROM '08c2b80dd0505f8267f873e1b80325a1' THEN RAISE EXCEPTION 'Contrato divergente: piso_guarda_competencia.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_validar_documento_cadeia()')),'[[:space:]]+','','g')) IS DISTINCT FROM 'd9d07ed83dd921acf6e4de9207ca6b0f' THEN RAISE EXCEPTION 'Contrato divergente: piso_validar_documento_cadeia.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_validar_saldo_ne_global()')),'[[:space:]]+','','g')) IS DISTINCT FROM '0dac4968b77c0743c5dad1a444976e9c' THEN RAISE EXCEPTION 'Contrato divergente: piso_validar_saldo_ne_global.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_bloquear_anulacao_sem_programacao()')),'[[:space:]]+','','g')) IS DISTINCT FROM '517bc09d89c34b74afde6a09067e6fe4' THEN RAISE EXCEPTION 'Contrato divergente: piso_bloquear_anulacao_sem_programacao.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_validar_dependencias_conclusao()')),'[[:space:]]+','','g')) IS DISTINCT FROM 'cb910af91748fd1b321cb495ec1d7323' THEN RAISE EXCEPTION 'Contrato divergente: piso_validar_dependencias_conclusao.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_validar_fluxo_anulacao_concluida()')),'[[:space:]]+','','g')) IS DISTINCT FROM '72ffb82dd422fa25b381e5b3833a4bf4' THEN RAISE EXCEPTION 'Contrato divergente: piso_validar_fluxo_anulacao_concluida.'; END IF;
 IF md5(regexp_replace((SELECT prosrc FROM pg_proc WHERE oid=to_regprocedure('public.piso_saldo_anulavel_ne(uuid)')),'[[:space:]]+','','g')) IS DISTINCT FROM '4e3fa88907e2eebfd7dd9ce7c221b546' THEN RAISE EXCEPTION 'Contrato divergente: piso_saldo_anulavel_ne.'; END IF;
END $p6$;
CREATE TEMP TABLE piso_p6_snapshot_antes ON COMMIT DROP AS
SELECT 'piso_competencias' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_competencias x
UNION ALL
SELECT 'piso_participantes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_participantes x
UNION ALL
SELECT 'piso_obrigacoes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_obrigacoes x
UNION ALL
SELECT 'piso_subempenhos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_subempenhos x
UNION ALL
SELECT 'piso_documentos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_documentos x
UNION ALL
SELECT 'piso_documento_assinaturas' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_documento_assinaturas x
UNION ALL
SELECT 'piso_encaminhamentos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_encaminhamentos x
UNION ALL
SELECT 'piso_arquivos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_arquivos x
UNION ALL
SELECT 'piso_notificacoes_email' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_notificacoes_email x
UNION ALL
SELECT 'piso_afc_conciliacoes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_afc_conciliacoes x
UNION ALL
SELECT 'piso_afc_contas_fms' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_afc_contas_fms x
UNION ALL
SELECT 'historico_logs' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.historico_logs x WHERE x.piso_competencia_id IS NOT NULL;
DO $preflight$ BEGIN
 IF regexp_replace((SELECT prosrc FROM pg_proc WHERE oid='public.piso_p1b_guarda_competencia()'::regprocedure),'[[:space:]]+','','g') IS DISTINCT FROM regexp_replace($baseline$
DECLARE anterior jsonb; pedido jsonb; situacao text; pdf public.piso_arquivos%ROWTYPE; bloqueio boolean:=false; n integer; mudou boolean; confirmado boolean;
BEGIN
 IF TG_OP='DELETE' THEN
   IF OLD.portaria_conferencia->>'bloqueio_financeiro'='true' THEN RAISE EXCEPTION 'Preserve a competência excepcional e seu histórico.' USING ERRCODE='23514'; END IF;
   RETURN OLD;
 END IF;
 IF TG_OP='INSERT' THEN
   IF NEW.tipo_parcela<>'decimo_terceiro' AND NEW.etapas_concluidas->>'2'='true' AND NEW.valor_homologado IS NULL THEN RAISE EXCEPTION 'Conferência federal ausente.' USING ERRCODE='23514'; END IF;
   IF NEW.portaria_conferencia IS NOT NULL THEN RAISE EXCEPTION 'Registre a conferência depois de cadastrar a competência.' USING ERRCODE='23514'; END IF;
   RETURN NEW;
 END IF;
 anterior:=OLD.portaria_conferencia;
 bloqueio:=COALESCE(anterior->>'bloqueio_financeiro'='true',false);
 IF bloqueio AND NEW.tipo_parcela IS DISTINCT FROM OLD.tipo_parcela THEN RAISE EXCEPTION 'Tipo da competência excepcional protegido.' USING ERRCODE='23514'; END IF;
 IF NEW.portaria_conferencia IS DISTINCT FROM anterior THEN
   pedido:=NEW.portaria_conferencia;
   IF OLD.status='encerrada' OR NEW.tipo_parcela='decimo_terceiro' OR auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Conferência federal restrita a ACP/Admin em competência mensal aberta.' USING ERRCODE='42501'; END IF;
   IF pedido IS NULL OR jsonb_typeof(pedido)<>'object' OR (pedido - 'situacao' - 'arquivo_id') <> '{}'::jsonb OR COALESCE(pedido->>'situacao','') NOT IN ('pendente','localizado','nao_relacionado') THEN RAISE EXCEPTION 'Pedido de conferência inválido; não informe autoria ou autorização.' USING ERRCODE='23514'; END IF;
   situacao:=pedido->>'situacao';
   IF situacao<>'pendente' THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     IF NOT FOUND OR pdf.id::text IS DISTINCT FROM pedido->>'arquivo_id' OR NOT (lower(COALESCE(pdf.mime,'')) LIKE '%pdf%' OR lower(COALESCE(pdf.nome_original,'')) LIKE '%.pdf') OR NULLIF(btrim(NEW.portaria_gm_numero),'') IS NULL OR NEW.portaria_gm_data_ato IS NULL OR NEW.portaria_gm_data_publicacao IS NULL OR NOT public.piso_url_dou_valida(NEW.portaria_gm_url_dou) THEN RAISE EXCEPTION 'Confira o PDF mais recente, número, datas e URL oficial.' USING ERRCODE='23514'; END IF;
     IF situacao='nao_relacionado' AND (NEW.valor_homologado IS NOT NULL OR NEW.desconto_saldo IS NOT NULL OR NEW.acerto_contas IS NOT NULL OR NEW.valor_transferido IS NOT NULL) THEN RAISE EXCEPTION 'Ausência não pode substituir valores oficiais registrados.' USING ERRCODE='23514'; END IF;
     IF situacao='localizado' AND (NEW.valor_homologado IS NULL OR NEW.desconto_saldo IS NULL OR NEW.acerto_contas IS NULL OR NEW.valor_transferido IS NULL) THEN RAISE EXCEPTION 'Confira os quatro valores oficiais antes de registrar município localizado.' USING ERRCODE='23514'; END IF;
   END IF;
   bloqueio:=bloqueio OR situacao='nao_relacionado';
   NEW.portaria_conferencia:=jsonb_build_object('situacao',situacao,'bloqueio_financeiro',bloqueio,'arquivo_id',CASE WHEN situacao<>'pendente' THEN pdf.id END,'sha256',CASE WHEN situacao<>'pendente' THEN pdf.sha256 END,'publicacao',public.piso_p1b_publicacao(NEW),'conferido_por',auth.uid(),'conferido_em',now());
   IF OLD.etapas_concluidas->>'2'='true' AND NOT (2=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))) THEN NEW.etapas_reconferir:=array_append(COALESCE(NEW.etapas_reconferir,'{}'::integer[]),2); END IF;
 ELSIF anterior IS NOT NULL AND (public.piso_p1b_publicacao(NEW) IS DISTINCT FROM public.piso_p1b_publicacao(OLD) OR (NEW.valor_homologado,NEW.desconto_saldo,NEW.acerto_contas,NEW.valor_transferido) IS DISTINCT FROM (OLD.valor_homologado,OLD.desconto_saldo,OLD.acerto_contas,OLD.valor_transferido)) THEN
   NEW.portaria_conferencia:=anterior || jsonb_build_object('situacao','pendente','invalidado_em',now());
   IF OLD.etapas_concluidas->>'2'='true' AND NOT (2=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))) THEN NEW.etapas_reconferir:=array_append(COALESCE(NEW.etapas_reconferir,'{}'::integer[]),2); END IF;
 END IF;
 IF bloqueio AND NEW.id IS DISTINCT FROM OLD.id THEN RAISE EXCEPTION 'Identidade da competência excepcional protegida.' USING ERRCODE='23514'; END IF;
 IF bloqueio AND NEW.status='encerrada' AND OLD.status IS DISTINCT FROM NEW.status THEN RAISE EXCEPTION 'Encerramento financeiro excepcional aguarda autorização.' USING ERRCODE='23514'; END IF;
 FOR n IN 2..10 LOOP
   mudou:=NEW.etapas_concluidas->>n::text='true' AND (OLD.etapas_concluidas->>n::text IS DISTINCT FROM 'true' OR (n=ANY(COALESCE(OLD.etapas_reconferir,'{}'::integer[])) AND NOT n=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))));
   IF mudou IS NOT TRUE THEN CONTINUE; END IF;
   IF bloqueio AND n IN (4,5,6,7,8,9,10) THEN RAISE EXCEPTION 'Etapa financeira excepcional aguarda autorização da ACO.' USING ERRCODE='23514'; END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND NEW.portaria_conferencia->>'situacao'='pendente' THEN RAISE EXCEPTION 'Conferência da publicação pendente.' USING ERRCODE='23514'; END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND NEW.portaria_conferencia->>'situacao'='localizado' THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     confirmado:=FOUND AND NEW.portaria_conferencia->>'arquivo_id'=pdf.id::text AND NEW.portaria_conferencia->>'sha256'=pdf.sha256 AND NEW.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(NEW) AND NEW.valor_homologado IS NOT NULL AND NEW.desconto_saldo IS NOT NULL AND NEW.acerto_contas IS NOT NULL AND NEW.valor_transferido IS NOT NULL;
     IF confirmado IS NOT TRUE THEN RAISE EXCEPTION 'Reconferir os valores e a publicação vigente.' USING ERRCODE='23514'; END IF;
   END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND (NEW.valor_homologado IS NULL OR NEW.portaria_conferencia->>'situacao'='nao_relacionado') THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     confirmado:=FOUND AND NEW.portaria_conferencia->>'situacao'='nao_relacionado' AND bloqueio AND NEW.portaria_conferencia->>'arquivo_id'=pdf.id::text AND NEW.portaria_conferencia->>'sha256'=pdf.sha256 AND NEW.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(NEW) AND NEW.valor_apurado_investsus IS NOT NULL AND NEW.valor_homologado IS NULL AND NEW.desconto_saldo IS NULL AND NEW.acerto_contas IS NULL AND NEW.valor_transferido IS NULL;
     IF confirmado IS NOT TRUE THEN RAISE EXCEPTION 'Conclua a conferência da publicação vigente; ausência de valor não é confirmação.' USING ERRCODE='23514'; END IF;
   END IF;
 END LOOP;
 RETURN NEW;
END;
$baseline$,'[[:space:]]+','','g') THEN RAISE EXCEPTION 'Contrato instalado divergente: piso_p1b_guarda_competencia. Não aplique P4 antes da revisão.'; END IF;
 IF regexp_replace((SELECT prosrc FROM pg_proc WHERE oid='public.piso_derivar_valor_obrigacao()'::regprocedure),'[[:space:]]+','','g') IS DISTINCT FROM regexp_replace($baseline$
DECLARE devido numeric; homologado numeric; total numeric; situacao text; comp uuid;
  pendentes integer; quantidade integer; outras integer; subs numeric; total_sub numeric; qtd_sub integer; pend_sub integer;
  reconciliado boolean; mudou boolean; manutencao boolean := current_user IN ('postgres','supabase_admin');
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||NEW.participante_id::text,0));
  SELECT p.valor_devido,c.valor_homologado,c.status,c.id INTO devido,homologado,situacao,comp
    FROM public.piso_participantes p JOIN public.piso_competencias c ON c.id=p.competencia_id
    WHERE p.id=NEW.participante_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Participante não encontrado.' USING ERRCODE='23503'; END IF;
  IF TG_OP='UPDATE' AND NEW.participante_id IS DISTINCT FROM OLD.participante_id THEN
    RAISE EXCEPTION 'Não é permitido mover uma nota entre instituições.';
  END IF;
  IF situacao='encerrada' THEN RAISE EXCEPTION 'Competência encerrada.' USING ERRCODE='42501'; END IF;
  mudou := TG_OP='INSERT' OR NEW.valor_aplicado IS DISTINCT FROM OLD.valor_aplicado
    OR NEW.alocacao_manual IS DISTINCT FROM OLD.alocacao_manual OR NEW.valor_empenhado IS DISTINCT FROM OLD.valor_empenhado;
  IF TG_OP='UPDATE' AND NOT manutencao AND COALESCE(auth.role(),'')<>'service_role'
    AND NEW.valor_a_liquidar IS DISTINCT FROM OLD.valor_a_liquidar THEN
    RAISE EXCEPTION 'O valor a liquidar é derivado e não pode ser alterado diretamente.' USING ERRCODE='42501';
  END IF;
  SELECT count(*) INTO outras FROM public.piso_obrigacoes o
    WHERE o.participante_id=NEW.participante_id AND o.id<>NEW.id;
  IF mudou THEN
    -- O antigo campo valor_aplicado é histórico; não limita o registro.
    SELECT COALESCE(sum(s.valor),0) INTO subs FROM public.piso_subempenhos s WHERE s.obrigacao_id=NEW.id;
    IF greatest(subs,COALESCE(NEW.valor_pago,0))>COALESCE(NEW.valor_empenhado,0) THEN
      RAISE EXCEPTION 'A NE não pode ser inferior ao subempenhado ou pago.' USING ERRCODE='23514';
    END IF;
  END IF;
  SELECT COALESCE(sum(p.valor_devido),0), count(*) FILTER(WHERE p.valor_devido IS NULL), count(*)
    INTO total,pendentes,quantidade FROM public.piso_participantes p WHERE p.competencia_id=comp AND NOT p.sem_elegiveis;
  reconciliado := homologado IS NOT NULL AND quantidade>0 AND pendentes=0 AND abs(total-homologado)<=0.02;
  SELECT COALESCE(sum(s.valor),0),count(*),count(*) FILTER (WHERE s.valor IS NULL)
    INTO total_sub,qtd_sub,pend_sub FROM public.piso_subempenhos s WHERE s.participante_id=NEW.participante_id;
  IF reconciliado AND qtd_sub>0 AND pend_sub=0 AND total_sub=devido THEN
    SELECT COALESCE(sum(s.valor),0) INTO NEW.valor_a_liquidar FROM public.piso_subempenhos s WHERE s.obrigacao_id=NEW.id;
  ELSE
    NEW.valor_a_liquidar := CASE WHEN reconciliado THEN CASE WHEN NEW.alocacao_manual OR outras>0 THEN NULL ELSE devido END ELSE NULL END;
  END IF;
  RETURN NEW;
END;
$baseline$,'[[:space:]]+','','g') THEN RAISE EXCEPTION 'Contrato instalado divergente: piso_derivar_valor_obrigacao. Não aplique P4 antes da revisão.'; END IF;
 IF regexp_replace((SELECT prosrc FROM pg_proc WHERE oid='public.piso_sincronizar_obrigacoes_conciliadas(uuid)'::regprocedure),'[[:space:]]+','','g') IS DISTINCT FROM regexp_replace($baseline$
DECLARE homologado numeric; situacao text; total numeric; pendentes integer; quantidade integer;
BEGIN
  SELECT c.valor_homologado,c.status INTO homologado,situacao FROM public.piso_competencias c WHERE c.id=p_comp;
  IF NOT FOUND OR situacao='encerrada' OR homologado IS NULL THEN RETURN; END IF;
  SELECT COALESCE(sum(p.valor_devido),0),count(*) FILTER(WHERE p.valor_devido IS NULL),count(*)
    INTO total,pendentes,quantidade FROM public.piso_participantes p WHERE p.competencia_id=p_comp AND NOT p.sem_elegiveis;
  IF quantidade=0 OR pendentes>0 OR abs(total-homologado)>0.02 THEN RETURN; END IF;
  UPDATE public.piso_obrigacoes o SET valor_a_liquidar=CASE WHEN EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id)
      AND NOT EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id AND s.valor IS NULL)
      AND (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.participante_id=p.id)=p.valor_devido
    THEN (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)
    ELSE CASE WHEN o.alocacao_manual OR EXISTS(SELECT 1 FROM public.piso_obrigacoes outra WHERE outra.participante_id=p.id AND outra.id<>o.id) THEN NULL ELSE p.valor_devido END END
  FROM public.piso_participantes p WHERE o.participante_id=p.id AND p.competencia_id=p_comp AND NOT p.sem_elegiveis
    AND o.valor_a_liquidar IS DISTINCT FROM CASE WHEN EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id)
      AND NOT EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id AND s.valor IS NULL)
      AND (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.participante_id=p.id)=p.valor_devido
    THEN (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)
    ELSE CASE WHEN o.alocacao_manual OR EXISTS(SELECT 1 FROM public.piso_obrigacoes outra WHERE outra.participante_id=p.id AND outra.id<>o.id) THEN NULL ELSE p.valor_devido END END;
END;
$baseline$,'[[:space:]]+','','g') THEN RAISE EXCEPTION 'Contrato instalado divergente: piso_sincronizar_obrigacoes_conciliadas. Não aplique P4 antes da revisão.'; END IF;
 IF regexp_replace((SELECT prosrc FROM pg_proc WHERE oid='public.piso_validar_subempenho()'::regprocedure),'[[:space:]]+','','g') IS DISTINCT FROM regexp_replace($baseline$
DECLARE o record; soma numeric; total_instituicao numeric; total_homologado numeric; homologado numeric; pendentes integer; devido numeric; pid uuid; oid uuid; cid uuid; situacao text; origem record;
BEGIN
  pid:=CASE WHEN TG_OP='DELETE' THEN OLD.participante_id ELSE NEW.participante_id END;
  oid:=CASE WHEN TG_OP='DELETE' THEN OLD.obrigacao_id ELSE NEW.obrigacao_id END;
  cid:=CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END;
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||pid::text,0));
  SELECT ob.*,p.competencia_id AS comp_id,c.status AS situacao_comp INTO o
    FROM public.piso_obrigacoes ob JOIN public.piso_participantes p ON p.id=ob.participante_id
    JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE ob.id=oid;
  IF NOT FOUND OR o.participante_id<>pid OR o.comp_id<>cid THEN RAISE EXCEPTION 'Subempenho fora do escopo da nota.' USING ERRCODE='23514'; END IF;
  IF o.situacao_comp='encerrada' THEN RAISE EXCEPTION 'Competência encerrada.' USING ERRCODE='42501'; END IF;
  IF TG_OP='DELETE' THEN
    IF EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.subempenho_id=OLD.id OR (OLD.legado AND d.obrigacao_id=OLD.obrigacao_id AND d.subempenho_id IS NULL AND d.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho'))) THEN RAISE EXCEPTION 'Utilize a exclusão auditada da solicitação.'; END IF;
    IF COALESCE(o.valor_pago,0)>0 OR o.data_pagamento IS NOT NULL OR o.data_programacao IS NOT NULL OR COALESCE(o.valor_anulado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo IN ('programacao_pagamento','comprovante_pagamento','solicitacao_anulacao','aviso_anulacao')) THEN RAISE EXCEPTION 'NE com pagamento ou anulação vinculados; preserve o histórico.'; END IF;
    IF COALESCE(o.valor_pago,0)>(SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.id<>OLD.id) THEN
      RAISE EXCEPTION 'A remoção deixaria o subempenho abaixo do valor pago.' USING ERRCODE='23514';
    END IF;
    RETURN OLD;
  END IF;
  IF TG_OP='UPDATE' THEN
    IF (NEW.id,NEW.competencia_id,NEW.participante_id,NEW.legado,NEW.sequencia) IS DISTINCT FROM (OLD.id,OLD.competencia_id,OLD.participante_id,OLD.legado,OLD.sequencia) THEN
      RAISE EXCEPTION 'Identidade da solicitação de subempenho é imutável.';
    END IF;
    IF NEW.obrigacao_id IS DISTINCT FROM OLD.obrigacao_id THEN
      SELECT * INTO origem FROM public.piso_obrigacoes WHERE id=OLD.obrigacao_id;
      IF NOT FOUND OR origem.participante_id<>pid THEN RAISE EXCEPTION 'Nota de origem fora da instituição.'; END IF;
      IF COALESCE(origem.valor_pago,0)>0 OR origem.data_pagamento IS NOT NULL OR origem.data_programacao IS NOT NULL OR COALESCE(origem.valor_anulado,0)>0
        OR COALESCE(o.valor_pago,0)>0 OR o.data_pagamento IS NOT NULL OR o.data_programacao IS NOT NULL OR COALESCE(o.valor_anulado,0)>0
        OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id IN (OLD.obrigacao_id,NEW.obrigacao_id) AND d.tipo IN ('programacao_pagamento','comprovante_pagamento','solicitacao_anulacao','aviso_anulacao')) THEN
        RAISE EXCEPTION 'Não é possível trocar a NE após registro de pagamento ou anulação.';
      END IF;
      -- Número sequencial pertence à nota; converte legado somente na troca.
      SELECT COALESCE(max(sub.sequencia),0)+1 INTO NEW.sequencia FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=NEW.obrigacao_id;
      NEW.legado:=false;
    END IF;
  END IF;
  IF TG_OP='INSERT' AND EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.valor IS NULL) THEN
    RAISE EXCEPTION 'Informe o valor das solicitações existentes antes de cadastrar outra.';
  END IF;
  IF NOT NEW.legado AND (o.valor_empenhado IS NULL OR NOT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo='nota_empenho' AND d.numero IS NOT NULL AND d.numero_sei IS NOT NULL AND d.data_documento IS NOT NULL AND d.link_sei IS NOT NULL)) THEN
    RAISE EXCEPTION 'Registre a nota de empenho antes de cadastrar subempenho.';
  END IF;
  -- Validação da execução: vinculação à NE, saldo da própria NE e limite da instituição.
  SELECT p.valor_devido,c.valor_homologado INTO devido,homologado
    FROM public.piso_participantes p JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE p.id=pid;
  SELECT COALESCE(sum(p.valor_devido),0),count(*) FILTER(WHERE p.valor_devido IS NULL)
    INTO total_homologado,pendentes FROM public.piso_participantes p WHERE p.competencia_id=cid AND NOT p.sem_elegiveis;
  SELECT COALESCE(sum(s.valor),0) INTO soma FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.id<>NEW.id;
  IF TG_OP='UPDATE' AND COALESCE(o.valor_pago,0)>soma+COALESCE(NEW.valor,0) THEN
    RAISE EXCEPTION 'O subempenho não pode ser inferior ao pagamento já registrado.' USING ERRCODE='23514';
  END IF;
  IF NEW.valor IS NULL THEN RETURN NEW; END IF;
  IF devido IS NULL OR homologado IS NULL OR pendentes>0 OR abs(total_homologado-homologado)>0.02 OR o.valor_empenhado IS NULL THEN
    RAISE EXCEPTION 'Confira o valor homologado e a NE antes de informar o subempenho.'; END IF;
  IF soma+NEW.valor>o.valor_empenhado THEN RAISE EXCEPTION 'Total de subempenhos excede o valor da NE.' USING ERRCODE='23514'; END IF;
  SELECT COALESCE(sum(s.valor),0) INTO total_instituicao FROM public.piso_subempenhos s WHERE s.participante_id=pid AND s.id<>NEW.id;
  IF total_instituicao+NEW.valor>devido THEN RAISE EXCEPTION 'Total de subempenhos excede o devido da instituição.' USING ERRCODE='23514'; END IF;
  RETURN NEW;
END;
$baseline$,'[[:space:]]+','','g') THEN RAISE EXCEPTION 'Contrato instalado divergente: piso_validar_subempenho. Não aplique P4 antes da revisão.'; END IF;
 IF regexp_replace((SELECT prosrc FROM pg_proc WHERE oid='public.piso_validar_somas_conclusao()'::regprocedure),'[[:space:]]+','','g') IS DISTINCT FROM regexp_replace($baseline$
DECLARE n integer; r record; o record; s record; total numeric; qtd integer; doc_count integer; nota record; solicitacao record; numero_ne text; falta text; ultima_acao text;
BEGIN
  FOR n IN 5..7 LOOP
    IF (NEW.etapas_concluidas->>n::text='true' AND (OLD.etapas_concluidas->>n::text IS DISTINCT FROM 'true' OR (n=ANY(COALESCE(OLD.etapas_reconferir,ARRAY[]::integer[])) AND NOT n=ANY(COALESCE(NEW.etapas_reconferir,ARRAY[]::integer[]))))) IS NOT TRUE THEN CONTINUE; END IF;
    FOR r IN SELECT p.id,p.valor_devido FROM public.piso_participantes p WHERE p.competencia_id=NEW.id AND NOT p.sem_elegiveis LOOP
      PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||r.id::text,0));
      IF NOT EXISTS(SELECT 1 FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id AND ob.alocacao_manual) AND (SELECT count(*) FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id)<=1 AND NOT EXISTS(SELECT 1 FROM public.piso_subempenhos sub WHERE sub.participante_id=r.id AND (NOT sub.legado OR sub.valor IS NOT NULL)) THEN CONTINUE; END IF;
      IF n IN (6,7) THEN
        SELECT COALESCE(sum(sub.valor),0),count(*) FILTER(WHERE sub.valor IS NULL) INTO total,qtd
          FROM public.piso_subempenhos sub WHERE sub.participante_id=r.id;
        IF r.valor_devido IS NULL OR qtd>0 OR total IS DISTINCT FROM r.valor_devido THEN
          RAISE EXCEPTION 'Total de subempenhos da instituição deve corresponder ao devido.'; END IF;
      END IF;
      IF n=7 THEN
        SELECT COALESCE(sum(ob.valor_pago),0), count(*) FILTER(WHERE ob.valor_a_liquidar IS NULL OR
          (ob.valor_a_liquidar>0 AND (ob.valor_pago IS NULL OR ob.data_pagamento IS NULL OR ob.valor_pago IS DISTINCT FROM ob.valor_a_liquidar))
          OR (ob.valor_a_liquidar=0 AND COALESCE(ob.valor_pago,0)<>0))
          INTO total,qtd FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id;
        IF r.valor_devido IS NULL OR qtd>0 OR total IS DISTINCT FROM r.valor_devido THEN RAISE EXCEPTION 'Total pago não corresponde ao devido da instituição.'; END IF;
      ELSE
        SELECT NULL::numeric,count(*) FILTER(WHERE ob.valor_empenhado IS NULL OR ob.valor_empenhado<=0 OR COALESCE(ob.valor_solicitado, CASE WHEN NOT ob.alocacao_manual THEN ob.valor_empenhado END,0)<=0) INTO total,qtd FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id;
        IF n=5 AND qtd>0 THEN RAISE EXCEPTION 'Informe o valor solicitado e o valor efetivo das NEs.'; END IF;
        IF n=5 THEN
          FOR o IN SELECT * FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id LOOP
            SELECT d.id,d.numero,d.numero_sei,d.link_sei,d.data_documento INTO nota
              FROM public.piso_documentos d
              WHERE d.obrigacao_id=o.id AND d.tipo='nota_empenho'
                AND d.participante_id IS NULL AND d.subempenho_id IS NULL
              ORDER BY d.id LIMIT 1;
            numero_ne := COALESCE(NULLIF(btrim(nota.numero, ' '||chr(9)||chr(10)||chr(13)||chr(160)||chr(65279)),''),o.id::text);
            IF nota.id IS NULL THEN
              RAISE EXCEPTION 'NE %: documento Nota de Empenho não localizado.', numero_ne;
            END IF;
            -- Mesmo formato da interface: ignora espaços nas extremidades.
            IF numero_ne !~ '^[0-9]{1,8}/[0-9]{4}$' THEN
              RAISE EXCEPTION 'NE %: número da Nota de Empenho inválido; use XXXX/AAAA.', numero_ne;
            END IF;
            IF NULLIF(btrim(nota.numero_sei),'') IS NULL OR NULLIF(btrim(nota.link_sei),'') IS NULL OR nota.data_documento IS NULL THEN
              RAISE EXCEPTION 'NE %: falta número SEI, link ou data da Nota de Empenho.', numero_ne;
            END IF;
            SELECT m.slot_key INTO falta FROM public.piso_assinatura_matriz m
              WHERE m.tipo_documento='nota_empenho' AND m.opcional IS NOT TRUE
                AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=nota.id AND a.slot=m.slot_key)
              ORDER BY m.slot_key LIMIT 1;
            IF falta IS NOT NULL THEN
              RAISE EXCEPTION 'NE %: assinatura obrigatória % ausente na Nota de Empenho.', numero_ne, falta;
            END IF;
            SELECT d.id,d.numero_sei,d.link_sei,d.data_documento INTO solicitacao
              FROM public.piso_documentos d
              WHERE d.obrigacao_id=o.id AND d.tipo='solicitacao_ne'
                AND d.participante_id IS NULL AND d.subempenho_id IS NULL
              ORDER BY d.id LIMIT 1;
            IF solicitacao.id IS NULL THEN
              RAISE EXCEPTION 'NE %: Solicitação de Nota de Empenho não localizada.', numero_ne;
            END IF;
            IF NULLIF(btrim(solicitacao.numero_sei),'') IS NULL OR NULLIF(btrim(solicitacao.link_sei),'') IS NULL OR solicitacao.data_documento IS NULL THEN
              RAISE EXCEPTION 'NE %: falta número SEI, link ou data na Solicitação de NE.', numero_ne;
            END IF;
            SELECT m.slot_key INTO falta FROM public.piso_assinatura_matriz m
              WHERE m.tipo_documento='solicitacao_ne' AND m.opcional IS NOT TRUE
                AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=solicitacao.id AND a.slot=m.slot_key)
              ORDER BY m.slot_key LIMIT 1;
            IF falta IS NOT NULL THEN
              RAISE EXCEPTION 'NE %: assinatura obrigatória % ausente na Solicitação de NE.', numero_ne, falta;
            END IF;
            SELECT e.acao INTO ultima_acao FROM public.piso_encaminhamentos e
              WHERE e.documento_id=solicitacao.id
              ORDER BY e.ocorrido_em DESC NULLS LAST, (e.acao='encaminhado') ASC LIMIT 1;
            IF ultima_acao IS DISTINCT FROM 'encaminhado' THEN
              RAISE EXCEPTION 'NE %: Solicitação de NE sem encaminhamento vigente (última ação: %).', numero_ne, COALESCE(ultima_acao,'nenhuma');
            END IF;
          END LOOP;
        END IF;
        IF n=6 THEN
          FOR o IN SELECT * FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id LOOP
            SELECT COALESCE(sum(sub.valor),0),count(*) FILTER(WHERE sub.valor IS NULL) INTO total,qtd FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=o.id;
            IF qtd>0 OR total>COALESCE(o.valor_empenhado,0) OR COALESCE(o.valor_pago,0)>total OR o.valor_a_liquidar IS DISTINCT FROM total THEN
              RAISE EXCEPTION 'Confira o valor efetivamente subempenhado, empenhado e pago da NE.'; END IF;
            FOR s IN SELECT * FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=o.id LOOP
              SELECT count(DISTINCT d.tipo) INTO doc_count FROM public.piso_documentos d WHERE d.obrigacao_id=o.id AND d.subempenho_id IS NOT DISTINCT FROM CASE WHEN s.legado THEN NULL ELSE s.id END AND d.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND nullif(btrim(d.numero_sei),'') IS NOT NULL AND nullif(btrim(d.link_sei),'') IS NOT NULL AND d.data_documento IS NOT NULL
                AND NOT EXISTS(SELECT 1 FROM public.piso_assinatura_matriz m WHERE m.tipo_documento=d.tipo AND NOT m.opcional AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=d.id AND a.slot=m.slot_key))
                AND (d.tipo<>'aviso_liquidacao' OR (SELECT e.acao FROM public.piso_encaminhamentos e WHERE e.documento_id=d.id ORDER BY e.ocorrido_em DESC LIMIT 1)='encaminhado');
              IF doc_count<>3 THEN RAISE EXCEPTION 'Cadeia documental de subempenho incompleta.'; END IF;
            END LOOP;
          END LOOP;
        END IF;
      END IF;
    END LOOP;
  END LOOP;
  RETURN NEW;
END;
$baseline$,'[[:space:]]+','','g') THEN RAISE EXCEPTION 'Contrato instalado divergente: piso_validar_somas_conclusao. Não aplique P4 antes da revisão.'; END IF;
END $preflight$;
-- Limite da cobertura: derivado de uma decisão ACO existente, não de novo repasse.
-- Invoker/RLS: nenhum valor fornecido ao leitor concede autorização de escrita.
-- Registro documental, sem criar reservas ou exigir acesso do financeiro.
CREATE OR REPLACE FUNCTION public.piso_p4_distribuicao(p_comp uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT COALESCE(jsonb_object_agg(p.id::text,jsonb_build_object('valor_devido',p.valor_devido,'prestador_id',p.prestador_id)),'{}'::jsonb) FROM public.piso_participantes p WHERE p.competencia_id=p_comp AND NOT p.sem_elegiveis
$$;
CREATE OR REPLACE FUNCTION public.piso_p4_publicacao_vigente(c public.piso_competencias)
RETURNS boolean LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $$
DECLARE pdf public.piso_arquivos%ROWTYPE;
BEGIN
 IF c.tipo_parcela<>'mensal' OR c.portaria_conferencia->>'situacao' NOT IN ('localizado','nao_relacionado') OR c.portaria_conferencia->>'conferido_por' IS NULL OR c.portaria_conferencia->>'conferido_em' IS NULL OR c.valor_apurado_investsus IS NULL THEN RETURN false; END IF;
 SELECT * INTO pdf FROM public.piso_arquivos WHERE competencia_id=c.id AND categoria='portaria_gm' AND sha256 ~* '^[a-f0-9]{64}$' ORDER BY enviado_em DESC NULLS LAST,id DESC LIMIT 1;
 RETURN COALESCE(FOUND AND c.portaria_conferencia->>'arquivo_id'=pdf.id::text AND c.portaria_conferencia->>'sha256'=pdf.sha256 AND c.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(c) AND (CASE WHEN c.portaria_conferencia->>'situacao'='nao_relacionado' THEN c.valor_homologado IS NULL AND c.desconto_saldo IS NULL AND c.acerto_contas IS NULL AND c.valor_transferido IS NULL ELSE c.valor_homologado IS NOT NULL AND c.desconto_saldo IS NOT NULL AND c.acerto_contas IS NOT NULL AND c.valor_transferido IS NOT NULL END),false);
END;
$$;
-- P5: a evidência é parte da identidade da informação, não apenas seu total.
CREATE OR REPLACE FUNCTION public.piso_p5_evidencia_investsus(c public.piso_competencias)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT jsonb_build_object('arquivo',(SELECT jsonb_build_object('id',a.id,'sha256',a.sha256) FROM public.piso_arquivos a WHERE a.competencia_id=c.id AND a.categoria='investsus' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1),'resumo_sha256',encode(sha256(convert_to(COALESCE((to_jsonb(c)->'investsus_resumo')::text,'null'),'UTF8')),'hex'),'auditoria_sha256',encode(sha256(convert_to(COALESCE((to_jsonb(c)->'investsus_auditoria')::text,'null'),'UTF8')),'hex'))
$$;
CREATE OR REPLACE FUNCTION public.piso_p5_motivos(c public.piso_competencias)
RETURNS text[] LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path='' AS $$
DECLARE m jsonb:=c.manifestacao_financeira_afc; motivos text[]:='{}';
BEGIN
 IF NOT public.piso_p4_publicacao_vigente(c) THEN motivos:=array_append(motivos,'publicacao_pendente'); END IF;
 IF m IS NULL OR m->>'modo' IS DISTINCT FROM 'acompanhamento_documental' THEN RETURN array_append(motivos,'disponibilidade_nao_registrada'); END IF;
 IF m->'conferencia_federal' IS DISTINCT FROM c.portaria_conferencia THEN motivos:=array_append(motivos,'publicacao_alterada'); END IF;
 IF (m->>'apurado')::numeric IS DISTINCT FROM c.valor_apurado_investsus OR m->'evidencia_investsus' IS DISTINCT FROM public.piso_p5_evidencia_investsus(c) THEN motivos:=array_append(motivos,'apuracao_alterada'); END IF;
 IF m->'distribuicao' IS DISTINCT FROM public.piso_p4_distribuicao(c.id) THEN motivos:=array_append(motivos,'distribuicao_alterada'); END IF;
 RETURN motivos;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p5_evidencia_investsus(public.piso_competencias),public.piso_p5_motivos(public.piso_competencias) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p5_evidencia_investsus(public.piso_competencias),public.piso_p5_motivos(public.piso_competencias) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p4_manifestacao_vigente(c public.piso_competencias)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT COALESCE(public.piso_p4_publicacao_vigente(c) AND c.manifestacao_financeira_afc->>'modo'='acompanhamento_documental' AND c.manifestacao_financeira_afc->>'situacao' IN ('em_analise','sem_saldo','saldo_confirmado') AND c.manifestacao_financeira_afc->>'id' IS NOT NULL AND c.manifestacao_financeira_afc->>'registrado_por' IS NOT NULL AND c.manifestacao_financeira_afc->'conferencia_federal'=c.portaria_conferencia AND (c.manifestacao_financeira_afc->>'apurado')::numeric=c.valor_apurado_investsus AND cardinality(public.piso_p5_motivos(c))=0,false)
$$;
CREATE OR REPLACE FUNCTION public.piso_p3a_guardar_manifestacao()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE p jsonb; situacao text;
BEGIN
 IF TG_OP='INSERT' THEN
   IF NEW.manifestacao_financeira_afc IS NOT NULL THEN RAISE EXCEPTION 'Registre a disponibilidade depois da abertura.' USING ERRCODE='23514'; END IF;
   RETURN NEW;
 END IF;
 IF NEW.manifestacao_financeira_afc IS NOT DISTINCT FROM OLD.manifestacao_financeira_afc THEN RETURN NEW; END IF;
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Registro documental restrito à ACP/Admin.' USING ERRCODE='42501'; END IF;
 IF OLD.status='encerrada' OR OLD.tipo_parcela<>'mensal' OR OLD.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' OR NOT public.piso_p4_publicacao_vigente(OLD) OR (NEW.portaria_conferencia,NEW.valor_apurado_investsus,NEW.etapas_concluidas,NEW.status) IS DISTINCT FROM (OLD.portaria_conferencia,OLD.valor_apurado_investsus,OLD.etapas_concluidas,OLD.status) THEN RAISE EXCEPTION 'Confira primeiro a publicação e registre a disponibilidade em operação separada.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_afc_conciliacoes a WHERE a.competencia_id=OLD.id AND a.autorizacao_saldo_anterior IS NOT NULL) THEN RAISE EXCEPTION 'Decisão AFC histórica exige regularização antes de mudar a modalidade.' USING ERRCODE='23514'; END IF;
 p:=NEW.manifestacao_financeira_afc; situacao:=p->>'situacao';
 IF p IS NULL OR jsonb_typeof(p)<>'object' OR (p-'situacao'-'referencia')<>'{}'::jsonb OR COALESCE(situacao,'') NOT IN ('em_analise','sem_saldo','saldo_confirmado') OR length(COALESCE(p->>'referencia',''))>2000 OR (situacao='saldo_confirmado' AND NULLIF(btrim(p->>'referencia'),'') IS NULL) THEN RAISE EXCEPTION 'Informe a situação e, se confirmado, a origem da informação recebida.' USING ERRCODE='23514'; END IF;
 IF public.piso_p4_manifestacao_vigente(OLD) AND OLD.manifestacao_financeira_afc->>'situacao'=situacao AND OLD.manifestacao_financeira_afc->>'referencia' IS NOT DISTINCT FROM NULLIF(btrim(p->>'referencia'),'') THEN NEW.manifestacao_financeira_afc:=OLD.manifestacao_financeira_afc; RETURN NEW; END IF;
 NEW.manifestacao_financeira_afc:=jsonb_build_object('id',gen_random_uuid(),'modo','acompanhamento_documental','situacao',situacao,'referencia',NULLIF(btrim(p->>'referencia'),''),'registrado_por',auth.uid(),'registrado_em',now(),'conferencia_federal',OLD.portaria_conferencia,'apurado',OLD.valor_apurado_investsus,'distribuicao',public.piso_p4_distribuicao(OLD.id),'evidencia_investsus',public.piso_p5_evidencia_investsus(OLD),'autoriza_execucao',false,'reserva_efetuada',false);
 NEW.etapas_reconferir:=ARRAY(SELECT DISTINCT e FROM unnest(COALESCE(NEW.etapas_reconferir,'{}'::integer[])||ARRAY(SELECT n FROM unnest(ARRAY[2,3,4,5,6,7,8,9,10]) n WHERE OLD.etapas_concluidas->>n::text='true')) e ORDER BY e);
 RETURN NEW;
END;
$$;
CREATE OR REPLACE FUNCTION public.piso_p4_credito_documentado(c public.piso_competencias)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT CASE WHEN c.portaria_conferencia->>'situacao'='nao_relacionado' OR c.valor_transferido=0 THEN c.credito_fms_valor IS NULL
 ELSE COALESCE(c.valor_transferido>0 AND c.credito_fms_valor=c.valor_transferido AND c.credito_fms_data IS NOT NULL AND NULLIF(btrim(c.credito_fms_referencia),'') IS NOT NULL AND c.credito_fms_link ~ '^https://[^[:space:]/]+(/[^[:space:]]*)?$',false) END
$$;
REVOKE ALL ON FUNCTION public.piso_p3a_guardar_manifestacao() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.piso_p4_distribuicao(uuid),public.piso_p4_publicacao_vigente(public.piso_competencias),public.piso_p4_manifestacao_vigente(public.piso_competencias),public.piso_p4_credito_documentado(public.piso_competencias) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_distribuicao(uuid),public.piso_p4_publicacao_vigente(public.piso_competencias),public.piso_p4_manifestacao_vigente(public.piso_competencias),public.piso_p4_credito_documentado(public.piso_competencias) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p4_cobertura(c public.piso_competencias)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE d jsonb; item record; t numeric:=0; v numeric; devido numeric:=0; sub numeric; pago numeric; aloc jsonb:='{}'; pub jsonb; qtd integer:=0;
BEGIN
 IF c.tipo_parcela<>'mensal' OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' OR NOT public.piso_p4_manifestacao_vigente(c) OR c.manifestacao_financeira_afc->>'situacao' IS DISTINCT FROM 'saldo_confirmado' OR c.valor_apurado_investsus<=0 OR c.etapas_concluidas->>'1' IS DISTINCT FROM 'true' OR c.etapas_concluidas->>'2' IS DISTINCT FROM 'true' OR COALESCE(c.etapas_reconferir,'{}'::integer[]) && ARRAY[1,2] THEN RETURN NULL; END IF;
 d:=c.manifestacao_financeira_afc;
 FOR item IN SELECT id,valor_devido FROM public.piso_participantes WHERE competencia_id=c.id AND NOT sem_elegiveis LOOP
   qtd:=qtd+1;
   v:=item.valor_devido;
   IF v IS NULL OR v<0 THEN RETURN NULL; END IF;
   SELECT COALESCE(sum(s.valor),0) INTO sub FROM public.piso_subempenhos s WHERE s.participante_id=item.id AND s.competencia_id=c.id;
   SELECT COALESCE(sum(o.valor_pago),0) INTO pago FROM public.piso_obrigacoes o WHERE o.participante_id=item.id;
   IF sub>v OR pago>v OR pago>sub OR EXISTS(SELECT 1 FROM public.piso_obrigacoes o WHERE o.participante_id=item.id AND COALESCE(o.valor_pago,0)>(SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)) THEN RETURN NULL; END IF;
   t:=t+v; devido:=devido+item.valor_devido;
   aloc:=aloc||jsonb_build_object(item.id::text,jsonb_build_object('autorizado',v,'devido',item.valor_devido,'subempenhado',sub,'pago',pago));
 END LOOP;
 IF qtd=0 OR t IS DISTINCT FROM c.valor_apurado_investsus THEN RETURN NULL; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_participantes p JOIN public.piso_obrigacoes o ON o.participante_id=p.id WHERE p.competencia_id=c.id AND p.sem_elegiveis AND (COALESCE(o.valor_pago,0)>0 OR EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id AND COALESCE(s.valor,0)>0))) THEN RETURN NULL; END IF;
 pub:=c.municipal_config->'publicacao_conferida';
 RETURN jsonb_build_object('decisao_id',d->>'id','autorizado',t,'reservado',NULL,'apurado',devido,'saldo_nao_coberto',devido-t,'distribuicao',aloc,
 'municipal_vigente',c.etapas_concluidas->>'3'='true' AND NOT (3=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[]))) AND c.total_publicado_municipal IS NOT NULL AND c.total_publicado_municipal=devido AND NULLIF(btrim(c.municipal_config->>'portaria_numero'),'') IS NOT NULL AND pub->>'origem'='conferencia_manual_documental' AND (pub->>'valor')::numeric=c.total_publicado_municipal AND EXISTS(SELECT 1 FROM public.piso_documentos p WHERE p.competencia_id=c.id AND p.tipo='portaria_municipal' AND p.id::text=pub->>'documento_id' AND p.numero_sei=pub->>'numero_sei' AND NULLIF(btrim(p.numero_sei),'') IS NOT NULL AND p.link_sei ~ '^https://' AND p.data_documento IS NOT NULL),
 'credito_documentado',public.piso_p4_credito_documentado(c),'etapa4_vigente',public.piso_p4_credito_documentado(c) AND c.etapas_concluidas->>'4'='true' AND NOT (4=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[]))));
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_cobertura(public.piso_competencias) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_cobertura(public.piso_competencias) TO authenticated,service_role;

-- Livro de eventos da execução excepcional. O agregado legado é apenas projeção.
-- Não converte pagamentos históricos sem conciliação explícita.
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM public.piso_obrigacoes o JOIN public.piso_participantes p ON p.id=o.participante_id JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE c.portaria_conferencia->>'bloqueio_financeiro'='true' AND COALESCE(o.valor_pago,0)>0) THEN
 RAISE EXCEPTION 'Há pagamentos excepcionais históricos; concilie-os antes de ativar o livro de eventos.'; END IF;
END $$;
CREATE TABLE public.piso_p4_pagamentos (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 competencia_id uuid NOT NULL REFERENCES public.piso_competencias(id) ON DELETE RESTRICT,
 obrigacao_id uuid NOT NULL REFERENCES public.piso_obrigacoes(id) ON DELETE RESTRICT,
 subempenho_id uuid NOT NULL REFERENCES public.piso_subempenhos(id) ON DELETE RESTRICT,
 participante_id uuid NOT NULL REFERENCES public.piso_participantes(id) ON DELETE RESTRICT,
 decisao_id text NOT NULL,
 valor numeric(16,2) NOT NULL CHECK(valor>0),
 programacao_sei text NOT NULL, programacao_link text NOT NULL, programacao_data date NOT NULL,
 programado_por uuid NOT NULL, programado_em timestamptz NOT NULL DEFAULT now(),
 comprovante_sei text, comprovante_link text, data_pagamento date, pago_por uuid, pago_em timestamptz, decisao_pagamento_id text,
 comunicacao_sei text, comunicacao_link text, comunicacao_data date, comunicacao_destinatarios text[], comunicacao_assunto text, comunicacao_corpo text, comunicado_por uuid, comunicado_em timestamptz,
 UNIQUE(obrigacao_id,programacao_sei), UNIQUE(obrigacao_id,comprovante_sei),
 CHECK((pago_em IS NULL AND comprovante_sei IS NULL AND comprovante_link IS NULL AND data_pagamento IS NULL AND pago_por IS NULL AND decisao_pagamento_id IS NULL) OR (pago_em IS NOT NULL AND comprovante_sei IS NOT NULL AND comprovante_link IS NOT NULL AND data_pagamento IS NOT NULL AND pago_por IS NOT NULL AND decisao_pagamento_id IS NOT NULL)),
 CHECK((comunicado_em IS NULL AND comunicacao_sei IS NULL AND comunicacao_link IS NULL AND comunicacao_data IS NULL AND comunicacao_destinatarios IS NULL AND comunicacao_assunto IS NULL AND comunicacao_corpo IS NULL AND comunicado_por IS NULL) OR (comunicado_em IS NOT NULL AND comunicacao_sei IS NOT NULL AND comunicacao_link IS NOT NULL AND comunicacao_data IS NOT NULL AND cardinality(comunicacao_destinatarios)>0 AND comunicacao_assunto IS NOT NULL AND comunicacao_corpo IS NOT NULL AND comunicado_por IS NOT NULL))
);
CREATE INDEX piso_p4_pagamentos_comp_idx ON public.piso_p4_pagamentos(competencia_id);
CREATE INDEX piso_p4_pagamentos_sub_idx ON public.piso_p4_pagamentos(subempenho_id);
ALTER TABLE public.piso_p4_pagamentos ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.piso_p4_pagamentos FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.piso_p4_pagamentos TO authenticated,service_role;
CREATE POLICY "piso p4 eventos read" ON public.piso_p4_pagamentos FOR SELECT TO authenticated USING(public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]));

CREATE OR REPLACE FUNCTION public.piso_p4_evidencia_valida(p_sei text,p_link text,p_data date)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT COALESCE(btrim(p_sei) ~ '^[0-9]{1,20}$' AND btrim(p_link) ~* '^https://([a-z0-9-]+\.)+[a-z0-9-]+(:[0-9]+)?([/?#][^[:space:]]*)?$' AND p_data IS NOT NULL AND p_data<=current_date,false)
$$;
REVOKE ALL ON FUNCTION public.piso_p4_evidencia_valida(text,text,date) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_evidencia_valida(text,text,date) TO authenticated;

-- Se uma matriz passar a exigir assinaturas, não contorná-la pelo novo livro.
CREATE OR REPLACE FUNCTION public.piso_p4_evento_validar_matriz()
RETURNS void LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM public.piso_assinatura_matriz WHERE tipo_documento IN ('programacao_pagamento','comprovante_pagamento') AND opcional IS NOT TRUE) THEN
   RAISE EXCEPTION 'A matriz passou a exigir assinaturas de pagamento; adapte a conferência antes de registrar novos eventos.' USING ERRCODE='23514';
 END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_evento_validar_matriz() FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_programar(p_subempenho uuid,p_decisao text,p_valor numeric,p_sei text,p_link text,p_data date)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE s public.piso_subempenhos%ROWTYPE; c public.piso_competencias%ROWTYPE; v jsonb; limite numeric; usado numeric; evento uuid;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Perfil operacional obrigatório.' USING ERRCODE='42501'; END IF;
 IF current_setting('transaction_isolation')<>'read committed' OR p_valor IS NULL OR p_valor<=0 OR p_valor<>round(p_valor,2) OR NOT public.piso_p4_evidencia_valida(p_sei,p_link,p_data) THEN RAISE EXCEPTION 'Informe programação, valor e evidência válidos.' USING ERRCODE='23514'; END IF;
 SELECT * INTO s FROM public.piso_subempenhos WHERE id=p_subempenho;
 IF NOT FOUND THEN RAISE EXCEPTION 'Subempenho não localizado.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=s.competencia_id FOR UPDATE;
 SELECT * INTO s FROM public.piso_subempenhos WHERE id=p_subempenho AND competencia_id=c.id;
 IF NOT FOUND OR c.status='encerrada' OR s.valor IS NULL OR s.valor<=0 THEN RAISE EXCEPTION 'Cadeia indisponível.' USING ERRCODE='23514'; END IF;
 v:=public.piso_p4_cobertura(c);
 IF v IS NULL OR v->>'decisao_id' IS DISTINCT FROM p_decisao OR v->>'municipal_vigente' IS DISTINCT FROM 'true' OR NOT public.piso_p4_etapas_prontas(c,ARRAY[4,5,6]) THEN RAISE EXCEPTION 'Cobertura ou etapas financeiras não vigentes.' USING ERRCODE='23514'; END IF;
 PERFORM public.piso_p4_evento_validar_matriz();
 -- A conclusão da etapa 6 é revalidada pela cadeia documental, não somente por um flag.
 IF (SELECT count(DISTINCT d.tipo) FROM public.piso_documentos d WHERE d.obrigacao_id=s.obrigacao_id AND d.subempenho_id IS NOT DISTINCT FROM CASE WHEN s.legado THEN NULL ELSE s.id END AND d.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND public.piso_p4_doc_completo(d.id) AND (d.tipo<>'aviso_liquidacao' OR (SELECT e.acao FROM public.piso_encaminhamentos e WHERE e.documento_id=d.id ORDER BY e.ocorrido_em DESC,e.id DESC LIMIT 1)='encaminhado'))<>3 THEN RAISE EXCEPTION 'Cadeia de subempenho incompleta.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_obrigacoes o WHERE o.id=s.obrigacao_id AND COALESCE(o.valor_pago,0)<>(SELECT COALESCE(sum(e.valor),0) FROM public.piso_p4_pagamentos e WHERE e.obrigacao_id=o.id AND e.pago_em IS NOT NULL)) THEN RAISE EXCEPTION 'Pagamento histórico não conciliado.' USING ERRCODE='23514'; END IF;
 SELECT COALESCE(sum(valor),0) INTO usado FROM public.piso_p4_pagamentos WHERE subempenho_id=s.id;
 IF usado+p_valor>s.valor THEN RAISE EXCEPTION 'Programações excedem o subempenho.' USING ERRCODE='23514'; END IF;
 limite:=(v->'distribuicao'->s.participante_id::text->>'autorizado')::numeric;
 SELECT COALESCE(sum(valor),0) INTO usado FROM public.piso_p4_pagamentos WHERE participante_id=s.participante_id;
 IF limite IS NULL OR usado+p_valor>limite THEN RAISE EXCEPTION 'Programações excedem a cobertura institucional.' USING ERRCODE='23514'; END IF;
 INSERT INTO public.piso_p4_pagamentos(competencia_id,obrigacao_id,subempenho_id,participante_id,decisao_id,valor,programacao_sei,programacao_link,programacao_data,programado_por)
 VALUES(c.id,s.obrigacao_id,s.id,s.participante_id,p_decisao,p_valor,btrim(p_sei),btrim(p_link),p_data,auth.uid()) RETURNING id INTO evento;
 RETURN evento;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_programar(uuid,text,numeric,text,text,date) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_programar(uuid,text,numeric,text,text,date) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_confirmar_pagamento(p_evento uuid,p_decisao text,p_sei text,p_link text,p_data date)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE e public.piso_p4_pagamentos%ROWTYPE; c public.piso_competencias%ROWTYPE; v jsonb; limite numeric; total numeric; ultima date; sub numeric;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Perfil operacional obrigatório.' USING ERRCODE='42501'; END IF;
 IF current_setting('transaction_isolation')<>'read committed' OR NOT public.piso_p4_evidencia_valida(p_sei,p_link,p_data) THEN RAISE EXCEPTION 'Comprovante e data válidos obrigatórios.' USING ERRCODE='23514'; END IF;
 SELECT * INTO e FROM public.piso_p4_pagamentos WHERE id=p_evento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Programação não localizada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=e.competencia_id FOR UPDATE;
 SELECT * INTO e FROM public.piso_p4_pagamentos WHERE id=p_evento FOR UPDATE;
 IF e.pago_em IS NOT NULL OR c.status='encerrada' THEN RAISE EXCEPTION 'Evento já pago ou competência encerrada.' USING ERRCODE='23514'; END IF;
 v:=public.piso_p4_cobertura(c);
 IF v IS NULL OR v->>'decisao_id' IS DISTINCT FROM p_decisao OR v->>'municipal_vigente' IS DISTINCT FROM 'true' OR NOT public.piso_p4_etapas_prontas(c,ARRAY[4,5,6]) THEN RAISE EXCEPTION 'Cobertura ou etapas financeiras não vigentes.' USING ERRCODE='23514'; END IF;
 PERFORM public.piso_p4_evento_validar_matriz();
 limite:=(v->'distribuicao'->e.participante_id::text->>'autorizado')::numeric;
 SELECT COALESCE(sum(valor),0) INTO total FROM public.piso_p4_pagamentos WHERE participante_id=e.participante_id AND pago_em IS NOT NULL;
 IF limite IS NULL OR total+e.valor>limite THEN RAISE EXCEPTION 'Pagamento excede a cobertura institucional.' USING ERRCODE='23514'; END IF;
 SELECT valor INTO sub FROM public.piso_subempenhos WHERE id=e.subempenho_id AND obrigacao_id=e.obrigacao_id AND participante_id=e.participante_id AND competencia_id=c.id;
 SELECT COALESCE(sum(valor),0) INTO total FROM public.piso_p4_pagamentos WHERE subempenho_id=e.subempenho_id AND pago_em IS NOT NULL;
 IF sub IS NULL OR total+e.valor>sub THEN RAISE EXCEPTION 'Pagamento excede o subempenho.' USING ERRCODE='23514'; END IF;
 UPDATE public.piso_p4_pagamentos SET comprovante_sei=btrim(p_sei),comprovante_link=btrim(p_link),data_pagamento=p_data,pago_por=auth.uid(),pago_em=now(),decisao_pagamento_id=p_decisao WHERE id=e.id;
 SELECT sum(valor),max(data_pagamento) INTO total,ultima FROM public.piso_p4_pagamentos WHERE obrigacao_id=e.obrigacao_id AND pago_em IS NOT NULL;
 UPDATE public.piso_obrigacoes SET valor_pago=total,data_pagamento=ultima WHERE id=e.obrigacao_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Agregado da NE não confirmado.' USING ERRCODE='23514'; END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_confirmar_pagamento(uuid,text,text,text,date) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_confirmar_pagamento(uuid,text,text,text,date) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_comunicar(p_evento uuid,p_decisao text,p_sei text,p_link text,p_data date,p_destinatarios text[],p_assunto text,p_corpo text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE e public.piso_p4_pagamentos%ROWTYPE; c public.piso_competencias%ROWTYPE; v jsonb;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Perfil operacional obrigatório.' USING ERRCODE='42501'; END IF;
 IF current_setting('transaction_isolation')<>'read committed' OR NOT public.piso_p4_evidencia_valida(p_sei,p_link,p_data) OR COALESCE(cardinality(p_destinatarios),0)=0 OR EXISTS(SELECT 1 FROM unnest(p_destinatarios) x WHERE x IS NULL OR x !~* '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$') OR NULLIF(btrim(p_assunto),'') IS NULL OR NULLIF(btrim(p_corpo),'') IS NULL THEN RAISE EXCEPTION 'Informe evidência e conteúdo da comunicação efetivamente enviada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO e FROM public.piso_p4_pagamentos WHERE id=p_evento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Programação não localizada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=e.competencia_id FOR UPDATE;
 SELECT * INTO e FROM public.piso_p4_pagamentos WHERE id=p_evento FOR UPDATE;
 v:=public.piso_p4_cobertura(c);
 IF e.comunicado_em IS NOT NULL OR c.status='encerrada' OR v IS NULL OR v->>'decisao_id' IS DISTINCT FROM p_decisao OR v->>'municipal_vigente' IS DISTINCT FROM 'true' OR NOT public.piso_p4_etapas_prontas(c,ARRAY[4,5,6]) THEN RAISE EXCEPTION 'Comunicação já registrada ou cobertura indisponível.' USING ERRCODE='23514'; END IF;
 UPDATE public.piso_p4_pagamentos SET comunicacao_sei=btrim(p_sei),comunicacao_link=btrim(p_link),comunicacao_data=p_data,comunicacao_destinatarios=p_destinatarios,comunicacao_assunto=btrim(p_assunto),comunicacao_corpo=btrim(p_corpo),comunicado_por=auth.uid(),comunicado_em=now() WHERE id=e.id;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_comunicar(uuid,text,text,text,date,text[],text,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_comunicar(uuid,text,text,text,date,text[],text,text) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_eventos_prontos(p_competencia uuid,p_comunicacao boolean)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.piso_p4_pagamentos WHERE competencia_id=p_competencia)
 AND NOT EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.competencia_id=p_competencia AND s.valor>0 AND s.valor IS DISTINCT FROM (SELECT COALESCE(sum(e.valor),0) FROM public.piso_p4_pagamentos e WHERE e.subempenho_id=s.id AND CASE WHEN p_comunicacao THEN e.comunicado_em IS NOT NULL ELSE e.pago_em IS NOT NULL END))
$$;
REVOKE ALL ON FUNCTION public.piso_p4_eventos_prontos(uuid,boolean) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_eventos_prontos(uuid,boolean) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p4_estado(p_competencia uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE; v jsonb;
BEGIN
 SELECT * INTO c FROM public.piso_competencias WHERE id=p_competencia;
 IF NOT FOUND OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RETURN NULL; END IF;
 v:=public.piso_p4_cobertura(c);
 RETURN jsonb_build_object('integrada',true,'vigente',v IS NOT NULL,'cobertura',v,'disponibilidade_vigente',public.piso_p4_manifestacao_vigente(c),'motivos_reconferencia',to_jsonb(public.piso_p5_motivos(c)),'eventos',COALESCE((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.programado_em,e.id) FROM public.piso_p4_pagamentos e WHERE e.competencia_id=p_competencia),'[]'::jsonb));
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_estado(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_estado(uuid) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p4_etapas_prontas(c public.piso_competencias, requisitos integer[])
RETURNS boolean LANGUAGE sql IMMUTABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT NOT EXISTS(SELECT 1 FROM unnest(requisitos) n WHERE c.etapas_concluidas->>n::text IS DISTINCT FROM 'true' OR n=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[])))
$$;
REVOKE ALL ON FUNCTION public.piso_p4_etapas_prontas(public.piso_competencias,integer[]) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_etapas_prontas(public.piso_competencias,integer[]) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p4_doc_completo(p_documento uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.id=p_documento AND NULLIF(btrim(d.numero_sei),'') IS NOT NULL AND d.link_sei ~ '^https://' AND d.data_documento IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.piso_assinatura_matriz m WHERE m.tipo_documento=d.tipo AND NOT m.opcional AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas s WHERE s.documento_id=d.id AND s.slot=m.slot_key)))
$$;
REVOKE ALL ON FUNCTION public.piso_p4_doc_completo(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_doc_completo(uuid) TO authenticated,service_role;

CREATE OR REPLACE FUNCTION public.piso_p1b_guarda_competencia()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE anterior jsonb; pedido jsonb; situacao text; pdf public.piso_arquivos%ROWTYPE; bloqueio boolean:=false; n integer; mudou boolean; confirmado boolean; cobertura jsonb;
BEGIN
 IF TG_OP='DELETE' THEN
   IF OLD.portaria_conferencia->>'bloqueio_financeiro'='true' THEN RAISE EXCEPTION 'Preserve a competência excepcional e seu histórico.' USING ERRCODE='23514'; END IF;
   RETURN OLD;
 END IF;
 IF TG_OP='INSERT' THEN
   IF NEW.tipo_parcela<>'decimo_terceiro' AND NEW.etapas_concluidas->>'2'='true' AND NEW.valor_homologado IS NULL THEN RAISE EXCEPTION 'Conferência federal ausente.' USING ERRCODE='23514'; END IF;
   IF NEW.portaria_conferencia IS NOT NULL THEN RAISE EXCEPTION 'Registre a conferência depois de cadastrar a competência.' USING ERRCODE='23514'; END IF;
   RETURN NEW;
 END IF;
 anterior:=OLD.portaria_conferencia;
 bloqueio:=COALESCE(anterior->>'bloqueio_financeiro'='true',false);
 IF bloqueio AND NEW.tipo_parcela IS DISTINCT FROM OLD.tipo_parcela THEN RAISE EXCEPTION 'Tipo da competência excepcional protegido.' USING ERRCODE='23514'; END IF;
 IF NEW.portaria_conferencia IS DISTINCT FROM anterior THEN
   pedido:=NEW.portaria_conferencia;
   IF OLD.status='encerrada' OR NEW.tipo_parcela='decimo_terceiro' OR auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Conferência federal restrita a ACP/Admin em competência mensal aberta.' USING ERRCODE='42501'; END IF;
   IF pedido IS NULL OR jsonb_typeof(pedido)<>'object' OR (pedido - 'situacao' - 'arquivo_id') <> '{}'::jsonb OR COALESCE(pedido->>'situacao','') NOT IN ('pendente','localizado','nao_relacionado') THEN RAISE EXCEPTION 'Pedido de conferência inválido; não informe autoria ou autorização.' USING ERRCODE='23514'; END IF;
   situacao:=pedido->>'situacao';
   IF situacao<>'pendente' THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     IF NOT FOUND OR pdf.id::text IS DISTINCT FROM pedido->>'arquivo_id' OR NOT (lower(COALESCE(pdf.mime,'')) LIKE '%pdf%' OR lower(COALESCE(pdf.nome_original,'')) LIKE '%.pdf') OR NULLIF(btrim(NEW.portaria_gm_numero),'') IS NULL OR NEW.portaria_gm_data_ato IS NULL OR NEW.portaria_gm_data_publicacao IS NULL OR NOT public.piso_url_dou_valida(NEW.portaria_gm_url_dou) THEN RAISE EXCEPTION 'Confira o PDF mais recente, número, datas e URL oficial.' USING ERRCODE='23514'; END IF;
     IF situacao='nao_relacionado' AND (NEW.valor_homologado IS NOT NULL OR NEW.desconto_saldo IS NOT NULL OR NEW.acerto_contas IS NOT NULL OR NEW.valor_transferido IS NOT NULL) THEN RAISE EXCEPTION 'Ausência não pode substituir valores oficiais registrados.' USING ERRCODE='23514'; END IF;
     IF situacao='localizado' AND (NEW.valor_homologado IS NULL OR NEW.desconto_saldo IS NULL OR NEW.acerto_contas IS NULL OR NEW.valor_transferido IS NULL) THEN RAISE EXCEPTION 'Confira os quatro valores oficiais antes de registrar município localizado.' USING ERRCODE='23514'; END IF;
   END IF;
   bloqueio:=bloqueio OR situacao='nao_relacionado' OR (situacao='localizado' AND NEW.valor_transferido<NEW.valor_apurado_investsus);
   NEW.portaria_conferencia:=jsonb_build_object('situacao',situacao,'bloqueio_financeiro',bloqueio,'arquivo_id',CASE WHEN situacao<>'pendente' THEN pdf.id END,'sha256',CASE WHEN situacao<>'pendente' THEN pdf.sha256 END,'publicacao',public.piso_p1b_publicacao(NEW),'conferido_por',auth.uid(),'conferido_em',now());
   IF OLD.etapas_concluidas->>'2'='true' AND NOT (2=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))) THEN NEW.etapas_reconferir:=array_append(COALESCE(NEW.etapas_reconferir,'{}'::integer[]),2); END IF;
 ELSIF anterior IS NOT NULL AND (public.piso_p1b_publicacao(NEW) IS DISTINCT FROM public.piso_p1b_publicacao(OLD) OR (NEW.valor_homologado,NEW.desconto_saldo,NEW.acerto_contas,NEW.valor_transferido) IS DISTINCT FROM (OLD.valor_homologado,OLD.desconto_saldo,OLD.acerto_contas,OLD.valor_transferido)) THEN
   NEW.portaria_conferencia:=anterior || jsonb_build_object('situacao','pendente','invalidado_em',now());
   IF OLD.etapas_concluidas->>'2'='true' AND NOT (2=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))) THEN NEW.etapas_reconferir:=array_append(COALESCE(NEW.etapas_reconferir,'{}'::integer[]),2); END IF;
 END IF;
 bloqueio:=bloqueio OR COALESCE(NEW.portaria_conferencia->>'bloqueio_financeiro'='true',false);
 IF bloqueio AND NEW.id IS DISTINCT FROM OLD.id THEN RAISE EXCEPTION 'Identidade da competência excepcional protegida.' USING ERRCODE='23514'; END IF;
 IF bloqueio THEN
   cobertura:=public.piso_p4_cobertura(NEW);
   IF NEW.status='encerrada' AND OLD.status IS DISTINCT FROM NEW.status AND (cobertura IS NULL OR cobertura->>'municipal_vigente' IS DISTINCT FROM 'true' OR (cobertura->>'saldo_nao_coberto')::numeric<>0 OR NOT public.piso_p4_etapas_prontas(NEW,ARRAY[1,2,3,4,5,6,7,8,9]) OR EXISTS(SELECT 1 FROM jsonb_each(cobertura->'distribuicao') x WHERE (x.value->>'pago')::numeric IS DISTINCT FROM (x.value->>'devido')::numeric)) THEN RAISE EXCEPTION 'Encerramento excepcional exige quitação integral e cobertura vigente.' USING ERRCODE='23514'; END IF;
 END IF;
 FOR n IN 2..10 LOOP
   mudou:=NEW.etapas_concluidas->>n::text='true' AND (OLD.etapas_concluidas->>n::text IS DISTINCT FROM 'true' OR (n=ANY(COALESCE(OLD.etapas_reconferir,'{}'::integer[])) AND NOT n=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[]))));
   IF mudou IS NOT TRUE THEN CONTINUE; END IF;
   IF n=2 AND NEW.tipo_parcela='mensal' AND (bloqueio OR (NEW.valor_transferido IS NOT NULL AND NEW.valor_apurado_investsus IS NOT NULL AND NEW.valor_transferido<NEW.valor_apurado_investsus)) AND (NOT bloqueio OR NOT public.piso_p4_manifestacao_vigente(NEW)) THEN RAISE EXCEPTION 'Registre a disponibilidade na Etapa 2 após conferir a publicação.' USING ERRCODE='23514'; END IF;
   IF bloqueio AND n IN (4,5,6,7,8,9,10) THEN
     IF cobertura IS NULL OR cobertura->>'municipal_vigente' IS DISTINCT FROM 'true' OR (n<>4 AND cobertura->>'etapa4_vigente' IS DISTINCT FROM 'true') THEN RAISE EXCEPTION 'Etapa financeira excepcional exige disponibilidade confirmada e atos municipais concluídos.' USING ERRCODE='23514'; END IF;
     IF n=4 AND cobertura->>'credito_documentado' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Confira a evidência de crédito quando houver, sem preencher valores fictícios.' USING ERRCODE='23514'; END IF;
     IF n IN (9,10) AND (cobertura->>'saldo_nao_coberto')::numeric<>0 THEN RAISE EXCEPTION 'Cobertura parcial não permite anulação definitiva nem encerramento.' USING ERRCODE='23514'; END IF;
     IF n IN (6,7,8,9,10) AND NOT public.piso_p4_etapas_prontas(NEW,ARRAY[4,5]) THEN RAISE EXCEPTION 'Etapas financeiras anteriores pendentes.' USING ERRCODE='23514'; END IF;
     IF n IN (7,8,9,10) AND NOT public.piso_p4_etapas_prontas(NEW,ARRAY[6]) THEN RAISE EXCEPTION 'Subempenho pendente.' USING ERRCODE='23514'; END IF;
     IF n IN (6,7,9) AND EXISTS(SELECT 1 FROM jsonb_each(cobertura->'distribuicao') x WHERE (x.value->>'subempenhado')::numeric IS DISTINCT FROM (x.value->>'autorizado')::numeric OR (n IN (7,9) AND (x.value->>'pago')::numeric IS DISTINCT FROM (x.value->>'autorizado')::numeric)) THEN RAISE EXCEPTION 'Totais executados não correspondem à cobertura institucional.' USING ERRCODE='23514'; END IF;
     IF n IN (7,9) AND NOT public.piso_p4_eventos_prontos(NEW.id,false) THEN RAISE EXCEPTION 'Pagamentos documentados por evento pendentes.' USING ERRCODE='23514'; END IF;
     IF n IN (8,9) AND NOT public.piso_p4_eventos_prontos(NEW.id,true) THEN RAISE EXCEPTION 'Comunicações documentadas por evento pendentes.' USING ERRCODE='23514'; END IF;
   END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND NEW.portaria_conferencia->>'situacao'='pendente' THEN RAISE EXCEPTION 'Conferência da publicação pendente.' USING ERRCODE='23514'; END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND NEW.portaria_conferencia->>'situacao'='localizado' THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     confirmado:=FOUND AND NEW.portaria_conferencia->>'arquivo_id'=pdf.id::text AND NEW.portaria_conferencia->>'sha256'=pdf.sha256 AND NEW.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(NEW) AND NEW.valor_homologado IS NOT NULL AND NEW.desconto_saldo IS NOT NULL AND NEW.acerto_contas IS NOT NULL AND NEW.valor_transferido IS NOT NULL;
     IF confirmado IS NOT TRUE THEN RAISE EXCEPTION 'Reconferir os valores e a publicação vigente.' USING ERRCODE='23514'; END IF;
   END IF;
   IF n=2 AND NEW.tipo_parcela<>'decimo_terceiro' AND (NEW.valor_homologado IS NULL OR NEW.portaria_conferencia->>'situacao'='nao_relacionado') THEN
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     confirmado:=FOUND AND NEW.portaria_conferencia->>'situacao'='nao_relacionado' AND bloqueio AND NEW.portaria_conferencia->>'arquivo_id'=pdf.id::text AND NEW.portaria_conferencia->>'sha256'=pdf.sha256 AND NEW.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(NEW) AND NEW.valor_apurado_investsus IS NOT NULL AND NEW.valor_homologado IS NULL AND NEW.desconto_saldo IS NULL AND NEW.acerto_contas IS NULL AND NEW.valor_transferido IS NULL;
     IF confirmado IS NOT TRUE THEN RAISE EXCEPTION 'Conclua a conferência da publicação vigente; ausência de valor não é confirmação.' USING ERRCODE='23514'; END IF;
   END IF;
 END LOOP;
 RETURN NEW;
END;
$$;
CREATE OR REPLACE FUNCTION public.piso_derivar_valor_obrigacao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE devido numeric; homologado numeric; total numeric; situacao text; comp uuid;
  pendentes integer; quantidade integer; outras integer; subs numeric; total_sub numeric; qtd_sub integer; pend_sub integer;
  v_comp public.piso_competencias%ROWTYPE; cobertura jsonb; limite numeric;
  reconciliado boolean; mudou boolean; manutencao boolean := current_user IN ('postgres','supabase_admin');
BEGIN
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||NEW.participante_id::text,0));
  SELECT p.valor_devido,c.valor_homologado,c.status,c.id INTO devido,homologado,situacao,comp
    FROM public.piso_participantes p JOIN public.piso_competencias c ON c.id=p.competencia_id
    WHERE p.id=NEW.participante_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Participante não encontrado.' USING ERRCODE='23503'; END IF;
  IF TG_OP='UPDATE' AND NEW.participante_id IS DISTINCT FROM OLD.participante_id THEN
    RAISE EXCEPTION 'Não é permitido mover uma nota entre instituições.';
  END IF;
  IF situacao='encerrada' THEN RAISE EXCEPTION 'Competência encerrada.' USING ERRCODE='42501'; END IF;
  mudou := TG_OP='INSERT' OR NEW.valor_aplicado IS DISTINCT FROM OLD.valor_aplicado
    OR NEW.alocacao_manual IS DISTINCT FROM OLD.alocacao_manual OR NEW.valor_empenhado IS DISTINCT FROM OLD.valor_empenhado;
  IF TG_OP='UPDATE' AND NOT manutencao AND COALESCE(auth.role(),'')<>'service_role'
    AND NEW.valor_a_liquidar IS DISTINCT FROM OLD.valor_a_liquidar THEN
    RAISE EXCEPTION 'O valor a liquidar é derivado e não pode ser alterado diretamente.' USING ERRCODE='42501';
  END IF;
  SELECT count(*) INTO outras FROM public.piso_obrigacoes o
    WHERE o.participante_id=NEW.participante_id AND o.id<>NEW.id;
  IF mudou THEN
    -- O antigo campo valor_aplicado é histórico; não limita o registro.
    SELECT COALESCE(sum(s.valor),0) INTO subs FROM public.piso_subempenhos s WHERE s.obrigacao_id=NEW.id;
    IF greatest(subs,COALESCE(NEW.valor_pago,0))>COALESCE(NEW.valor_empenhado,0) THEN
      RAISE EXCEPTION 'A NE não pode ser inferior ao subempenhado ou pago.' USING ERRCODE='23514';
    END IF;
  END IF;
  SELECT * INTO v_comp FROM public.piso_competencias WHERE id=comp FOR NO KEY UPDATE;
  IF v_comp.portaria_conferencia->>'bloqueio_financeiro'='true' THEN
    cobertura:=public.piso_p4_cobertura(v_comp);
    limite:=(cobertura->'distribuicao'->NEW.participante_id::text->>'autorizado')::numeric;
    IF limite IS NULL OR cobertura->>'municipal_vigente' IS DISTINCT FROM 'true' OR cobertura->>'etapa4_vigente' IS DISTINCT FROM 'true' THEN
      NEW.valor_a_liquidar:=CASE WHEN TG_OP='UPDATE' THEN OLD.valor_a_liquidar ELSE NULL END;
    ELSE
      SELECT COALESCE(sum(s.valor),0),count(*) FILTER(WHERE s.valor IS NULL) INTO total_sub,pend_sub FROM public.piso_subempenhos s WHERE s.participante_id=NEW.participante_id;
      IF total_sub=limite AND pend_sub=0 THEN
        SELECT COALESCE(sum(s.valor),0) INTO NEW.valor_a_liquidar FROM public.piso_subempenhos s WHERE s.obrigacao_id=NEW.id;
      ELSE NEW.valor_a_liquidar:=NULL;
      END IF;
    END IF;
    RETURN NEW;
  END IF;
  SELECT COALESCE(sum(p.valor_devido),0), count(*) FILTER(WHERE p.valor_devido IS NULL), count(*)
    INTO total,pendentes,quantidade FROM public.piso_participantes p WHERE p.competencia_id=comp AND NOT p.sem_elegiveis;
  reconciliado := homologado IS NOT NULL AND quantidade>0 AND pendentes=0 AND abs(total-homologado)<=0.02;
  SELECT COALESCE(sum(s.valor),0),count(*),count(*) FILTER (WHERE s.valor IS NULL)
    INTO total_sub,qtd_sub,pend_sub FROM public.piso_subempenhos s WHERE s.participante_id=NEW.participante_id;
  IF reconciliado AND qtd_sub>0 AND pend_sub=0 AND total_sub=devido THEN
    SELECT COALESCE(sum(s.valor),0) INTO NEW.valor_a_liquidar FROM public.piso_subempenhos s WHERE s.obrigacao_id=NEW.id;
  ELSE
    NEW.valor_a_liquidar := CASE WHEN reconciliado THEN CASE WHEN NEW.alocacao_manual OR outras>0 THEN NULL ELSE devido END ELSE NULL END;
  END IF;
  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.piso_sincronizar_obrigacoes_conciliadas(p_comp uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE homologado numeric; situacao text; total numeric; pendentes integer; quantidade integer;
BEGIN
  SELECT c.valor_homologado,c.status INTO homologado,situacao FROM public.piso_competencias c WHERE c.id=p_comp;
  IF NOT FOUND OR situacao='encerrada' THEN RETURN; END IF;
  IF EXISTS(SELECT 1 FROM public.piso_competencias c WHERE c.id=p_comp AND c.portaria_conferencia->>'bloqueio_financeiro'='true') THEN
    UPDATE public.piso_obrigacoes o SET valor_a_liquidar=o.valor_a_liquidar FROM public.piso_participantes p WHERE o.participante_id=p.id AND p.competencia_id=p_comp;
    RETURN;
  END IF;
  IF homologado IS NULL THEN RETURN; END IF;
  SELECT COALESCE(sum(p.valor_devido),0),count(*) FILTER(WHERE p.valor_devido IS NULL),count(*)
    INTO total,pendentes,quantidade FROM public.piso_participantes p WHERE p.competencia_id=p_comp AND NOT p.sem_elegiveis;
  IF quantidade=0 OR pendentes>0 OR abs(total-homologado)>0.02 THEN RETURN; END IF;
  UPDATE public.piso_obrigacoes o SET valor_a_liquidar=CASE WHEN EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id)
      AND NOT EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id AND s.valor IS NULL)
      AND (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.participante_id=p.id)=p.valor_devido
    THEN (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)
    ELSE CASE WHEN o.alocacao_manual OR EXISTS(SELECT 1 FROM public.piso_obrigacoes outra WHERE outra.participante_id=p.id AND outra.id<>o.id) THEN NULL ELSE p.valor_devido END END
  FROM public.piso_participantes p WHERE o.participante_id=p.id AND p.competencia_id=p_comp AND NOT p.sem_elegiveis
    AND o.valor_a_liquidar IS DISTINCT FROM CASE WHEN EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id)
      AND NOT EXISTS (SELECT 1 FROM public.piso_subempenhos s WHERE s.participante_id=p.id AND s.valor IS NULL)
      AND (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.participante_id=p.id)=p.valor_devido
    THEN (SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)
    ELSE CASE WHEN o.alocacao_manual OR EXISTS(SELECT 1 FROM public.piso_obrigacoes outra WHERE outra.participante_id=p.id AND outra.id<>o.id) THEN NULL ELSE p.valor_devido END END;
END;
$function$;
CREATE OR REPLACE FUNCTION public.piso_validar_subempenho()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE o record; soma numeric; total_instituicao numeric; total_homologado numeric; homologado numeric; pendentes integer; devido numeric; pid uuid; oid uuid; cid uuid; situacao text; origem record;
  v_comp public.piso_competencias%ROWTYPE; cobertura jsonb; excepcional boolean; limite numeric;
BEGIN
  pid:=CASE WHEN TG_OP='DELETE' THEN OLD.participante_id ELSE NEW.participante_id END;
  oid:=CASE WHEN TG_OP='DELETE' THEN OLD.obrigacao_id ELSE NEW.obrigacao_id END;
  cid:=CASE WHEN TG_OP='DELETE' THEN OLD.competencia_id ELSE NEW.competencia_id END;
  PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||pid::text,0));
  SELECT ob.*,p.competencia_id AS comp_id,c.status AS situacao_comp INTO o
    FROM public.piso_obrigacoes ob JOIN public.piso_participantes p ON p.id=ob.participante_id
    JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE ob.id=oid;
  IF NOT FOUND OR o.participante_id<>pid OR o.comp_id<>cid THEN RAISE EXCEPTION 'Subempenho fora do escopo da nota.' USING ERRCODE='23514'; END IF;
  IF o.situacao_comp='encerrada' THEN RAISE EXCEPTION 'Competência encerrada.' USING ERRCODE='42501'; END IF;
  IF TG_OP='DELETE' THEN
    IF EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.subempenho_id=OLD.id OR (OLD.legado AND d.obrigacao_id=OLD.obrigacao_id AND d.subempenho_id IS NULL AND d.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho'))) THEN RAISE EXCEPTION 'Utilize a exclusão auditada da solicitação.'; END IF;
    IF COALESCE(o.valor_pago,0)>0 OR o.data_pagamento IS NOT NULL OR o.data_programacao IS NOT NULL OR COALESCE(o.valor_anulado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo IN ('programacao_pagamento','comprovante_pagamento','solicitacao_anulacao','aviso_anulacao')) THEN RAISE EXCEPTION 'NE com pagamento ou anulação vinculados; preserve o histórico.'; END IF;
    IF COALESCE(o.valor_pago,0)>(SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.id<>OLD.id) THEN
      RAISE EXCEPTION 'A remoção deixaria o subempenho abaixo do valor pago.' USING ERRCODE='23514';
    END IF;
    RETURN OLD;
  END IF;
  IF TG_OP='UPDATE' THEN
    IF (NEW.id,NEW.competencia_id,NEW.participante_id,NEW.legado,NEW.sequencia) IS DISTINCT FROM (OLD.id,OLD.competencia_id,OLD.participante_id,OLD.legado,OLD.sequencia) THEN
      RAISE EXCEPTION 'Identidade da solicitação de subempenho é imutável.';
    END IF;
    IF NEW.obrigacao_id IS DISTINCT FROM OLD.obrigacao_id THEN
      SELECT * INTO origem FROM public.piso_obrigacoes WHERE id=OLD.obrigacao_id;
      IF NOT FOUND OR origem.participante_id<>pid THEN RAISE EXCEPTION 'Nota de origem fora da instituição.'; END IF;
      IF COALESCE(origem.valor_pago,0)>0 OR origem.data_pagamento IS NOT NULL OR origem.data_programacao IS NOT NULL OR COALESCE(origem.valor_anulado,0)>0
        OR COALESCE(o.valor_pago,0)>0 OR o.data_pagamento IS NOT NULL OR o.data_programacao IS NOT NULL OR COALESCE(o.valor_anulado,0)>0
        OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id IN (OLD.obrigacao_id,NEW.obrigacao_id) AND d.tipo IN ('programacao_pagamento','comprovante_pagamento','solicitacao_anulacao','aviso_anulacao')) THEN
        RAISE EXCEPTION 'Não é possível trocar a NE após registro de pagamento ou anulação.';
      END IF;
      -- Número sequencial pertence à nota; converte legado somente na troca.
      SELECT COALESCE(max(sub.sequencia),0)+1 INTO NEW.sequencia FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=NEW.obrigacao_id;
      NEW.legado:=false;
    END IF;
  END IF;
  IF TG_OP='INSERT' AND EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.valor IS NULL) THEN
    RAISE EXCEPTION 'Informe o valor das solicitações existentes antes de cadastrar outra.';
  END IF;
  IF NOT NEW.legado AND (o.valor_empenhado IS NULL OR NOT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo='nota_empenho' AND d.numero IS NOT NULL AND d.numero_sei IS NOT NULL AND d.data_documento IS NOT NULL AND d.link_sei IS NOT NULL)) THEN
    RAISE EXCEPTION 'Registre a nota de empenho antes de cadastrar subempenho.';
  END IF;
  -- Validação da execução: vinculação à NE, saldo da própria NE e limite da instituição.
  SELECT p.valor_devido,c.valor_homologado INTO devido,homologado
    FROM public.piso_participantes p JOIN public.piso_competencias c ON c.id=p.competencia_id WHERE p.id=pid;
  SELECT COALESCE(sum(p.valor_devido),0),count(*) FILTER(WHERE p.valor_devido IS NULL)
    INTO total_homologado,pendentes FROM public.piso_participantes p WHERE p.competencia_id=cid AND NOT p.sem_elegiveis;
  SELECT COALESCE(sum(s.valor),0) INTO soma FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.id<>NEW.id;
  IF TG_OP='UPDATE' AND COALESCE(o.valor_pago,0)>soma+COALESCE(NEW.valor,0) THEN
    RAISE EXCEPTION 'O subempenho não pode ser inferior ao pagamento já registrado.' USING ERRCODE='23514';
  END IF;
  IF NEW.valor IS NULL THEN RETURN NEW; END IF;
  SELECT * INTO v_comp FROM public.piso_competencias WHERE id=cid FOR NO KEY UPDATE;
  excepcional:=v_comp.portaria_conferencia->>'bloqueio_financeiro'='true';
  IF excepcional THEN
    cobertura:=public.piso_p4_cobertura(v_comp);
    limite:=(cobertura->'distribuicao'->pid::text->>'autorizado')::numeric;
    IF limite IS NULL OR limite<=0 OR cobertura->>'municipal_vigente' IS DISTINCT FROM 'true' OR cobertura->>'etapa4_vigente' IS DISTINCT FROM 'true' OR o.valor_empenhado IS NULL THEN RAISE EXCEPTION 'Confira a cobertura autorizada e a NE.' USING ERRCODE='23514'; END IF;
    devido:=limite;
  ELSIF devido IS NULL OR homologado IS NULL OR pendentes>0 OR abs(total_homologado-homologado)>0.02 OR o.valor_empenhado IS NULL THEN
    RAISE EXCEPTION 'Confira o valor homologado e a NE antes de informar o subempenho.'; END IF;
  IF soma+NEW.valor>o.valor_empenhado THEN RAISE EXCEPTION 'Total de subempenhos excede o valor da NE.' USING ERRCODE='23514'; END IF;
  SELECT COALESCE(sum(s.valor),0) INTO total_instituicao FROM public.piso_subempenhos s WHERE s.participante_id=pid AND s.id<>NEW.id;
  IF total_instituicao+NEW.valor>devido THEN RAISE EXCEPTION 'Total de subempenhos excede o devido da instituição.' USING ERRCODE='23514'; END IF;
  RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.piso_validar_somas_conclusao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE n integer; r record; o record; s record; total numeric; qtd integer; doc_count integer; nota record; solicitacao record; numero_ne text; falta text; ultima_acao text; cobertura jsonb; excepcional boolean; alvo numeric;
BEGIN
  excepcional:=NEW.portaria_conferencia->>'bloqueio_financeiro'='true';
  IF excepcional THEN cobertura:=public.piso_p4_cobertura(NEW); END IF;
  FOR n IN 5..7 LOOP
    IF (NEW.etapas_concluidas->>n::text='true' AND (OLD.etapas_concluidas->>n::text IS DISTINCT FROM 'true' OR (n=ANY(COALESCE(OLD.etapas_reconferir,ARRAY[]::integer[])) AND NOT n=ANY(COALESCE(NEW.etapas_reconferir,ARRAY[]::integer[]))))) IS NOT TRUE THEN CONTINUE; END IF;
    FOR r IN SELECT p.id,p.valor_devido FROM public.piso_participantes p WHERE p.competencia_id=NEW.id AND NOT p.sem_elegiveis LOOP
      PERFORM pg_advisory_xact_lock(hashtextextended('piso_aloc:'||r.id::text,0));
      alvo:=r.valor_devido;
      IF excepcional THEN
        alvo:=(cobertura->'distribuicao'->r.id::text->>'autorizado')::numeric;
        IF alvo IS NULL THEN RAISE EXCEPTION 'Cobertura institucional não confirmada.' USING ERRCODE='23514'; END IF;
        IF alvo=0 THEN CONTINUE; END IF;
        IF n=5 AND NOT EXISTS(SELECT 1 FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id AND ob.valor_empenhado>0) THEN RAISE EXCEPTION 'Instituição coberta sem NE efetiva.' USING ERRCODE='23514'; END IF;
      END IF;
      IF excepcional IS NOT TRUE AND NOT EXISTS(SELECT 1 FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id AND ob.alocacao_manual) AND (SELECT count(*) FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id)<=1 AND NOT EXISTS(SELECT 1 FROM public.piso_subempenhos sub WHERE sub.participante_id=r.id AND (NOT sub.legado OR sub.valor IS NOT NULL)) THEN CONTINUE; END IF;
      IF n IN (6,7) THEN
        SELECT COALESCE(sum(sub.valor),0),count(*) FILTER(WHERE sub.valor IS NULL) INTO total,qtd
          FROM public.piso_subempenhos sub WHERE sub.participante_id=r.id;
        IF alvo IS NULL OR qtd>0 OR total IS DISTINCT FROM alvo THEN
          RAISE EXCEPTION 'Total de subempenhos da instituição deve corresponder ao devido.'; END IF;
      END IF;
      IF n=7 THEN
        SELECT COALESCE(sum(ob.valor_pago),0), count(*) FILTER(WHERE ob.valor_a_liquidar IS NULL OR
          (ob.valor_a_liquidar>0 AND (ob.valor_pago IS NULL OR ob.data_pagamento IS NULL OR ob.valor_pago IS DISTINCT FROM ob.valor_a_liquidar))
          OR (ob.valor_a_liquidar=0 AND COALESCE(ob.valor_pago,0)<>0))
          INTO total,qtd FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id;
        IF alvo IS NULL OR qtd>0 OR total IS DISTINCT FROM alvo THEN RAISE EXCEPTION 'Total pago não corresponde ao devido da instituição.'; END IF;
      ELSE
        SELECT NULL::numeric,count(*) FILTER(WHERE ob.valor_empenhado IS NULL OR ob.valor_empenhado<=0 OR COALESCE(ob.valor_solicitado, CASE WHEN NOT ob.alocacao_manual THEN ob.valor_empenhado END,0)<=0) INTO total,qtd FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id;
        IF n=5 AND qtd>0 THEN RAISE EXCEPTION 'Informe o valor solicitado e o valor efetivo das NEs.'; END IF;
        IF n=5 THEN
          FOR o IN SELECT * FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id LOOP
            SELECT d.id,d.numero,d.numero_sei,d.link_sei,d.data_documento INTO nota
              FROM public.piso_documentos d
              WHERE d.obrigacao_id=o.id AND d.tipo='nota_empenho'
                AND d.participante_id IS NULL AND d.subempenho_id IS NULL
              ORDER BY d.id LIMIT 1;
            numero_ne := COALESCE(NULLIF(btrim(nota.numero, ' '||chr(9)||chr(10)||chr(13)||chr(160)||chr(65279)),''),o.id::text);
            IF nota.id IS NULL THEN
              RAISE EXCEPTION 'NE %: documento Nota de Empenho não localizado.', numero_ne;
            END IF;
            -- Mesmo formato da interface: ignora espaços nas extremidades.
            IF numero_ne !~ '^[0-9]{1,8}/[0-9]{4}$' THEN
              RAISE EXCEPTION 'NE %: número da Nota de Empenho inválido; use XXXX/AAAA.', numero_ne;
            END IF;
            IF NULLIF(btrim(nota.numero_sei),'') IS NULL OR NULLIF(btrim(nota.link_sei),'') IS NULL OR nota.data_documento IS NULL THEN
              RAISE EXCEPTION 'NE %: falta número SEI, link ou data da Nota de Empenho.', numero_ne;
            END IF;
            SELECT m.slot_key INTO falta FROM public.piso_assinatura_matriz m
              WHERE m.tipo_documento='nota_empenho' AND m.opcional IS NOT TRUE
                AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=nota.id AND a.slot=m.slot_key)
              ORDER BY m.slot_key LIMIT 1;
            IF falta IS NOT NULL THEN
              RAISE EXCEPTION 'NE %: assinatura obrigatória % ausente na Nota de Empenho.', numero_ne, falta;
            END IF;
            SELECT d.id,d.numero_sei,d.link_sei,d.data_documento INTO solicitacao
              FROM public.piso_documentos d
              WHERE d.obrigacao_id=o.id AND d.tipo='solicitacao_ne'
                AND d.participante_id IS NULL AND d.subempenho_id IS NULL
              ORDER BY d.id LIMIT 1;
            IF solicitacao.id IS NULL THEN
              RAISE EXCEPTION 'NE %: Solicitação de Nota de Empenho não localizada.', numero_ne;
            END IF;
            IF NULLIF(btrim(solicitacao.numero_sei),'') IS NULL OR NULLIF(btrim(solicitacao.link_sei),'') IS NULL OR solicitacao.data_documento IS NULL THEN
              RAISE EXCEPTION 'NE %: falta número SEI, link ou data na Solicitação de NE.', numero_ne;
            END IF;
            SELECT m.slot_key INTO falta FROM public.piso_assinatura_matriz m
              WHERE m.tipo_documento='solicitacao_ne' AND m.opcional IS NOT TRUE
                AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=solicitacao.id AND a.slot=m.slot_key)
              ORDER BY m.slot_key LIMIT 1;
            IF falta IS NOT NULL THEN
              RAISE EXCEPTION 'NE %: assinatura obrigatória % ausente na Solicitação de NE.', numero_ne, falta;
            END IF;
            SELECT e.acao INTO ultima_acao FROM public.piso_encaminhamentos e
              WHERE e.documento_id=solicitacao.id
              ORDER BY e.ocorrido_em DESC NULLS LAST, (e.acao='encaminhado') ASC LIMIT 1;
            IF ultima_acao IS DISTINCT FROM 'encaminhado' THEN
              RAISE EXCEPTION 'NE %: Solicitação de NE sem encaminhamento vigente (última ação: %).', numero_ne, COALESCE(ultima_acao,'nenhuma');
            END IF;
          END LOOP;
        END IF;
        IF n=6 THEN
          FOR o IN SELECT * FROM public.piso_obrigacoes ob WHERE ob.participante_id=r.id LOOP
            SELECT COALESCE(sum(sub.valor),0),count(*) FILTER(WHERE sub.valor IS NULL) INTO total,qtd FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=o.id;
            IF qtd>0 OR total>COALESCE(o.valor_empenhado,0) OR COALESCE(o.valor_pago,0)>total OR o.valor_a_liquidar IS DISTINCT FROM total THEN
              RAISE EXCEPTION 'Confira o valor efetivamente subempenhado, empenhado e pago da NE.'; END IF;
            FOR s IN SELECT * FROM public.piso_subempenhos sub WHERE sub.obrigacao_id=o.id LOOP
              SELECT count(DISTINCT d.tipo) INTO doc_count FROM public.piso_documentos d WHERE d.obrigacao_id=o.id AND d.subempenho_id IS NOT DISTINCT FROM CASE WHEN s.legado THEN NULL ELSE s.id END AND d.tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND nullif(btrim(d.numero_sei),'') IS NOT NULL AND nullif(btrim(d.link_sei),'') IS NOT NULL AND d.data_documento IS NOT NULL
                AND NOT EXISTS(SELECT 1 FROM public.piso_assinatura_matriz m WHERE m.tipo_documento=d.tipo AND NOT m.opcional AND NOT EXISTS(SELECT 1 FROM public.piso_documento_assinaturas a WHERE a.documento_id=d.id AND a.slot=m.slot_key))
                AND (d.tipo<>'aviso_liquidacao' OR (SELECT e.acao FROM public.piso_encaminhamentos e WHERE e.documento_id=d.id ORDER BY e.ocorrido_em DESC LIMIT 1)='encaminhado');
              IF doc_count<>3 THEN RAISE EXCEPTION 'Cadeia documental de subempenho incompleta.'; END IF;
            END LOOP;
          END LOOP;
        END IF;
      END IF;
    END LOOP;
  END LOOP;
  RETURN NEW;
END;
$function$;
-- Guardas transacionais de execução; a autorização P3 não é um bypass de RLS.
CREATE OR REPLACE FUNCTION public.piso_p4_guarda_movimento()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE j jsonb; ant jsonb:='{}'; c public.piso_competencias%ROWTYPE; cid uuid; pid uuid; oid uuid; cid_ant uuid; doc public.piso_documentos%ROWTYPE; o public.piso_obrigacoes%ROWTYPE; v jsonb; limite numeric; total numeric; sub numeric; tipo text; etapa integer:=0; pago numeric; solicitado numeric; docid uuid; cadeia uuid; dono name;
BEGIN
 j:=CASE WHEN TG_OP='DELETE' THEN to_jsonb(OLD) ELSE to_jsonb(NEW) END;
 IF TG_OP<>'INSERT' THEN ant:=to_jsonb(OLD); END IF;
 IF TG_TABLE_NAME='piso_obrigacoes' THEN
   pid:=(j->>'participante_id')::uuid; oid:=(j->>'id')::uuid;
   SELECT competencia_id INTO cid FROM public.piso_participantes WHERE id=pid;
   SELECT competencia_id INTO cid_ant FROM public.piso_participantes WHERE id=(ant->>'participante_id')::uuid;
 ELSIF TG_TABLE_NAME IN ('piso_encaminhamentos','piso_documento_assinaturas') THEN
   SELECT * INTO doc FROM public.piso_documentos WHERE id=(j->>'documento_id')::uuid;
   cid:=doc.competencia_id; oid:=doc.obrigacao_id; pid:=doc.participante_id; tipo:=doc.tipo; docid:=doc.id;
   SELECT competencia_id INTO cid_ant FROM public.piso_documentos WHERE id=(ant->>'documento_id')::uuid;
 ELSE
   cid:=(j->>'competencia_id')::uuid; cid_ant:=(ant->>'competencia_id')::uuid; pid:=(j->>'participante_id')::uuid; oid:=(j->>'obrigacao_id')::uuid; tipo:=j->>'tipo';
   IF TG_TABLE_NAME='piso_documentos' THEN docid:=(j->>'id')::uuid; END IF;
 END IF;
 -- Mesmo lock da autorização/reconferência. Verifica ambos os escopos, inclusive
 -- quando uma atualização tenta mover um documento ou obrigação para outra competência.
 PERFORM 1 FROM public.piso_competencias x WHERE x.id=cid OR x.id=cid_ant ORDER BY x.id FOR NO KEY UPDATE;
 IF TG_OP='UPDATE' AND cid_ant IS DISTINCT FROM cid AND EXISTS(SELECT 1 FROM public.piso_competencias x WHERE (x.id=cid OR x.id=cid_ant) AND x.portaria_conferencia->>'bloqueio_financeiro'='true') THEN RAISE EXCEPTION 'Não mova registros de competência excepcional.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=cid;
 IF NOT FOUND OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN
   IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
 END IF;
 IF c.status='encerrada' THEN RAISE EXCEPTION 'Competência excepcional encerrada.' USING ERRCODE='42501'; END IF;
 IF current_setting('transaction_isolation')<>'read committed' THEN RAISE EXCEPTION 'Movimento excepcional exige READ COMMITTED.' USING ERRCODE='25000'; END IF;
 IF oid IS NOT NULL THEN
   SELECT * INTO o FROM public.piso_obrigacoes WHERE id=oid;
   IF TG_TABLE_NAME<>'piso_obrigacoes' THEN
     IF NOT FOUND OR NOT EXISTS(SELECT 1 FROM public.piso_participantes p WHERE p.id=o.participante_id AND p.competencia_id=c.id) OR (pid IS NOT NULL AND pid<>o.participante_id) THEN RAISE EXCEPTION 'Escopo financeiro inválido.' USING ERRCODE='23514'; END IF;
     pid:=o.participante_id;
   END IF;
 END IF;
 IF pid IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.piso_participantes p WHERE p.id=pid AND p.competencia_id=c.id) THEN RAISE EXCEPTION 'Instituição fora da competência.' USING ERRCODE='23514'; END IF;
 IF TG_OP='UPDATE' AND (j->'id',j->'participante_id',j->'competencia_id',j->'tipo',j->'documento_id',j->'slot') IS DISTINCT FROM (ant->'id',ant->'participante_id',ant->'competencia_id',ant->'tipo',ant->'documento_id',ant->'slot') THEN RAISE EXCEPTION 'Identidade financeira protegida.' USING ERRCODE='23514'; END IF;
 -- Eventos pagos projetam o agregado por operação privilegiada e verificável.
 IF TG_TABLE_NAME='piso_obrigacoes' AND ((TG_OP='INSERT' AND (COALESCE((j->>'valor_pago')::numeric,0)>0 OR j->>'data_pagamento' IS NOT NULL)) OR (TG_OP='UPDATE' AND (j->'valor_pago',j->'data_pagamento') IS DISTINCT FROM (ant->'valor_pago',ant->'data_pagamento'))) THEN
   SELECT pg_get_userbyid(proowner) INTO dono FROM pg_proc pp WHERE pp.oid='public.piso_p4_confirmar_pagamento(uuid,text,text,text,date)'::regprocedure;
   IF TG_OP<>'UPDATE' OR current_user<>dono OR (j-'valor_pago'-'data_pagamento'-'updated_at') IS DISTINCT FROM (ant-'valor_pago'-'data_pagamento'-'updated_at') OR (j->>'valor_pago')::numeric IS DISTINCT FROM (SELECT sum(valor) FROM public.piso_p4_pagamentos WHERE obrigacao_id=oid AND pago_em IS NOT NULL) OR (j->>'data_pagamento')::date IS DISTINCT FROM (SELECT max(data_pagamento) FROM public.piso_p4_pagamentos WHERE obrigacao_id=oid AND pago_em IS NOT NULL) THEN
     RAISE EXCEPTION 'Registre o pagamento pelo livro de eventos; agregado protegido.' USING ERRCODE='23514';
   END IF;
   RETURN NEW;
 END IF;
 IF TG_TABLE_NAME='piso_documentos' AND tipo IN ('programacao_pagamento','comprovante_pagamento') AND TG_OP<>'DELETE' THEN RAISE EXCEPTION 'Use o livro de eventos de pagamento excepcional.' USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='piso_notificacoes_email' AND TG_OP<>'DELETE' THEN RAISE EXCEPTION 'Use a comunicação por evento excepcional.' USING ERRCODE='23514'; END IF;
 cadeia:=CASE WHEN TG_TABLE_NAME='piso_subempenhos' THEN (j->>'id')::uuid ELSE COALESCE((j->>'subempenho_id')::uuid,doc.subempenho_id) END;
 IF cadeia IS NULL AND tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND oid IS NOT NULL THEN
   SELECT id INTO cadeia FROM public.piso_subempenhos WHERE obrigacao_id=oid AND legado;
 END IF;
 IF cadeia IS NOT NULL AND EXISTS(SELECT 1 FROM public.piso_p4_pagamentos WHERE subempenho_id=cadeia) THEN
   IF TG_TABLE_NAME='piso_subempenhos' AND (TG_OP<>'UPDATE' OR (j->'valor',j->'obrigacao_id') IS DISTINCT FROM (ant->'valor',ant->'obrigacao_id')) THEN RAISE EXCEPTION 'Cadeia programada protegida.' USING ERRCODE='23514'; END IF;
   IF tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') AND (TG_OP<>'UPDATE' OR TG_TABLE_NAME<>'piso_documentos' OR (j->'numero',j->'numero_sei',j->'link_sei',j->'data_documento',j->'dados') IS DISTINCT FROM (ant->'numero',ant->'numero_sei',ant->'link_sei',ant->'data_documento',ant->'dados')) THEN RAISE EXCEPTION 'Evidência de cadeia programada protegida.' USING ERRCODE='23514'; END IF;
 END IF;
 IF COALESCE(o.valor_pago,0)>0 AND tipo IN ('solicitacao_ne','nota_empenho') AND (TG_OP<>'UPDATE' OR TG_TABLE_NAME<>'piso_documentos' OR (j->'numero',j->'numero_sei',j->'link_sei',j->'data_documento',j->'dados') IS DISTINCT FROM (ant->'numero',ant->'numero_sei',ant->'link_sei',ant->'data_documento',ant->'dados')) THEN RAISE EXCEPTION 'Evidência da NE paga protegida.' USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='piso_notificacoes_email' AND TG_OP='UPDATE' AND ant->>'enviado_em' IS NOT NULL AND
    (j->'enviado_em',j->'assunto',j->'corpo',j->'destinatarios',j->'processo_sei_numero',j->'processo_sei_link') IS DISTINCT FROM (ant->'enviado_em',ant->'assunto',ant->'corpo',ant->'destinatarios',ant->'processo_sei_numero',ant->'processo_sei_link') THEN
   RAISE EXCEPTION 'Preserve a comunicação já enviada; complemento exige novo registro de envio.' USING ERRCODE='23514';
 END IF;
 IF TG_TABLE_NAME='piso_obrigacoes' THEN
   IF TG_OP='DELETE' THEN
     IF COALESCE(o.valor_empenhado,0)>0 OR COALESCE(o.valor_pago,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo<>'solicitacao_ne') OR EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid) OR EXISTS(SELECT 1 FROM public.piso_documentos d JOIN public.piso_encaminhamentos e ON e.documento_id=d.id WHERE d.obrigacao_id=oid AND e.acao='encaminhado') THEN RAISE EXCEPTION 'Preserve a obrigação financeira e seu histórico.' USING ERRCODE='23514'; END IF;
     RETURN OLD;
   END IF;
   IF TG_OP='UPDATE' AND COALESCE((ant->>'valor_empenhado')::numeric,0)>COALESCE((j->>'valor_empenhado')::numeric,0) THEN RAISE EXCEPTION 'Não reduza o valor nominal de NE histórica; utilize anulação regular.' USING ERRCODE='23514'; END IF;
   IF TG_OP='UPDATE' AND COALESCE((ant->>'valor_pago')::numeric,0)>COALESCE((j->>'valor_pago')::numeric,0) THEN RAISE EXCEPTION 'Pagamento registrado exige correção financeira formal; não o reduza diretamente.' USING ERRCODE='23514'; END IF;
   IF TG_OP='UPDATE' AND COALESCE((ant->>'valor_pago')::numeric,0)>0 AND (j->>'data_pagamento') IS NULL AND ant->>'data_pagamento' IS NOT NULL THEN RAISE EXCEPTION 'Preserve a data do pagamento registrado.' USING ERRCODE='23514'; END IF;
   IF (TG_OP='INSERT' AND COALESCE((j->>'valor_empenhado')::numeric,0)>0) OR (TG_OP='UPDATE' AND j->'valor_empenhado' IS DISTINCT FROM ant->'valor_empenhado') THEN etapa:=5; END IF;
   IF TG_OP='INSERT' AND j->>'ne_origem_id' IS NOT NULL THEN etapa:=5; END IF;
   IF TG_OP='UPDATE' AND (j->'ne_origem_id',j->'ne_competencias',j->'fonte',j->'cr_dotacao',j->'valor_solicitado',j->'origem_recurso') IS DISTINCT FROM (ant->'ne_origem_id',ant->'ne_competencias',ant->'fonte',ant->'cr_dotacao',ant->'valor_solicitado',ant->'origem_recurso')
      AND (COALESCE(o.valor_empenhado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d JOIN public.piso_encaminhamentos e ON e.documento_id=d.id WHERE d.obrigacao_id=oid AND d.tipo='solicitacao_ne' AND e.acao='encaminhado')) THEN
     RAISE EXCEPTION 'Dados financeiros de NE emitida ou encaminhada exigem regularização formal.' USING ERRCODE='23514';
   END IF;
   IF (TG_OP='INSERT' AND (j->>'data_movimento_liquidacao' IS NOT NULL OR j->>'data_solicitacao_liquidacao' IS NOT NULL OR j->>'movimento_transmitido'='true')) OR (TG_OP='UPDATE' AND (j->'data_movimento_liquidacao',j->'data_solicitacao_liquidacao',j->'movimento_transmitido') IS DISTINCT FROM (ant->'data_movimento_liquidacao',ant->'data_solicitacao_liquidacao',ant->'movimento_transmitido')) THEN etapa:=greatest(etapa,6); END IF;
   IF (TG_OP='INSERT' AND (COALESCE((j->>'valor_pago')::numeric,0)>0 OR j->>'data_pagamento' IS NOT NULL OR j->>'data_programacao' IS NOT NULL)) OR (TG_OP='UPDATE' AND (j->'valor_pago',j->'data_pagamento',j->'data_programacao') IS DISTINCT FROM (ant->'valor_pago',ant->'data_pagamento',ant->'data_programacao')) THEN etapa:=greatest(etapa,7); END IF;
   IF (TG_OP='INSERT' AND COALESCE((j->>'valor_anulado')::numeric,0)>0) OR (TG_OP='UPDATE' AND j->'valor_anulado' IS DISTINCT FROM ant->'valor_anulado') THEN etapa:=10; END IF;
 ELSIF TG_TABLE_NAME='piso_subempenhos' THEN
   IF TG_OP='DELETE' THEN
     IF COALESCE((j->>'valor')::numeric,0)=0 AND NOT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.subempenho_id=(j->>'id')::uuid) THEN RETURN OLD; END IF;
     etapa:=6;
   ELSIF TG_OP='INSERT' THEN etapa:=6;
   ELSIF (j->'valor',j->'obrigacao_id') IS DISTINCT FROM (ant->'valor',ant->'obrigacao_id') THEN etapa:=6;
   END IF;
   IF TG_OP='UPDATE' AND j->'obrigacao_id' IS DISTINCT FROM ant->'obrigacao_id' THEN
     RAISE EXCEPTION 'Transfira a cadeia excepcional somente por regularização auditada.' USING ERRCODE='23514';
   END IF;
 ELSIF TG_TABLE_NAME='piso_notificacoes_email' THEN
   IF TG_OP='DELETE' AND j->>'enviado_em' IS NOT NULL THEN RAISE EXCEPTION 'Preserve a notificação enviada.' USING ERRCODE='23514'; END IF;
   IF (TG_OP='INSERT' AND j->>'enviado_em' IS NOT NULL) OR (TG_OP='UPDATE' AND (j->'enviado_em',j->'assunto',j->'corpo',j->'destinatarios',j->'processo_sei_numero',j->'processo_sei_link') IS DISTINCT FROM (ant->'enviado_em',ant->'assunto',ant->'corpo',ant->'destinatarios',ant->'processo_sei_numero',ant->'processo_sei_link') AND (j->>'enviado_em' IS NOT NULL OR ant->>'enviado_em' IS NOT NULL)) THEN etapa:=8; END IF;
 ELSE
   IF tipo IN ('solicitacao_ne','nota_empenho') THEN etapa:=5;
   ELSIF tipo IN ('solicitacao_liquidacao','aviso_liquidacao','aviso_subempenho') THEN etapa:=6;
   ELSIF tipo IN ('programacao_pagamento','comprovante_pagamento') THEN etapa:=7;
   ELSIF tipo IN ('solicitacao_anulacao','aviso_anulacao') THEN etapa:=10;
   END IF;
   IF etapa>0 AND TG_OP='DELETE' THEN
     IF tipo='solicitacao_ne' AND NOT EXISTS(SELECT 1 FROM public.piso_encaminhamentos e WHERE e.documento_id=docid AND e.acao='encaminhado') AND COALESCE(o.valor_empenhado,0)=0 THEN RETURN OLD; END IF;
     RAISE EXCEPTION 'Preserve documentos, assinaturas e encaminhamentos financeiros excepcionais; registre a reconferência.' USING ERRCODE='23514';
   END IF;
   IF TG_TABLE_NAME='piso_documentos' THEN
     IF tipo='solicitacao_ne' AND NOT EXISTS(SELECT 1 FROM public.piso_encaminhamentos e WHERE e.documento_id=docid AND e.acao='encaminhado') AND COALESCE(o.valor_empenhado,0)=0 THEN etapa:=0;
     ELSIF etapa>0 AND TG_OP='INSERT' AND j->>'numero' IS NULL AND j->>'numero_sei' IS NULL AND j->>'link_sei' IS NULL AND j->>'data_documento' IS NULL THEN etapa:=0;
     END IF;
     IF TG_OP='UPDATE' AND (j->'obrigacao_id',j->'subempenho_id') IS DISTINCT FROM (ant->'obrigacao_id',ant->'subempenho_id') THEN RAISE EXCEPTION 'Escopo de documento excepcional protegido.' USING ERRCODE='23514'; END IF;
   ELSIF TG_TABLE_NAME='piso_encaminhamentos' THEN
     IF TG_OP='UPDATE' THEN RAISE EXCEPTION 'Preserve o encaminhamento anterior e registre novo evento.' USING ERRCODE='23514'; END IF;
     IF j->>'acao'<>'encaminhado' THEN etapa:=0; END IF;
   ELSIF TG_TABLE_NAME='piso_documento_assinaturas' AND tipo='solicitacao_ne' AND NOT EXISTS(SELECT 1 FROM public.piso_encaminhamentos e WHERE e.documento_id=docid AND e.acao='encaminhado') THEN etapa:=0;
   END IF;
 END IF;
 IF etapa=0 THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]) THEN RAISE EXCEPTION 'Perfil operacional não autorizado.' USING ERRCODE='42501'; END IF;
 v:=public.piso_p4_cobertura(c);
 IF v IS NULL OR v->>'municipal_vigente' IS DISTINCT FROM 'true' OR v->>'etapa4_vigente' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Execução financeira excepcional exige disponibilidade informada pela área financeira e atos municipais/disponibilidade concluídos.' USING ERRCODE='23514'; END IF;
 limite:=(v->'distribuicao'->pid::text->>'autorizado')::numeric;
 IF pid IS NULL OR limite IS NULL OR limite<=0 THEN RAISE EXCEPTION 'Instituição sem cobertura autorizada.' USING ERRCODE='23514'; END IF;
 IF etapa>=6 AND NOT public.piso_p4_etapas_prontas(c,ARRAY[5]) THEN RAISE EXCEPTION 'Conclua o empenho antes da execução.' USING ERRCODE='23514'; END IF;
 IF etapa>=7 AND (NOT public.piso_p4_etapas_prontas(c,ARRAY[6]) OR EXISTS(SELECT 1 FROM jsonb_each(v->'distribuicao') x WHERE (x.value->>'subempenhado')::numeric IS DISTINCT FROM (x.value->>'autorizado')::numeric)) THEN RAISE EXCEPTION 'Conclua a cadeia de subempenho antes da programação/pagamento.' USING ERRCODE='23514'; END IF;
 IF etapa=10 AND (v->>'saldo_nao_coberto')::numeric<>0 THEN RAISE EXCEPTION 'Não anule automaticamente saldo orçamentário de competência com cobertura parcial.' USING ERRCODE='23514'; END IF;
 IF etapa=5 THEN
   IF TG_TABLE_NAME='piso_obrigacoes' AND COALESCE((j->>'valor_empenhado')::numeric,0)>COALESCE((ant->>'valor_empenhado')::numeric,0) AND j->>'ne_origem_id' IS NULL THEN
     SELECT COALESCE(sum(greatest(COALESCE(ob.valor_empenhado,0),CASE WHEN EXISTS(SELECT 1 FROM public.piso_documentos d JOIN public.piso_encaminhamentos e ON e.documento_id=d.id WHERE d.obrigacao_id=ob.id AND d.tipo='solicitacao_ne' AND e.acao='encaminhado') THEN COALESCE(ob.valor_solicitado,0) ELSE 0 END)),0) INTO total FROM public.piso_obrigacoes ob WHERE ob.participante_id=pid AND ob.id<>oid AND ob.ne_origem_id IS NULL;
     IF total+(j->>'valor_empenhado')::numeric>limite THEN RAISE EXCEPTION 'Novo empenho excede cobertura institucional; NEs históricas preservadas.' USING ERRCODE='23514'; END IF;
   ELSIF TG_TABLE_NAME='piso_encaminhamentos' AND tipo='solicitacao_ne' THEN
     solicitado:=COALESCE(o.valor_solicitado,0);
     SELECT COALESCE(sum(greatest(COALESCE(ob.valor_empenhado,0),COALESCE(ob.valor_solicitado,0))),0) INTO total FROM public.piso_obrigacoes ob WHERE ob.participante_id=pid AND ob.id<>oid AND ob.ne_origem_id IS NULL AND (COALESCE(ob.valor_empenhado,0)>0 OR EXISTS(SELECT 1 FROM public.piso_documentos d JOIN public.piso_encaminhamentos e ON e.documento_id=d.id WHERE d.obrigacao_id=ob.id AND d.tipo='solicitacao_ne' AND e.acao='encaminhado'));
     IF solicitado<=0 OR total+greatest(solicitado,COALESCE(o.valor_empenhado,0))>limite THEN RAISE EXCEPTION 'Solicitação de NE acima da cobertura autorizada.' USING ERRCODE='23514'; END IF;
   END IF;
 END IF;
 IF etapa=6 AND TG_TABLE_NAME='piso_subempenhos' AND TG_OP<>'DELETE' AND j->>'valor' IS NOT NULL THEN
   IF (j->>'valor')::numeric<=0 THEN RAISE EXCEPTION 'Subempenho positivo obrigatório.' USING ERRCODE='23514'; END IF;
   SELECT COALESCE(sum(valor),0) INTO total FROM public.piso_subempenhos WHERE participante_id=pid AND id<>(j->>'id')::uuid;
   IF total+(j->>'valor')::numeric>limite THEN RAISE EXCEPTION 'Subempenhos excedem a cobertura da instituição.' USING ERRCODE='23514'; END IF;
 ELSIF etapa=6 AND TG_TABLE_NAME IN ('piso_documentos','piso_documento_assinaturas','piso_encaminhamentos') AND (tipo<>'solicitacao_liquidacao' OR TG_TABLE_NAME='piso_encaminhamentos') THEN
   IF NOT EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=oid AND s.valor>0 AND (s.id::text=COALESCE(j->>'subempenho_id',doc.subempenho_id::text) OR (s.legado AND COALESCE(j->>'subempenho_id',doc.subempenho_id::text) IS NULL))) THEN RAISE EXCEPTION 'Registre o valor da cadeia de subempenho antes do ato de liquidação.' USING ERRCODE='23514'; END IF;
 END IF;
 IF etapa IN (7,8,10) THEN
   IF etapa=8 THEN
     IF NOT EXISTS(SELECT 1 FROM public.piso_obrigacoes ob JOIN public.piso_documentos d ON d.obrigacao_id=ob.id WHERE ob.participante_id=pid AND d.tipo='programacao_pagamento' AND public.piso_p4_doc_completo(d.id)) THEN RAISE EXCEPTION 'Notificação exige programação completa da própria instituição.' USING ERRCODE='23514'; END IF;
   ELSE
     SELECT COALESCE(sum(valor),0) INTO sub FROM public.piso_subempenhos WHERE obrigacao_id=oid;
     IF etapa=7 AND (sub<=0 OR sub>limite OR EXISTS(SELECT 1 FROM public.piso_subempenhos WHERE obrigacao_id=oid AND valor IS NULL)) THEN RAISE EXCEPTION 'NE sem subempenho válido para pagamento.' USING ERRCODE='23514'; END IF;
     IF etapa=7 AND (TG_TABLE_NAME='piso_obrigacoes' OR tipo='comprovante_pagamento') THEN
       IF NOT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo='programacao_pagamento' AND public.piso_p4_doc_completo(d.id)) THEN RAISE EXCEPTION 'Registre programação completa antes do pagamento efetivo.' USING ERRCODE='23514'; END IF;
       IF TG_TABLE_NAME='piso_obrigacoes' THEN
         pago:=COALESCE((j->>'valor_pago')::numeric,0);
         SELECT COALESCE(sum(valor_pago),0) INTO total FROM public.piso_obrigacoes WHERE participante_id=pid AND id<>oid;
         IF pago<0 OR pago>sub OR total+pago>limite THEN RAISE EXCEPTION 'Pagamento acima do subempenho ou da cobertura institucional.' USING ERRCODE='23514'; END IF;
         IF pago>0 AND (j->>'data_pagamento' IS NULL OR NOT EXISTS(SELECT 1 FROM public.piso_documentos d WHERE d.obrigacao_id=oid AND d.tipo='comprovante_pagamento' AND public.piso_p4_doc_completo(d.id))) THEN RAISE EXCEPTION 'Registre data e comprovante completo antes do valor efetivamente pago.' USING ERRCODE='23514'; END IF;
       END IF;
     END IF;
     IF etapa=10 AND TG_TABLE_NAME='piso_obrigacoes' AND (COALESCE((j->>'valor_anulado')::numeric,0)>greatest(COALESCE(o.valor_empenhado,0)-sub,0) OR COALESCE((j->>'valor_anulado')::numeric,0)<0) THEN RAISE EXCEPTION 'Anulação acima do saldo da NE.' USING ERRCODE='23514'; END IF;
   END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_guarda_movimento() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_obrigacoes;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_subempenhos;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_documentos;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_encaminhamentos;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_notificacoes_email;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_notificacoes_email FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();
DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_documento_assinaturas;
CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_documento_assinaturas FOR EACH ROW EXECUTE FUNCTION public.piso_p4_guarda_movimento();

CREATE OR REPLACE FUNCTION public.piso_programacao_pagamento_pronta(p_competencia uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $$
  SELECT CASE WHEN EXISTS(SELECT 1 FROM public.piso_competencias c WHERE c.id=p_competencia AND c.portaria_conferencia->>'bloqueio_financeiro'='true') THEN EXISTS(SELECT 1 FROM public.piso_p4_pagamentos e WHERE e.competencia_id=p_competencia) ELSE EXISTS (
    SELECT 1
    FROM public.piso_documentos pr
    JOIN public.piso_obrigacoes o ON o.id=pr.obrigacao_id
    JOIN public.piso_participantes p ON p.id=o.participante_id
    WHERE p.competencia_id=p_competencia AND pr.competencia_id=p_competencia
      AND pr.tipo='programacao_pagamento'
      AND NULLIF(btrim(pr.numero_sei),'') IS NOT NULL
      AND btrim(pr.link_sei) ~* '^(https?://)?(([a-z0-9-]+\.)+[a-z0-9-]+|localhost)(:[0-9]+)?([/?#][^[:space:]]*)?$'
      AND pr.data_documento IS NOT NULL
  ) END;
$$;
REVOKE EXECUTE ON FUNCTION public.piso_programacao_pagamento_pronta(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.piso_programacao_pagamento_pronta(uuid) TO authenticated, service_role;



-- Persistir reconferência nos descendentes já concluídos, inclusive se a UI não estiver aberta.
CREATE OR REPLACE FUNCTION public.piso_p5_etapas_afetadas(c public.piso_competencias)
RETURNS integer[] LANGUAGE sql IMMUTABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT ARRAY(SELECT DISTINCT e FROM unnest(COALESCE(c.etapas_reconferir,'{}'::integer[])||ARRAY(SELECT n FROM unnest(ARRAY[2,3,4,5,6,7,8,9,10]) n WHERE c.etapas_concluidas->>n::text='true')) e ORDER BY e)
$$;
REVOKE ALL ON FUNCTION public.piso_p5_etapas_afetadas(public.piso_competencias) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p5_etapas_afetadas(public.piso_competencias) TO authenticated,service_role;
CREATE OR REPLACE FUNCTION public.piso_p5_competencia()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
 IF (OLD.portaria_conferencia->>'bloqueio_financeiro'='true' OR NEW.portaria_conferencia->>'bloqueio_financeiro'='true') AND (NEW.portaria_conferencia IS DISTINCT FROM OLD.portaria_conferencia OR NEW.valor_apurado_investsus IS DISTINCT FROM OLD.valor_apurado_investsus OR public.piso_p5_evidencia_investsus(NEW) IS DISTINCT FROM public.piso_p5_evidencia_investsus(OLD)) THEN
   NEW.etapas_reconferir:=public.piso_p5_etapas_afetadas(NEW);
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p5_competencia() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_piso_p5_competencia BEFORE UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p5_competencia();

CREATE OR REPLACE FUNCTION public.piso_p5_evidencia_alterada()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE anterior uuid; atual uuid; c public.piso_competencias%ROWTYPE; etapas integer[];
BEGIN
 IF TG_TABLE_NAME='piso_arquivos' THEN
   IF TG_OP<>'INSERT' AND OLD.categoria IN ('investsus','portaria_gm') THEN anterior:=OLD.competencia_id; END IF;
   IF TG_OP<>'DELETE' AND NEW.categoria IN ('investsus','portaria_gm') THEN atual:=NEW.competencia_id; END IF;
 ELSE
   IF TG_OP='UPDATE' AND (OLD.competencia_id,OLD.prestador_id,OLD.valor_devido,OLD.sem_elegiveis) IS NOT DISTINCT FROM (NEW.competencia_id,NEW.prestador_id,NEW.valor_devido,NEW.sem_elegiveis) THEN RETURN NEW; END IF;
   IF TG_OP<>'INSERT' THEN anterior:=OLD.competencia_id; END IF;
   IF TG_OP<>'DELETE' THEN atual:=NEW.competencia_id; END IF;
 END IF;
 FOR c IN SELECT * FROM public.piso_competencias WHERE id IN (anterior,atual) AND portaria_conferencia->>'bloqueio_financeiro'='true' AND status<>'encerrada' ORDER BY id FOR UPDATE LOOP
   IF public.piso_p4_manifestacao_vigente(c) THEN CONTINUE; END IF;
   etapas:=public.piso_p5_etapas_afetadas(c);
   IF etapas IS DISTINCT FROM c.etapas_reconferir THEN UPDATE public.piso_competencias SET etapas_reconferir=etapas WHERE id=c.id; END IF;
 END LOOP;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p5_evidencia_alterada() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_piso_p5_arquivos AFTER INSERT OR UPDATE OR DELETE ON public.piso_arquivos FOR EACH ROW EXECUTE FUNCTION public.piso_p5_evidencia_alterada();
CREATE TRIGGER trg_piso_p5_participantes AFTER INSERT OR UPDATE OR DELETE ON public.piso_participantes FOR EACH ROW EXECUTE FUNCTION public.piso_p5_evidencia_alterada();

-- Histórico operacional: registrar os três marcos, sem copiar destinatários ou corpo de e-mail.
CREATE OR REPLACE FUNCTION public.piso_p5_auditar_pagamento()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE acao text; responsavel uuid; evidencia text; ocorrido date; uname text;
BEGIN
 IF TG_OP='INSERT' THEN acao:='Programação'; responsavel:=NEW.programado_por; evidencia:=NEW.programacao_sei; ocorrido:=NEW.programacao_data;
 ELSIF OLD.pago_em IS NULL AND NEW.pago_em IS NOT NULL THEN acao:='Pagamento'; responsavel:=NEW.pago_por; evidencia:=NEW.comprovante_sei; ocorrido:=NEW.data_pagamento;
 ELSIF OLD.comunicado_em IS NULL AND NEW.comunicado_em IS NOT NULL THEN acao:='Comunicação'; responsavel:=NEW.comunicado_por; evidencia:=NEW.comunicacao_sei; ocorrido:=NEW.comunicacao_data;
 ELSE RETURN NEW; END IF;
 SELECT nome INTO uname FROM public.profiles WHERE id=responsavel;
 INSERT INTO public.historico_logs(piso_competencia_id,usuario_id,usuario_nome,acao,detalhes)
 VALUES(NEW.competencia_id,responsavel,uname,'Piso · Evento documental: '||acao,jsonb_build_object('evento_id',NEW.id,'participante_id',NEW.participante_id,'valor',NEW.valor,'numero_sei',evidencia,'data_documento',ocorrido));
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p5_auditar_pagamento() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_piso_p5_auditar_pagamento AFTER INSERT OR UPDATE ON public.piso_p4_pagamentos FOR EACH ROW EXECUTE FUNCTION public.piso_p5_auditar_pagamento();


CREATE OR REPLACE FUNCTION public.piso_p5_auditar_reconferencia()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE novas integer[]; conferidas integer[]; uid uuid:=auth.uid(); uname text;
BEGIN
 IF NEW.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RETURN NEW; END IF;
 novas:=ARRAY(SELECT unnest(COALESCE(NEW.etapas_reconferir,'{}'::integer[])) EXCEPT SELECT unnest(COALESCE(OLD.etapas_reconferir,'{}'::integer[])) ORDER BY 1);
 conferidas:=ARRAY(SELECT n FROM unnest(COALESCE(OLD.etapas_reconferir,'{}'::integer[])) n WHERE NOT n=ANY(COALESCE(NEW.etapas_reconferir,'{}'::integer[])) AND NEW.etapas_concluidas->>n::text='true' ORDER BY n);
 IF cardinality(novas)=0 AND cardinality(conferidas)=0 THEN RETURN NEW; END IF;
 SELECT nome INTO uname FROM public.profiles WHERE id=uid;
 IF cardinality(novas)>0 THEN
 INSERT INTO public.historico_logs(piso_competencia_id,usuario_id,usuario_nome,acao,detalhes) VALUES(NEW.id,uid,uname,'Piso · Reconferência sinalizada',jsonb_build_object('etapas',novas,'motivos',public.piso_p5_motivos(NEW)));
 END IF;
 IF cardinality(conferidas)>0 THEN
 INSERT INTO public.historico_logs(piso_competencia_id,usuario_id,usuario_nome,acao,detalhes) VALUES(NEW.id,uid,uname,'Piso · Reconferência confirmada',jsonb_build_object('etapas',conferidas));
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p5_auditar_reconferencia() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_piso_p5_auditar_reconferencia AFTER UPDATE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p5_auditar_reconferencia();

-- Rótulos exclusivos dos gatilhos novos: não permitir que o cliente simule auditoria.
CREATE OR REPLACE FUNCTION public.piso_p6_guardar_trilha()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE dono name;
BEGIN
 IF NEW.acao LIKE 'Piso · Evento documental:%' OR NEW.acao IN ('Piso · Reconferência sinalizada','Piso · Reconferência confirmada') THEN
  SELECT pg_get_userbyid(proowner) INTO dono FROM pg_proc WHERE oid='public.piso_p5_auditar_pagamento()'::regprocedure;
  IF current_user<>dono OR NEW.piso_competencia_id IS NULL THEN RAISE EXCEPTION 'Evento de auditoria reservado aos gatilhos do servidor.' USING ERRCODE='42501'; END IF;
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p6_guardar_trilha() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER trg_piso_p6_guardar_trilha BEFORE INSERT ON public.historico_logs FOR EACH ROW EXECUTE FUNCTION public.piso_p6_guardar_trilha();

CREATE TEMP TABLE piso_p6_snapshot_depois ON COMMIT DROP AS
SELECT 'piso_competencias' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_competencias x
UNION ALL
SELECT 'piso_participantes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_participantes x
UNION ALL
SELECT 'piso_obrigacoes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_obrigacoes x
UNION ALL
SELECT 'piso_subempenhos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_subempenhos x
UNION ALL
SELECT 'piso_documentos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_documentos x
UNION ALL
SELECT 'piso_documento_assinaturas' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_documento_assinaturas x
UNION ALL
SELECT 'piso_encaminhamentos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_encaminhamentos x
UNION ALL
SELECT 'piso_arquivos' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_arquivos x
UNION ALL
SELECT 'piso_notificacoes_email' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_notificacoes_email x
UNION ALL
SELECT 'piso_afc_conciliacoes' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_afc_conciliacoes x
UNION ALL
SELECT 'piso_afc_contas_fms' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.piso_afc_contas_fms x
UNION ALL
SELECT 'historico_logs' AS tabela,count(*) AS registros,md5(COALESCE(string_agg(to_jsonb(x)::text,E'\n' ORDER BY to_jsonb(x)::text),'')) AS hash FROM public.historico_logs x WHERE x.piso_competencia_id IS NOT NULL;
DO $p6_post$ BEGIN
 IF EXISTS(SELECT 1 FROM (SELECT * FROM piso_p6_snapshot_antes EXCEPT SELECT * FROM piso_p6_snapshot_depois) x) OR EXISTS(SELECT 1 FROM (SELECT * FROM piso_p6_snapshot_depois EXCEPT SELECT * FROM piso_p6_snapshot_antes) x) THEN RAISE EXCEPTION 'Instalação alterou dados existentes; transação cancelada.'; END IF;
 IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid='public.piso_p4_pagamentos'::regclass) OR has_table_privilege('anon','public.piso_p4_pagamentos','SELECT,INSERT,UPDATE,DELETE') OR has_table_privilege('authenticated','public.piso_p4_pagamentos','INSERT,UPDATE,DELETE') OR NOT has_table_privilege('authenticated','public.piso_p4_pagamentos','SELECT') THEN RAISE EXCEPTION 'Permissões inesperadas do livro de pagamentos.'; END IF;
 IF (SELECT count(*) FROM pg_trigger WHERE tgname LIKE 'trg_piso_p5_%' AND NOT tgisinternal AND tgenabled='O')<>5 THEN RAISE EXCEPTION 'Gatilhos P5 incompletos.'; END IF;
 IF (SELECT count(*) FROM pg_trigger WHERE tgname='trg_piso_p1b_execucao' AND tgfoid='public.piso_p4_guarda_movimento()'::regprocedure AND tgenabled='O')<>6 THEN RAISE EXCEPTION 'Guardas P4 incompletas.'; END IF;
 IF EXISTS(SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND (p.proname LIKE 'piso_p4_%' OR p.proname LIKE 'piso_p5_%') AND has_function_privilege('anon',p.oid,'EXECUTE')) THEN RAISE EXCEPTION 'Função P4/P5 exposta ao anon.'; END IF;
 IF NOT EXISTS(SELECT 1 FROM pg_trigger WHERE tgname='trg_piso_p6_guardar_trilha' AND tgrelid='public.historico_logs'::regclass AND tgenabled='O') OR has_function_privilege('anon','public.piso_p6_guardar_trilha()','EXECUTE') THEN RAISE EXCEPTION 'Proteção da trilha incompleta.'; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_p4_pagamentos) THEN RAISE EXCEPTION 'Livro deveria iniciar vazio.'; END IF;
END $p6_post$;
SELECT jsonb_build_object('piso_p6_instalacao',jsonb_build_object('dados_preservados',true,'tabelas_conferidas',(SELECT count(*) FROM piso_p6_snapshot_antes),'guardas_execucao',6,'guardas_reconferencia',5,'eventos',0,'rls',true)) AS resultado;

COMMIT;
