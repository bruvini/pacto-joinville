-- P1b — conferência documental versionada, com bloqueio financeiro conservador.
-- Sem alteração de valores ou registros existentes. P3 deverá substituir a trava por autorização financeira transacional.
BEGIN;
ALTER TABLE public.piso_competencias ADD COLUMN IF NOT EXISTS portaria_conferencia jsonb;
CREATE OR REPLACE FUNCTION public.piso_p1b_publicacao(c public.piso_competencias)
RETURNS jsonb LANGUAGE sql IMMUTABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT jsonb_build_object('portaria_gm_numero',c.portaria_gm_numero,'portaria_gm_data_ato',c.portaria_gm_data_ato,'portaria_gm_data_publicacao',c.portaria_gm_data_publicacao,'portaria_gm_url_dou',c.portaria_gm_url_dou,'portaria_gm_edicao',c.portaria_gm_edicao,'portaria_gm_secao',c.portaria_gm_secao,'portaria_gm_pagina',c.portaria_gm_pagina)
$$;
REVOKE ALL ON FUNCTION public.piso_p1b_publicacao(public.piso_competencias) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p1b_publicacao(public.piso_competencias) TO authenticated,service_role;
CREATE OR REPLACE FUNCTION public.piso_p1b_guarda_competencia()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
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
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}
     SELECT * INTO pdf FROM public.piso_arquivos a WHERE a.competencia_id=NEW.id AND a.categoria='portaria_gm' AND a.sha256 ~* '^[a-f0-9]{64}$' ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
     confirmado:=FOUND AND NEW.portaria_conferencia->>'situacao'='nao_relacionado' AND bloqueio AND NEW.portaria_conferencia->>'arquivo_id'=pdf.id::text AND NEW.portaria_conferencia->>'sha256'=pdf.sha256 AND NEW.portaria_conferencia->'publicacao'=public.piso_p1b_publicacao(NEW) AND NEW.valor_apurado_investsus IS NOT NULL AND NEW.valor_homologado IS NULL AND NEW.desconto_saldo IS NULL AND NEW.acerto_contas IS NULL AND NEW.valor_transferido IS NULL;
     IF confirmado IS NOT TRUE THEN RAISE EXCEPTION 'Conclua a conferência da publicação vigente; ausência de valor não é confirmação.' USING ERRCODE='23514'; END IF;
   END IF;
 END LOOP;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p1b_guarda_competencia() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_guarda_competencia ON public.piso_competencias;
CREATE TRIGGER trg_piso_p1b_guarda_competencia BEFORE INSERT OR UPDATE OR DELETE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_competencia();

-- Proteção do PDF vinculado; anexar retificação é permitido, mas o PDF anterior permanece.
CREATE OR REPLACE FUNCTION public.piso_p1b_proteger_pdf()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE;
BEGIN
 IF TG_OP='INSERT' THEN
   IF NEW.categoria='portaria_gm' THEN
     SELECT * INTO c FROM public.piso_competencias WHERE id=NEW.competencia_id FOR NO KEY UPDATE;
     IF NOT FOUND OR c.status='encerrada' THEN RAISE EXCEPTION 'Competência indisponível ou encerrada.' USING ERRCODE='23514'; END IF;
     IF c.portaria_conferencia IS NOT NULL AND c.etapas_concluidas->>'2'='true' AND NOT (2=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[]))) THEN
       UPDATE public.piso_competencias SET etapas_reconferir=array_append(COALESCE(c.etapas_reconferir,'{}'::integer[]),2) WHERE id=c.id;
     END IF;
   END IF;
   RETURN NEW;
 END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=OLD.competencia_id FOR NO KEY UPDATE;
 IF c.portaria_conferencia->>'arquivo_id'=OLD.id::text OR (OLD.categoria='portaria_gm' AND c.portaria_conferencia->>'bloqueio_financeiro'='true') THEN
   RAISE EXCEPTION 'PDF vinculado à conferência federal; preserve a evidência e anexe nova versão.' USING ERRCODE='23514';
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p1b_proteger_pdf() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_proteger_pdf ON public.piso_arquivos;
CREATE TRIGGER trg_piso_p1b_proteger_pdf BEFORE INSERT OR UPDATE OR DELETE ON public.piso_arquivos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_proteger_pdf();

