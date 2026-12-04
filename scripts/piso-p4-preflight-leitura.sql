-- Somente leitura. Não instala P4, não grava dados, não consulta dados pessoais.
WITH esperado(assinatura,corpo) AS (VALUES
 ('piso_p1b_guarda_competencia()',$baseline$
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
$baseline$),
 ('piso_derivar_valor_obrigacao()',$baseline$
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
$baseline$),
 ('piso_sincronizar_obrigacoes_conciliadas(uuid)',$baseline$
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
$baseline$),
 ('piso_validar_subempenho()',$baseline$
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
$baseline$),
 ('piso_validar_somas_conclusao()',$baseline$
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
$baseline$)
), funcoes AS (
 SELECT e.assinatura, p.oid IS NOT NULL AS existe, COALESCE(regexp_replace(p.prosrc,'[[:space:]]+','','g')=regexp_replace(e.corpo,'[[:space:]]+','','g'),false) AS corpo_confere,
 p.prosecdef AS security_definer, p.proconfig AS configuracao, p.proacl::text AS acl
 FROM esperado e LEFT JOIN pg_proc p ON p.oid=to_regprocedure('public.'||e.assinatura)
), alvos AS (SELECT c.oid,c.relname,c.relrowsecurity,c.relforcerowsecurity FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relname IN ('piso_competencias','piso_participantes','piso_obrigacoes','piso_subempenhos','piso_documentos','piso_encaminhamentos','piso_documento_assinaturas','piso_afc_conciliacoes','piso_afc_contas_fms','piso_notificacoes_email','piso_arquivos','piso_assinatura_matriz')),
gatilhos AS (SELECT a.relname,t.tgname,t.tgenabled,p.proname,pg_get_triggerdef(t.oid) AS definicao FROM alvos a JOIN pg_trigger t ON t.tgrelid=a.oid JOIN pg_proc p ON p.oid=t.tgfoid WHERE NOT t.tgisinternal),
politicas AS (SELECT tablename,policyname,roles,cmd,qual,with_check FROM pg_policies WHERE schemaname='public' AND tablename IN (SELECT relname FROM alvos))
SELECT jsonb_build_object('funcoes', (SELECT jsonb_agg(to_jsonb(f) ORDER BY f.assinatura) FROM funcoes AS f),
 'contratos_conferem', (SELECT bool_and(corpo_confere) FROM funcoes),
 'rls', (SELECT jsonb_agg(jsonb_build_object('tabela',relname,'habilitada',relrowsecurity,'forcada',relforcerowsecurity) ORDER BY relname) FROM alvos),
 'gatilhos',(SELECT jsonb_agg(to_jsonb(g) ORDER BY g.relname,g.tgname) FROM gatilhos AS g),
 'politicas',(SELECT jsonb_agg(to_jsonb(p) ORDER BY p.tablename,p.policyname) FROM politicas AS p)) AS preflight_p4;
