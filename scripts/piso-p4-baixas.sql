-- Candidata P4: executar APENAS no banco sintético, após piso-p4-execucao.sql.
BEGIN;
DO $$ BEGIN IF current_database()<>'piso_p1b_fixture' THEN RAISE EXCEPTION 'P4 ainda em homologação; instalação produtiva bloqueada.'; END IF; END $$;
CREATE TABLE public.piso_p4_baixas_bancarias (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 competencia_id uuid NOT NULL REFERENCES public.piso_competencias(id) ON DELETE RESTRICT,
 conta_id uuid NOT NULL REFERENCES public.piso_afc_contas_fms(id) ON DELETE RESTRICT,
 decisao_id text NOT NULL, evento_ids uuid[] NOT NULL,
 debito numeric(16,2) NOT NULL CHECK(debito>=0), residual numeric(16,2) NOT NULL CHECK(residual>=0),
 reserva_anterior numeric(16,2) NOT NULL, reserva_posterior numeric(16,2) NOT NULL CHECK(reserva_posterior>=0),
 anterior jsonb NOT NULL, posterior jsonb NOT NULL, justificativa text NOT NULL,
 proposto_por uuid NOT NULL, proposto_em timestamptz NOT NULL DEFAULT now(),
 aprovado_por uuid, aprovado_em timestamptz, transacao bigint, cancelado_por uuid, cancelado_em timestamptz,
 CHECK(reserva_posterior=reserva_anterior-debito-residual), CHECK(debito+residual>0),
 CHECK((aprovado_em IS NULL AND aprovado_por IS NULL AND transacao IS NULL) OR (aprovado_em IS NOT NULL AND aprovado_por IS NOT NULL AND transacao IS NOT NULL)),
 CHECK((cancelado_em IS NULL AND cancelado_por IS NULL) OR (cancelado_em IS NOT NULL AND cancelado_por IS NOT NULL AND aprovado_em IS NULL))
);
CREATE UNIQUE INDEX piso_p4_baixas_extrato_unico ON public.piso_p4_baixas_bancarias(conta_id,(posterior->>'documento_sei')) WHERE aprovado_em IS NOT NULL;
CREATE INDEX piso_p4_baixas_comp_idx ON public.piso_p4_baixas_bancarias(competencia_id);
ALTER TABLE public.piso_p4_baixas_bancarias ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.piso_p4_baixas_bancarias FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.piso_p4_baixas_bancarias TO authenticated,service_role;
CREATE POLICY "piso p4 baixas read" ON public.piso_p4_baixas_bancarias FOR SELECT TO authenticated USING(public.has_any_role(auth.uid(),ARRAY['acp','aco','admin']::public.app_role[]));
ALTER TABLE public.piso_p4_pagamentos ADD COLUMN baixa_id uuid REFERENCES public.piso_p4_baixas_bancarias(id) ON DELETE RESTRICT;

CREATE OR REPLACE FUNCTION public.piso_p4_snapshot_conta(a public.piso_afc_contas_fms)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT jsonb_build_object('conta_id',a.id,'identificacao',a.identificacao,'data_saldo',a.data_saldo,'saldo_bancario',a.saldo_bancario,'compromissos_preexistentes',a.compromissos_preexistentes,'documento_sei',a.documento_sei,'documento_link',a.documento_link)
$$;
CREATE OR REPLACE FUNCTION public.piso_p4_snapshot_valido(a public.piso_afc_contas_fms,p_original jsonb)
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 WITH RECURSIVE cadeia(foto) AS (
 SELECT p_original-'outras_reservas'-'disponibilidade'
 UNION SELECT b.posterior FROM cadeia c JOIN public.piso_p4_baixas_bancarias b ON b.conta_id=a.id AND b.anterior=c.foto WHERE b.aprovado_em IS NOT NULL
 ) SELECT EXISTS(SELECT 1 FROM cadeia WHERE foto=public.piso_p4_snapshot_conta(a))
$$;
CREATE OR REPLACE FUNCTION public.piso_p4_baixado(p_comp uuid)
RETURNS numeric LANGUAGE sql STABLE SECURITY INVOKER SET search_path='' AS $$
 SELECT COALESCE(sum(valor),0) FROM public.piso_p4_pagamentos WHERE competencia_id=p_comp AND baixa_id IS NOT NULL AND pago_em IS NOT NULL