-- Trava de execução: alterações em fatos financeiros, não rascunhos administrativos.
CREATE OR REPLACE FUNCTION public.piso_p1b_guarda_execucao()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE cid uuid; j jsonb:=to_jsonb(NEW); ant jsonb:='{}'; c public.piso_competencias%ROWTYPE; tipo text; campo text; campos text[]; relevante boolean:=false;
BEGIN
 IF TG_OP='UPDATE' THEN ant:=to_jsonb(OLD); END IF;
 IF TG_OP='DELETE' THEN j:=to_jsonb(OLD); END IF;
 IF TG_TABLE_NAME='piso_obrigacoes' THEN
   SELECT competencia_id INTO cid FROM public.piso_participantes WHERE id=(j->>'participante_id')::uuid;
   campos:=ARRAY['valor_empenhado','valor_pago','data_pagamento','valor_anulado','data_movimento_liquidacao','movimento_transmitido','ne_origem_id','data_programacao'];
 ELSIF TG_TABLE_NAME='piso_subempenhos' THEN
   cid:=(j->>'competencia_id')::uuid; campos:=ARRAY['valor'];
 ELSIF TG_TABLE_NAME='piso_documentos' THEN
   cid:=(j->>'competencia_id')::uuid; tipo:=j->>'tipo';
   IF tipo NOT IN ('nota_empenho','aviso_liquidacao','aviso_subempenho','programacao_pagamento','comprovante_pagamento','aviso_anulacao') THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   campos:=ARRAY['numero','numero_sei','link_sei','data_documento','dados'];
 ELSIF TG_TABLE_NAME='piso_encaminhamentos' THEN
   SELECT d.competencia_id,d.tipo INTO cid,tipo FROM public.piso_documentos d WHERE d.id=(j->>'documento_id')::uuid;
   IF tipo NOT IN ('solicitacao_ne','solicitacao_liquidacao','solicitacao_anulacao','nota_empenho','aviso_liquidacao','aviso_subempenho','programacao_pagamento','comprovante_pagamento','aviso_anulacao') OR j->>'acao'<>'encaminhado' THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   relevante:=true; campos:=ARRAY[]::text[];
 ELSIF TG_TABLE_NAME='piso_afc_conciliacoes' THEN
   cid:=(j->>'competencia_id')::uuid;
   IF j->>'situacao' NOT IN ('confirmada','excecao_autorizada') THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   relevante:=true; campos:=ARRAY[]::text[];
 ELSIF TG_TABLE_NAME='piso_notificacoes_email' THEN
   cid:=(j->>'competencia_id')::uuid; campos:=ARRAY['enviado_em'];
 ELSE RAISE EXCEPTION 'Objeto financeiro não previsto.';
 END IF;
 FOREACH campo IN ARRAY campos LOOP
   IF TG_OP IN ('INSERT','DELETE') THEN
     IF j->campo IS NOT NULL AND j->campo NOT IN ('null'::jsonb,'0'::jsonb,'false'::jsonb,'""'::jsonb,'{}'::jsonb,'[]'::jsonb) THEN relevante:=true; END IF;
   ELSIF j->campo IS DISTINCT FROM ant->campo THEN relevante:=true;
   END IF;
 END LOOP;
 IF NOT relevante THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=cid FOR NO KEY UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Competência financeira não localizada.' USING ERRCODE='23514'; END IF;
 IF c.portaria_conferencia->>'bloqueio_financeiro'='true' THEN RAISE EXCEPTION 'Execução financeira excepcional bloqueada até autorização da ACO.' USING ERRCODE='23514'; END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$;
REVOKE ALL ON FUNCTION public.piso_p1b_guarda_execucao() FROM PUBLIC,anon,authenticated;
DO $$ BEGIN
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_obrigacoes;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_subempenhos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_documentos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_encaminhamentos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_afc_conciliacoes;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_afc_conciliacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_notificacoes_email;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_notificacoes_email FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
END $$;
COMMIT;
 ORDER BY a.enviado_em DESC NULLS LAST,a.id DESC LIMIT 1;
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
REVOKE ALL ON FUNCTION public.piso_p1b_guarda_competencia() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_guarda_competencia ON public.piso_competencias;
CREATE TRIGGER trg_piso_p1b_guarda_competencia BEFORE INSERT OR UPDATE OR DELETE ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_competencia();

-- Proteção do PDF vinculado; anexar retificação é permitido, mas o PDF anterior permanece.
CREATE OR REPLACE FUNCTION public.piso_p1b_proteger_pdf()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE;
BEGIN
 IF TG_OP='INSERT' THEN
   IF NEW.categoria='portaria_gm' THEN PERFORM 1 FROM public.piso_competencias WHERE id=NEW.competencia_id FOR NO KEY UPDATE; END IF;
   RETURN NEW;
 END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=OLD.competencia_id FOR NO KEY UPDATE;
 IF c.portaria_conferencia->>'arquivo_id'=OLD.id::text OR (OLD.categoria='portaria_gm' AND c.portaria_conferencia->>'bloqueio_financeiro'='true') THEN
   RAISE EXCEPTION 'PDF vinculado à conferência federal; preserve a evidência e anexe nova versão.' USING ERRCODE='23514';
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p1b_proteger_pdf() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p1b_proteger_pdf ON public.piso_arquivos;
CREATE TRIGGER trg_piso_p1b_proteger_pdf BEFORE INSERT OR UPDATE OR DELETE ON public.piso_arquivos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_proteger_pdf();