$$;
REVOKE ALL ON FUNCTION public.piso_p4_snapshot_conta(public.piso_afc_contas_fms),public.piso_p4_snapshot_valido(public.piso_afc_contas_fms,jsonb),public.piso_p4_baixado(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.piso_p4_snapshot_conta(public.piso_afc_contas_fms),public.piso_p4_snapshot_valido(public.piso_afc_contas_fms,jsonb),public.piso_p4_baixado(uuid) TO authenticated,service_role;

-- Calcula a baixa exclusivamente a partir dos fatos registrados.
CREATE OR REPLACE FUNCTION public.piso_p4_calcular_baixa(p_comp uuid,p_eventos uuid[],p_residual boolean)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE; r public.piso_afc_conciliacoes%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE; deb numeric; qtd integer; res numeric:=0; pago numeric; baixado numeric; autorizado numeric; outras numeric; ultima date;
BEGIN
 SELECT * INTO c FROM public.piso_competencias WHERE id=p_comp;
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=p_comp;
 IF c.id IS NULL OR r.id IS NULL OR r.autorizacao_saldo_anterior IS NULL OR r.situacao NOT IN ('confirmada','reconferir') OR r.conta_id IS NULL OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Reserva excepcional não localizada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id=r.conta_id;
 IF NOT FOUND OR a.saldo_bancario IS NULL OR a.compromissos_preexistentes IS NULL OR a.data_saldo IS NULL OR p_eventos IS NULL OR p_residual IS NULL OR EXISTS(SELECT 1 FROM unnest(p_eventos) e WHERE e IS NULL) OR cardinality(p_eventos)<>(SELECT count(DISTINCT e) FROM unnest(p_eventos) e) THEN RAISE EXCEPTION 'Seleção de eventos ou extrato inválido.' USING ERRCODE='23514'; END IF;
 SELECT COALESCE(sum(valor),0),count(*),max(data_pagamento) INTO deb,qtd,ultima FROM public.piso_p4_pagamentos WHERE competencia_id=c.id AND id=ANY(p_eventos) AND pago_em IS NOT NULL AND baixa_id IS NULL;
 IF qtd<>cardinality(p_eventos) OR deb>r.valor_reservado THEN RAISE EXCEPTION 'Evento já conciliado, não pago, fora do escopo ou acima da reserva.' USING ERRCODE='23514'; END IF;
 baixado:=public.piso_p4_baixado(c.id);
 autorizado:=(r.autorizacao_saldo_anterior->>'valor_autorizado')::numeric;
 SELECT COALESCE(sum(valor),0) INTO pago FROM public.piso_p4_pagamentos WHERE competencia_id=c.id AND pago_em IS NOT NULL;
 IF autorizado IS NULL OR pago>autorizado OR r.valor_reservado-deb<greatest(autorizado-baixado-deb,0) THEN RAISE EXCEPTION 'Reserva inconsistente com a cobertura acumulada.' USING ERRCODE='23514'; END IF;
 IF p_residual THEN
   IF c.status<>'encerrada' OR pago IS DISTINCT FROM c.valor_apurado_investsus OR baixado+deb IS DISTINCT FROM pago OR NOT public.piso_p4_eventos_prontos(c.id,false) OR NOT public.piso_p4_eventos_prontos(c.id,true) OR NOT public.piso_p4_etapas_prontas(c,ARRAY[1,2,3,4,5,6,7,8,9]) THEN RAISE EXCEPTION 'Liberação residual exige encerramento integral e todos os débitos conciliados.' USING ERRCODE='23514'; END IF;
   res:=r.valor_reservado-deb;
 END IF;
 IF deb+res<=0 OR a.saldo_bancario<deb THEN RAISE EXCEPTION 'Sem baixa ou liberação válida.' USING ERRCODE='23514'; END IF;
 SELECT COALESCE(sum(valor_reservado),0) INTO outras FROM public.piso_afc_conciliacoes WHERE conta_id=a.id AND competencia_id<>c.id AND situacao IN ('confirmada','reconferir');
 IF a.saldo_bancario-deb-a.compromissos_preexistentes-outras-(r.valor_reservado-deb-res)<0 THEN RAISE EXCEPTION 'Extrato não comporta as demais reservas.' USING ERRCODE='23514'; END IF;
 RETURN jsonb_build_object('conta_id',a.id,'decisao_id',r.autorizacao_saldo_anterior->>'id','anterior',public.piso_p4_snapshot_conta(a),'debito',deb,'residual',res,'reserva_anterior',r.valor_reservado,'reserva_posterior',r.valor_reservado-deb-res,'ultima_data_pagamento',ultima);
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_calcular_baixa(uuid,uuid[],boolean) FROM PUBLIC,anon,authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_propor_baixa(p_comp uuid,p_eventos uuid[],p_residual boolean,p_saldo numeric,p_sei text,p_link text,p_data date,p_justificativa text)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE r public.piso_afc_conciliacoes%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE; v jsonb; posterior jsonb; novo uuid;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_role(auth.uid(),'admin'::public.app_role) THEN RAISE EXCEPTION 'Proposta de extrato reservada ao Admin.' USING ERRCODE='42501'; END IF;
 IF current_setting('transaction_isolation')<>'read committed' OR NOT public.piso_p4_evidencia_valida(p_sei,p_link,p_data) OR COALESCE(length(btrim(p_justificativa)),0)<20 THEN RAISE EXCEPTION 'Extrato e justificativa documental obrigatórios.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.piso_competencias WHERE id=p_comp FOR UPDATE;
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=p_comp FOR UPDATE;
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id=r.conta_id FOR UPDATE;
 v:=public.piso_p4_calcular_baixa(p_comp,p_eventos,p_residual);
 IF p_saldo IS DISTINCT FROM a.saldo_bancario-(v->>'debito')::numeric OR p_data<a.data_saldo OR p_data<COALESCE((v->>'ultima_data_pagamento')::date,a.data_saldo) OR btrim(p_sei)=a.documento_sei OR EXISTS(SELECT 1 FROM public.piso_p4_baixas_bancarias b WHERE b.conta_id=a.id AND b.aprovado_em IS NOT NULL AND b.posterior->>'documento_sei'=btrim(p_sei)) THEN RAISE EXCEPTION 'O novo extrato deve refletir exatamente os débitos selecionados, sem outros movimentos, e ter evidência própria.' USING ERRCODE='23514'; END IF;
 posterior:=(v->'anterior')||jsonb_build_object('saldo_bancario',p_saldo,'data_saldo',p_data,'documento_sei',btrim(p_sei),'documento_link',btrim(p_link));
 INSERT INTO public.piso_p4_baixas_bancarias(competencia_id,conta_id,decisao_id,evento_ids,debito,residual,reserva_anterior,reserva_posterior,anterior,posterior,justificativa,proposto_por)
 VALUES(p_comp,a.id,v->>'decisao_id',p_eventos,(v->>'debito')::numeric,(v->>'residual')::numeric,(v->>'reserva_anterior')::numeric,(v->>'reserva_posterior')::numeric,v->'anterior',posterior,btrim(p_justificativa),auth.uid()) RETURNING id INTO novo;
 RETURN novo;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_propor_baixa(uuid,uuid[],boolean,numeric,text,text,date,text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_propor_baixa(uuid,uuid[],boolean,numeric,text,text,date,text) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_confirmar_baixa(p_baixa uuid,p_confirmo boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE b public.piso_p4_baixas_bancarias%ROWTYPE; r public.piso_afc_conciliacoes%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE; v jsonb; n integer;
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_role(auth.uid(),'aco'::public.app_role) THEN RAISE EXCEPTION 'Confirmação de baixa reservada à ACO.' USING ERRCODE='42501'; END IF;
 IF p_confirmo IS DISTINCT FROM true OR current_setting('transaction_isolation')<>'read committed' THEN RAISE EXCEPTION 'Confirme a conciliação formal.' USING ERRCODE='23514'; END IF;
 SELECT * INTO b FROM public.piso_p4_baixas_bancarias WHERE id=p_baixa;
 IF NOT FOUND THEN RAISE EXCEPTION 'Proposta não localizada.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.piso_competencias WHERE id=b.competencia_id FOR UPDATE;
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=b.competencia_id FOR UPDATE;
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id=b.conta_id FOR UPDATE;
 SELECT * INTO b FROM public.piso_p4_baixas_bancarias WHERE id=p_baixa FOR UPDATE;
 IF b.aprovado_em IS NOT NULL OR b.cancelado_em IS NOT NULL OR b.proposto_por=auth.uid() THEN RAISE EXCEPTION 'Proposta já resolvida ou segregação de funções não satisfeita.' USING ERRCODE='42501'; END IF;
 v:=public.piso_p4_calcular_baixa(b.competencia_id,b.evento_ids,b.residual>0);
 IF b.anterior IS DISTINCT FROM v->'anterior' OR b.decisao_id IS DISTINCT FROM v->>'decisao_id' OR b.conta_id IS DISTINCT FROM (v->>'conta_id')::uuid OR b.debito IS DISTINCT FROM (v->>'debito')::numeric OR b.residual IS DISTINCT FROM (v->>'residual')::numeric OR b.reserva_anterior IS DISTINCT FROM (v->>'reserva_anterior')::numeric OR b.reserva_posterior IS DISTINCT FROM (v->>'reserva_posterior')::numeric THEN RAISE EXCEPTION 'Extrato, decisão ou reserva mudou; registre nova proposta.' USING ERRCODE='40001'; END IF;
 UPDATE public.piso_p4_baixas_bancarias SET aprovado_por=auth.uid(),aprovado_em=now(),transacao=txid_current() WHERE id=b.id;
 UPDATE public.piso_p4_pagamentos SET baixa_id=b.id WHERE id=ANY(b.evento_ids) AND baixa_id IS NULL AND pago_em IS NOT NULL;
 GET DIAGNOSTICS n=ROW_COUNT;
 IF n<>cardinality(b.evento_ids) THEN RAISE EXCEPTION 'Conciliação de eventos incompleta.' USING ERRCODE='23514'; END IF;
 UPDATE public.piso_afc_contas_fms SET saldo_bancario=(b.posterior->>'saldo_bancario')::numeric,data_saldo=(b.posterior->>'data_saldo')::date,documento_sei=b.posterior->>'documento_sei',documento_link=b.posterior->>'documento_link' WHERE id=a.id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Extrato não atualizado.' USING ERRCODE='23514'; END IF;
 UPDATE public.piso_afc_conciliacoes SET valor_reservado=b.reserva_posterior WHERE id=r.id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Reserva não atualizada.' USING ERRCODE='23514'; END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_confirmar_baixa(uuid,boolean) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_confirmar_baixa(uuid,boolean) TO authenticated;
CREATE OR REPLACE FUNCTION public.piso_p4_cancelar_baixa(p_baixa uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
BEGIN
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['admin','aco']::public.app_role[]) THEN RAISE EXCEPTION 'Perfil não autorizado.' USING ERRCODE='42501'; END IF;
 UPDATE public.piso_p4_baixas_bancarias SET cancelado_por=auth.uid(),cancelado_em=now() WHERE id=p_baixa AND aprovado_em IS NULL AND cancelado_em IS NULL;
 IF NOT FOUND THEN RAISE EXCEPTION 'Proposta não pendente.' USING ERRCODE='23514'; END IF;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p4_cancelar_baixa(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.piso_p4_cancelar_baixa(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.piso_p4_cobertura(c public.piso_competencias)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE r public.piso_afc_conciliacoes%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE; pdf public.piso_arquivos%ROWTYPE; d jsonb; item record; v numeric; t numeric:=0; devido numeric:=0; sub numeric; pago numeric; outros numeric; aloc jsonb:='{}'; pub jsonb; qtd integer:=0;
BEGIN
 IF c.tipo_parcela<>'mensal' OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' OR c.portaria_conferencia->>'situacao' IS DISTINCT FROM 'nao_relacionado'
 OR c.valor_apurado_investsus IS NULL OR c.valor_apurado_investsus<=0 OR c.valor_homologado IS NOT NULL OR c.desconto_saldo IS NOT NULL OR c.acerto_contas IS NOT NULL OR c.valor_transferido IS NOT NULL OR COALESCE(c.credito_fms_valor,0)<>0
 OR c.etapas_concluidas->>'1' IS DISTINCT FROM 'true' OR c.etapas_concluidas->>'2' IS DISTINCT FROM 'true' OR COALESCE(c.etapas_reconferir,'{}'::integer[]) && ARRAY[1,2] THEN RETURN NULL; END IF;
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=c.id AND situacao='confirmada';
 IF NOT FOUND OR r.autorizacao_saldo_anterior IS NULL OR r.conta_id IS NULL THEN RETURN NULL; END IF;
 d:=r.autorizacao_saldo_anterior;
 IF d->>'origem' IS DISTINCT FROM 'saldo_anterior' OR NULLIF(d->>'autorizado_por','') IS NULL OR d->>'id' IS NULL OR d->'conferencia_federal' IS DISTINCT FROM c.portaria_conferencia OR d->'manifestacao' IS DISTINCT FROM c.manifestacao_financeira_afc OR (d->>'apurado')::numeric IS DISTINCT FROM c.valor_apurado_investsus THEN RETURN NULL; END IF;
 SELECT * INTO pdf FROM public.piso_arquivos WHERE competencia_id=c.id AND categoria='portaria_gm' AND sha256 ~* '^[a-f0-9]{64}$' ORDER BY enviado_em DESC NULLS LAST,id DESC LIMIT 1;
 IF NOT FOUND OR c.portaria_conferencia->>'arquivo_id' IS DISTINCT FROM pdf.id::text OR c.portaria_conferencia->>'sha256' IS DISTINCT FROM pdf.sha256 OR c.portaria_conferencia->'publicacao' IS DISTINCT FROM public.piso_p1b_publicacao(c) THEN RETURN NULL; END IF;
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id=r.conta_id;
 IF NOT FOUND OR a.saldo_bancario IS NULL OR a.compromissos_preexistentes IS NULL OR a.data_saldo IS NULL OR NOT public.piso_p4_snapshot_valido(a,d->'extrato') THEN RETURN NULL; END IF;
 SELECT COALESCE(sum(valor_reservado),0) INTO outros FROM public.piso_afc_conciliacoes WHERE conta_id=a.id AND situacao IN ('confirmada','reconferir') AND competencia_id<>c.id;
 IF r.valor_reservado<0 OR r.valor_reservado+outros>a.saldo_bancario-a.compromissos_preexistentes OR jsonb_typeof(d->'distribuicao') IS DISTINCT FROM 'object' THEN RETURN NULL; END IF;
 FOR item IN SELECT id,valor_devido FROM public.piso_participantes WHERE competencia_id=c.id AND NOT sem_elegiveis LOOP
   qtd:=qtd+1;
   v:=(d->'distribuicao'->item.id::text->>'autorizado')::numeric;
   IF item.valor_devido IS NULL OR v IS NULL OR v<0 OR v>item.valor_devido OR (d->'distribuicao'->item.id::text->>'devido')::numeric IS DISTINCT FROM item.valor_devido THEN RETURN NULL; END IF;
   SELECT COALESCE(sum(s.valor),0) INTO sub FROM public.piso_subempenhos s WHERE s.participante_id=item.id AND s.competencia_id=c.id;
   SELECT COALESCE(sum(o.valor_pago),0) INTO pago FROM public.piso_obrigacoes o WHERE o.participante_id=item.id;
   IF sub>v OR pago>v OR pago>sub OR EXISTS(SELECT 1 FROM public.piso_obrigacoes o WHERE o.participante_id=item.id AND COALESCE(o.valor_pago,0)>(SELECT COALESCE(sum(s.valor),0) FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id)) THEN RETURN NULL; END IF;
   t:=t+v; devido:=devido+item.valor_devido;
   aloc:=aloc||jsonb_build_object(item.id::text,jsonb_build_object('autorizado',v,'devido',item.valor_devido,'subempenhado',sub,'pago',pago));
 END LOOP;
 IF qtd=0 OR (SELECT count(*) FROM jsonb_object_keys(d->'distribuicao'))<>qtd OR devido IS DISTINCT FROM c.valor_apurado_investsus OR t<=0 OR t IS DISTINCT FROM (d->>'valor_autorizado')::numeric OR r.valor_reservado<greatest(t-public.piso_p4_baixado(c.id),0) THEN RETURN NULL; END IF;
 IF EXISTS(SELECT 1 FROM public.piso_participantes p JOIN public.piso_obrigacoes o ON o.participante_id=p.id WHERE p.competencia_id=c.id AND p.sem_elegiveis AND (COALESCE(o.valor_pago,0)>0 OR EXISTS(SELECT 1 FROM public.piso_subempenhos s WHERE s.obrigacao_id=o.id AND COALESCE(s.valor,0)>0))) THEN RETURN NULL; END IF;
 pub:=c.municipal_config->'publicacao_conferida';
 RETURN jsonb_build_object('decisao_id',d->>'id','autorizado',t,'reservado',r.valor_reservado,'apurado',devido,'saldo_nao_coberto',devido-t,'distribuicao',aloc,
 'municipal_vigente',c.etapas_concluidas->>'3'='true' AND NOT (3=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[]))) AND c.total_publicado_municipal IS NOT NULL AND c.total_publicado_municipal=devido AND NULLIF(btrim(c.municipal_config->>'portaria_numero'),'') IS NOT NULL AND pub->>'origem'='conferencia_manual_documental' AND (pub->>'valor')::numeric=c.total_publicado_municipal AND EXISTS(SELECT 1 FROM public.piso_documentos p WHERE p.competencia_id=c.id AND p.tipo='portaria_municipal' AND p.id::text=pub->>'documento_id' AND p.numero_sei=pub->>'numero_sei' AND NULLIF(btrim(p.numero_sei),'') IS NOT NULL AND p.link_sei ~ '^https://' AND p.data_documento IS NOT NULL),
 'etapa4_vigente',c.etapas_concluidas->>'4'='true' AND NOT (4=ANY(COALESCE(c.etapas_reconferir,'{}'::integer[]))));
END;
$$;

CREATE OR REPLACE FUNCTION public.piso_p4_diagnostico_reserva(p_competencia uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE r public.piso_afc_conciliacoes%ROWTYPE; a public.piso_afc_contas_fms%ROWTYPE; v_pago numeric; v_sub numeric; v_outros numeric; v_aut numeric;
BEGIN
 SELECT * INTO r FROM public.piso_afc_conciliacoes WHERE competencia_id=p_competencia;
 IF NOT FOUND OR r.autorizacao_saldo_anterior IS NULL THEN RETURN NULL; END IF;
 SELECT * INTO a FROM public.piso_afc_contas_fms WHERE id=r.conta_id;
 IF NOT FOUND THEN RETURN NULL; END IF;
 SELECT COALESCE(sum(o.valor_pago),0) INTO v_pago FROM public.piso_obrigacoes o JOIN public.piso_participantes p ON p.id=o.participante_id WHERE p.competencia_id=p_competencia;
 SELECT COALESCE(sum(s.valor),0) INTO v_sub FROM public.piso_subempenhos s WHERE s.competencia_id=p_competencia;
 SELECT COALESCE(sum(x.valor_reservado),0) INTO v_outros FROM public.piso_afc_conciliacoes x WHERE x.conta_id=a.id AND x.competencia_id<>p_competencia AND x.situacao IN ('confirmada','reconferir');
 v_aut:=(r.autorizacao_saldo_anterior->>'valor_autorizado')::numeric;
 RETURN jsonb_build_object('decisao_id',r.autorizacao_saldo_anterior->>'id','situacao',r.situacao,'data_extrato',a.data_saldo,'saldo_extrato',a.saldo_bancario,'compromissos_preexistentes',a.compromissos_preexistentes,'outras_reservas',v_outros,
 'autorizado',v_aut,'reservado',r.valor_reservado,'subempenhado',v_sub,'pago',v_pago,'autorizado_a_pagar',greatest(v_aut-v_pago,0),'valor_baixado',public.piso_p4_baixado(p_competencia),'reserva_acima_da_autorizacao',greatest(r.valor_reservado-greatest(v_aut-public.piso_p4_baixado(p_competencia),0),0),
 'disponibilidade_no_extrato_registrado',a.saldo_bancario-a.compromissos_preexistentes-v_outros-r.valor_reservado,
 'baixa_pendente',v_pago>public.piso_p4_baixado(p_competencia) OR r.valor_reservado>greatest(v_aut-public.piso_p4_baixado(p_competencia),0),'liberacao_automatica',false);
END;
$$;

CREATE OR REPLACE FUNCTION public.piso_p4_estado(p_competencia uuid)
RETURNS jsonb LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE c public.piso_competencias%ROWTYPE; v jsonb;
BEGIN
 SELECT * INTO c FROM public.piso_competencias WHERE id=p_competencia;
 IF NOT FOUND OR c.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RETURN NULL; END IF;
 v:=public.piso_p4_cobertura(c);
 RETURN jsonb_build_object('integrada',true,'vigente',v IS NOT NULL,'cobertura',v,'reserva',public.piso_p4_diagnostico_reserva(p_competencia),'eventos',COALESCE((SELECT jsonb_agg(to_jsonb(e) ORDER BY e.programado_em,e.id) FROM public.piso_p4_pagamentos e WHERE e.competencia_id=p_competencia),'[]'::jsonb),'baixas',COALESCE((SELECT jsonb_agg(to_jsonb(b)-'transacao' ORDER BY b.proposto_em,b.id) FROM public.piso_p4_baixas_bancarias b WHERE b.competencia_id=p_competencia),'[]'::jsonb));
END;
$$;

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
 IF (COALESCE(r.valor_reservado,0)>0 OR public.piso_p4_baixado(c.id)>0) AND (r.autorizacao_saldo_anterior IS NULL OR r.conta_id::text IS DISTINCT FROM m->>'conta_id') THEN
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
 reserva:=greatest(total-public.piso_p4_baixado(c.id),COALESCE(r.valor_reservado,0));
 IF reserva>livre THEN RAISE EXCEPTION 'Disponibilidade insuficiente após reservas concorrentes.' USING ERRCODE='23514'; END IF;
 foto:=jsonb_build_object('conta_id',a.id,'identificacao',a.identificacao,'data_saldo',a.data_saldo,'saldo_bancario',a.saldo_bancario,'compromissos_preexistentes',a.compromissos_preexistentes,'documento_sei',a.documento_sei,'documento_link',a.documento_link,'outras_reservas',outras,'disponibilidade',livre);
 decisao:=jsonb_build_object('id',gen_random_uuid(),'autorizado_por',auth.uid(),'autorizado_em',now(),'valor_autorizado',total,'valor_reservado',reserva,'saldo_nao_coberto',devido-total,'distribuicao',linhas,'extrato',foto,'manifestacao',m,'conferencia_federal',c.portaria_conferencia,'apurado',c.valor_apurado_investsus,'origem','saldo_anterior','autoriza_execucao',false);
 INSERT INTO public.piso_afc_conciliacoes(competencia_id,conta_id,situacao,valor_reservado,justificativa,autorizacao_saldo_anterior)
 VALUES(c.id,a.id,'confirmada',reserva,m->>'justificativa',decisao)
 ON CONFLICT(competencia_id) DO UPDATE SET conta_id=excluded.conta_id,situacao=excluded.situacao,valor_reservado=excluded.valor_reservado,justificativa=excluded.justificativa,autorizacao_saldo_anterior=excluded.autorizacao_saldo_anterior;
 RETURN decisao;
END;
$$;

CREATE OR REPLACE FUNCTION public.piso_p3a_guardar_manifestacao()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
DECLARE p jsonb; s text; conta public.piso_afc_contas_fms%ROWTYPE; outras numeric; disponivel numeric; valor numeric; foto jsonb;
BEGIN
 IF TG_OP='INSERT' THEN
   IF NEW.manifestacao_financeira_afc IS NOT NULL THEN RAISE EXCEPTION 'Registre manifestação depois da abertura da competência.' USING ERRCODE='23514'; END IF;
   RETURN NEW;
 END IF;
 IF NEW.manifestacao_financeira_afc IS NOT DISTINCT FROM OLD.manifestacao_financeira_afc THEN RETURN NEW; END IF;
 IF auth.uid() IS NULL OR NOT public.has_any_role(auth.uid(),ARRAY['aco']::public.app_role[]) THEN RAISE EXCEPTION 'Manifestação financeira restrita à ACO.' USING ERRCODE='42501'; END IF;
 IF OLD.status='encerrada' OR OLD.tipo_parcela='decimo_terceiro' OR OLD.portaria_conferencia->>'bloqueio_financeiro' IS DISTINCT FROM 'true' THEN RAISE EXCEPTION 'Manifestação exige competência excepcional aberta.' USING ERRCODE='23514'; END IF;
 p:=NEW.manifestacao_financeira_afc;
 IF p IS NULL OR jsonb_typeof(p)<>'object' OR (p-'situacao'-'conta_id'-'valor_proposto'-'numero_sei'-'link_sei'-'justificativa'-'fundamentacao'-'referencia_orcamentaria')<>'{}'::jsonb THEN RAISE EXCEPTION 'Pedido inválido; autoria e valores derivados pertencem ao servidor.' USING ERRCODE='23514'; END IF;
 s:=p->>'situacao';
 IF COALESCE(s,'') NOT IN ('em_analise','sem_saldo','saldo_em_avaliacao') OR COALESCE(length(btrim(p->>'justificativa')),0)<20 OR NULLIF(btrim(p->>'numero_sei'),'') IS NULL OR COALESCE(p->>'link_sei','') !~ '^https://[^[:space:]/]+(/[^[:space:]]*)?$' THEN RAISE EXCEPTION 'Informe situação, justificativa e evidência SEI.' USING ERRCODE='23514'; END IF;
 IF s='saldo_em_avaliacao' THEN
   IF COALESCE(p->>'valor_proposto','') !~ '^[0-9]{1,14}(\.[0-9]{1,2})?$' OR NULLIF(btrim(p->>'fundamentacao'),'') IS NULL OR NULLIF(btrim(p->>'referencia_orcamentaria'),'') IS NULL THEN RAISE EXCEPTION 'Informe valor proposto, fundamento e referência orçamentária.' USING ERRCODE='23514'; END IF;
   valor:=(p->>'valor_proposto')::numeric;
   IF valor<=0 OR NEW.valor_apurado_investsus IS NULL OR valor>NEW.valor_apurado_investsus THEN RAISE EXCEPTION 'Valor proposto fora da apuração.' USING ERRCODE='23514'; END IF;
   SELECT * INTO conta FROM public.piso_afc_contas_fms a WHERE a.id::text=p->>'conta_id';
   IF NOT FOUND OR conta.saldo_bancario IS NULL OR conta.compromissos_preexistentes IS NULL OR conta.data_saldo IS NULL OR NULLIF(btrim(conta.documento_sei),'') IS NULL OR COALESCE(conta.documento_link,'') !~ '^https://' THEN RAISE EXCEPTION 'Conta AFC sem extrato e compromissos comprovados.' USING ERRCODE='23514'; END IF;
   SELECT COALESCE(sum(a.valor_reservado),0) INTO outras FROM public.piso_afc_conciliacoes a WHERE a.conta_id=conta.id AND a.competencia_id<>NEW.id AND a.situacao IN ('confirmada','reconferir');
   disponivel:=conta.saldo_bancario-conta.compromissos_preexistentes-outras;
   IF valor>disponivel+(CASE WHEN EXISTS(SELECT 1 FROM public.piso_afc_conciliacoes r WHERE r.competencia_id=NEW.id AND r.conta_id=conta.id AND r.autorizacao_saldo_anterior IS NOT NULL) THEN public.piso_p4_baixado(NEW.id) ELSE 0 END) THEN RAISE EXCEPTION 'Valor proposto acima da disponibilidade aritmética.' USING ERRCODE='23514'; END IF;
   foto:=jsonb_build_object('conta_id',conta.id,'identificacao',conta.identificacao,'data_saldo',conta.data_saldo,'saldo_bancario',conta.saldo_bancario,'compromissos_preexistentes',conta.compromissos_preexistentes,'documento_sei',conta.documento_sei,'documento_link',conta.documento_link,'outras_reservas',outras,'disponibilidade',disponivel);
 ELSE
   IF p->>'valor_proposto' IS NOT NULL OR p->>'conta_id' IS NOT NULL THEN RAISE EXCEPTION 'Situação sem proposta não admite valores de execução.' USING ERRCODE='23514'; END IF;
 END IF;
 NEW.manifestacao_financeira_afc:=p || jsonb_build_object('extrato',foto,'registrado_por',auth.uid(),'registrado_em',now(),'valor_proposto',valor,'autoriza_execucao',false,'reserva_efetuada',false,'conferencia_federal',OLD.portaria_conferencia);
 RETURN NEW;
END;
$$;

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
  IF TG_OP='UPDATE' AND OLD.autorizacao_saldo_anterior IS NOT NULL AND auth.uid() IS NOT NULL AND public.has_role(auth.uid(),'aco'::public.app_role) AND EXISTS(
   SELECT 1 FROM public.piso_p4_baixas_bancarias b WHERE b.competencia_id=OLD.competencia_id AND b.conta_id=OLD.conta_id AND b.decisao_id=OLD.autorizacao_saldo_anterior->>'id' AND b.aprovado_por=auth.uid() AND b.transacao=txid_current() AND b.aprovado_em IS NOT NULL AND b.reserva_anterior=OLD.valor_reservado AND b.reserva_posterior=NEW.valor_reservado)
   AND (to_jsonb(NEW)-'valor_reservado'-'updated_at'-'atualizado_por') IS NOT DISTINCT FROM (to_jsonb(OLD)-'valor_reservado'-'updated_at'-'atualizado_por') THEN
   NEW.updated_at:=now(); NEW.atualizado_por:=auth.uid(); RETURN NEW;
  END IF;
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
      IF NEW.valor_reservado<greatest((NEW.autorizacao_saldo_anterior->>'valor_autorizado')::numeric-public.piso_p4_baixado(NEW.competencia_id),0) OR NEW.conta_id IS NULL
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

CREATE OR REPLACE FUNCTION public.piso_afc_proteger_conta()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND public.has_role(auth.uid(),'aco'::public.app_role) AND EXISTS(
    SELECT 1 FROM public.piso_p4_baixas_bancarias b WHERE b.conta_id=OLD.id AND b.aprovado_por=auth.uid() AND b.transacao=txid_current() AND b.aprovado_em IS NOT NULL AND b.anterior=public.piso_p4_snapshot_conta(OLD) AND b.posterior=public.piso_p4_snapshot_conta(NEW))
    AND (to_jsonb(NEW)-'saldo_bancario'-'data_saldo'-'documento_sei'-'documento_link'-'updated_at'-'atualizado_por') IS NOT DISTINCT FROM (to_jsonb(OLD)-'saldo_bancario'-'data_saldo'-'documento_sei'-'documento_link'-'updated_at'-'atualizado_por') THEN
    NEW.updated_at:=now(); NEW.atualizado_por:=auth.uid(); RETURN NEW;
  END IF;
  IF auth.uid() IS NOT NULL AND
     NOT public.has_any_role(auth.uid(), ARRAY['admin','acp']::public.app_role[]) THEN
    RAISE EXCEPTION 'Acesso restrito à ACP e administradores.';
  END IF;
  IF EXISTS (SELECT 1 FROM public.piso_afc_conciliacoes
    WHERE conta_id=OLD.id AND situacao IN ('confirmada','reconferir')) AND (
    NEW.saldo_bancario IS DISTINCT FROM OLD.saldo_bancario OR
    NEW.compromissos_preexistentes IS DISTINCT FROM OLD.compromissos_preexistentes OR
    NEW.data_saldo IS DISTINCT FROM OLD.data_saldo OR
    NEW.documento_sei IS DISTINCT FROM OLD.documento_sei OR
    NEW.documento_link IS DISTINCT FROM OLD.documento_link
  ) THEN
    RAISE EXCEPTION 'Há conciliação confirmada nesta conta. Reabra as conciliações vinculadas antes de alterar a fonte bancária.';
  END IF;
  NEW.updated_at:=now();
  NEW.atualizado_por:=auth.uid();
  RETURN NEW;
END;
$$;
COMMIT;