-- Trava de execução: alterações em fatos financeiros, não rascunhos administrativos.
CREATE OR REPLACE FUNCTION public.piso_p1b_guarda_execucao()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE cid uuid; j jsonb:=to_jsonb(NEW); ant jsonb:='{}'; c public.piso_competencias%ROWTYPE; tipo text; campo text; campos text[]; relevante boolean:=false;
BEGIN
 IF TG_OP='UPDATE' THEN ant:=to_jsonb(OLD); END IF;
 IF TG_TABLE_NAME='piso_obrigacoes' THEN
   SELECT competencia_id INTO cid FROM public.piso_participantes WHERE id=NEW.participante_id;
   campos:=ARRAY['valor_empenhado','valor_pago','data_pagamento','valor_anulado','data_movimento_liquidacao','movimento_transmitido','ne_origem_id','data_programacao'];
 ELSIF TG_TABLE_NAME='piso_subempenhos' THEN
   cid:=(j->>'competencia_id')::uuid; campos:=ARRAY['valor'];
 ELSIF TG_TABLE_NAME='piso_documentos' THEN
   cid:=(j->>'competencia_id')::uuid; tipo:=j->>'tipo';
   IF tipo NOT IN ('nota_empenho','aviso_liquidacao','aviso_subempenho','programacao_pagamento','comprovante_pagamento','aviso_anulacao') THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   campos:=ARRAY['numero','numero_sei','link_sei','data_documento','dados'];
 ELSIF TG_TABLE_NAME='piso_encaminhamentos' THEN
   SELECT d.competencia_id,d.tipo INTO cid,tipo FROM public.piso_documentos d WHERE d.id=NEW.documento_id;
   IF tipo NOT IN ('solicitacao_ne','solicitacao_liquidacao','solicitacao_anulacao','nota_empenho','aviso_liquidacao','aviso_subempenho','programacao_pagamento','comprovante_pagamento','aviso_anulacao') OR NEW.acao<>'encaminhado' THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   relevante:=true; campos:=ARRAY[]::text[];
 ELSIF TG_TABLE_NAME='piso_afc_conciliacoes' THEN
   cid:=(j->>'competencia_id')::uuid;
   IF NEW.situacao NOT IN ('confirmada','excecao_autorizada') THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
   relevante:=true; campos:=ARRAY[]::text[];
 ELSIF TG_TABLE_NAME='piso_notificacoes_email' THEN
   cid:=(j->>'competencia_id')::uuid; campos:=ARRAY['enviado_em'];
 ELSE RAISE EXCEPTION 'Objeto financeiro não previsto.';
 END IF;
 FOREACH campo IN ARRAY campos LOOP
   IF TG_OP='INSERT' THEN
     IF j->campo IS NOT NULL AND j->campo NOT IN ('null'::jsonb,'0'::jsonb,'false'::jsonb,'""'::jsonb,'{}'::jsonb,'[]'::jsonb) THEN relevante:=true; END IF;
   ELSIF j->campo IS DISTINCT FROM ant->campo THEN relevante:=true;
   END IF;
 END LOOP;
 IF NOT relevante THEN IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW; END IF;
 SELECT * INTO c FROM public.piso_competencias WHERE id=cid FOR NO KEY UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Competência financeira não localizada.' USING ERRCODE='23514'; END IF;
 IF c.portaria_conferencia->>'bloqueio_financeiro'='true' THEN RAISE EXCEPTION 'Execução financeira excepcional bloqueada até autorização da ACO.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p1b_guarda_execucao() FROM PUBLIC,anon,authenticated;
DO $$ BEGIN
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_obrigacoes;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_obrigacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_subempenhos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_subempenhos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_documentos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_documentos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_encaminhamentos;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_encaminhamentos FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_afc_conciliacoes;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_afc_conciliacoes FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
 DROP TRIGGER IF EXISTS trg_piso_p1b_execucao ON public.piso_notificacoes_email;
 CREATE TRIGGER trg_piso_p1b_execucao BEFORE INSERT OR UPDATE OR DELETE ON public.piso_notificacoes_email FOR EACH ROW EXECUTE FUNCTION public.piso_p1b_guarda_execucao();
END $$;
COMMIT;
