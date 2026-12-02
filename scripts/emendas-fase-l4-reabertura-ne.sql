-- Fase L4 consolidada. Instalação aditiva, sem reabrir nenhuma NE.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
SET LOCAL search_path=public,pg_catalog;
DO $pre$ BEGIN
 IF to_regclass('public.emenda_l3b_recuperacao_painel') IS NULL THEN RAISE EXCEPTION 'Implante L3b antes.'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_anular_residual(uuid, numeric, text, text, text)'::regprocedure)) IS DISTINCT FROM 'ee14fff14adf1ca58c47ce8bbf757266' THEN RAISE EXCEPTION 'Contrato divergente: emenda_anular_residual'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_bloquear_movimento_conciliado()'::regprocedure)) IS DISTINCT FROM 'f07589f1c3af1a7f869230f88bb439ff' THEN RAISE EXCEPTION 'Contrato divergente: emenda_bloquear_movimento_conciliado'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_c_guard_ne_distribuida()'::regprocedure)) IS DISTINCT FROM '2453617c3196b98ab2e2c8b46598b7d1' THEN RAISE EXCEPTION 'Contrato divergente: emenda_c_guard_ne_distribuida'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_conciliar_encerrar_ne(uuid, text, text)'::regprocedure)) IS DISTINCT FROM '37564fcaf0a3122a9517f4ab07f3bf59' THEN RAISE EXCEPTION 'Contrato divergente: emenda_conciliar_encerrar_ne'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_encerrar_competencia_sem_execucao(uuid, uuid, text, text, text)'::regprocedure)) IS DISTINCT FROM 'd66a1df4b17bc9d347a5483edb975cef' THEN RAISE EXCEPTION 'Contrato divergente: emenda_encerrar_competencia_sem_execucao'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_f_conciliacao_validar()'::regprocedure)) IS DISTINCT FROM '1c24a1aeca6e415809e93dfe15aab5bf' THEN RAISE EXCEPTION 'Contrato divergente: emenda_f_conciliacao_validar'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_f_guard_movimento_ne_fechada()'::regprocedure)) IS DISTINCT FROM '868bd59be10c5c1145df038a3b99c96d' THEN RAISE EXCEPTION 'Contrato divergente: emenda_f_guard_movimento_ne_fechada'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_fluxo_validar(uuid, text)'::regprocedure)) IS DISTINCT FROM 'ddd5391e9153334999d40dbba8c476df' THEN RAISE EXCEPTION 'Contrato divergente: emenda_fluxo_validar'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_guard_ne_subempenhada()'::regprocedure)) IS DISTINCT FROM '0d6544420071696fba211f0309307bba' THEN RAISE EXCEPTION 'Contrato divergente: emenda_guard_ne_subempenhada'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_k_rascunho_salvar(uuid, text, integer, jsonb)'::regprocedure)) IS DISTINCT FROM '2803949f86860878201a5222f2333303' THEN RAISE EXCEPTION 'Contrato divergente: emenda_k_rascunho_salvar'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l3_validar_cancelamento(emenda_subempenhos, emenda_subempenhos)'::regprocedure)) IS DISTINCT FROM '23ae0948e91b58215c6617d7fa09a5d1' THEN RAISE EXCEPTION 'Contrato divergente: emenda_l3_validar_cancelamento'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l_concluir_interno(uuid, text, uuid)'::regprocedure)) IS DISTINCT FROM '4d80adb486975e6081efda1a33378cf2' THEN RAISE EXCEPTION 'Contrato divergente: emenda_l_concluir_interno'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l_retificar_link(uuid, integer, text, text, text, date, boolean, uuid)'::regprocedure)) IS DISTINCT FROM '02ac739f5449d5ad63484168c24f1f21' THEN RAISE EXCEPTION 'Contrato divergente: emenda_l_retificar_link'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_l_revisar_interno(uuid, text, text, date, text, text, text, boolean, uuid, boolean)'::regprocedure)) IS DISTINCT FROM '2e1ddb83dcbb2bba2f6c1171574b2334' THEN RAISE EXCEPTION 'Contrato divergente: emenda_l_revisar_interno'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_ne_competencia_validar()'::regprocedure)) IS DISTINCT FROM '38ff2700bafb7908addc1f711948ab6d' THEN RAISE EXCEPTION 'Contrato divergente: emenda_ne_competencia_validar'; END IF;
 IF md5((SELECT prosrc FROM pg_proc WHERE oid='public.emenda_subempenho_validar()'::regprocedure)) IS DISTINCT FROM '091b37573d6bb91604cefa185de4afb2' THEN RAISE EXCEPTION 'Contrato divergente: emenda_subempenho_validar'; END IF;
 IF md5(pg_get_viewdef('public.emenda_f_ne_painel'::regclass,false)) IS DISTINCT FROM '4ccbccfd5186e918af63901674a2909d' THEN RAISE EXCEPTION 'View divergente: emenda_f_ne_painel'; END IF;
 IF md5(pg_get_viewdef('public.emenda_l3b_recuperacao_painel'::regclass,false)) IS DISTINCT FROM '0afa7fa363a2647b2bde221d82eb4ddc' THEN RAISE EXCEPTION 'View divergente: emenda_l3b_recuperacao_painel'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c JOIN public.emenda_solicitacoes s ON s.id=c.solicitacao_id WHERE s.status<>'encerrada')
 OR EXISTS(SELECT 1 FROM public.emenda_solicitacoes s WHERE s.status='encerrada' AND NOT EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.solicitacao_id=s.id))
 THEN RAISE EXCEPTION 'Estado de fechamento histórico divergente; interromper.'; END IF;
END $pre$;
-- L4 CORE START
CREATE TABLE public.emenda_l4_reaberturas(
 id uuid PRIMARY KEY,
 emenda_id uuid NOT NULL REFERENCES public.emendas(id) ON DELETE RESTRICT,
 lancamento_id uuid NOT NULL REFERENCES public.emenda_lancamentos(id) ON DELETE RESTRICT,
 solicitacao_id uuid NOT NULL REFERENCES public.emenda_solicitacoes(id) ON DELETE RESTRICT,
 conciliacao_id uuid NOT NULL UNIQUE REFERENCES public.emenda_conciliacoes_ne(id) ON DELETE RESTRICT,
 motivo text NOT NULL CHECK(length(btrim(motivo)) BETWEEN 10 AND 2000),
 numero_sei text NOT NULL CHECK(length(btrim(numero_sei)) BETWEEN 1 AND 100),
 link_sei text NOT NULL CHECK(link_sei ~* '^https://[^[:space:]]+$' AND length(link_sei)<=2048),
 data_documento date NOT NULL,
 snapshot_anterior jsonb NOT NULL,
 registrado_por uuid NOT NULL REFERENCES auth.users(id),
 registrado_em timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.emenda_l4_reaberturas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_l4_reaberturas FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_l4_reaberturas TO authenticated;
CREATE POLICY emenda_l4_leitura ON public.emenda_l4_reaberturas FOR SELECT TO authenticated
 USING(public.has_any_role((SELECT auth.uid()),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));
CREATE TRIGGER guard_l4_reabertura_imutavel BEFORE UPDATE OR DELETE ON public.emenda_l4_reaberturas FOR EACH ROW EXECUTE FUNCTION public.emenda_f_evidencia_fechamento_imutavel();
CREATE TRIGGER audit_l4_reabertura AFTER INSERT ON public.emenda_l4_reaberturas FOR EACH ROW EXECUTE FUNCTION public.emenda_auditar_lancamento();

-- A vigência é derivada de eventos, nunca de edição/exclusão da fotografia original.
CREATE VIEW public.emenda_l4_conciliacoes_vigentes WITH (security_invoker=true) AS
 SELECT c.* FROM public.emenda_conciliacoes_ne c WHERE NOT EXISTS
 (SELECT 1 FROM public.emenda_l4_reaberturas r WHERE r.conciliacao_id=c.id);
REVOKE ALL ON public.emenda_l4_conciliacoes_vigentes FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_l4_conciliacoes_vigentes TO authenticated;
ALTER TABLE public.emenda_conciliacoes_ne DROP CONSTRAINT emenda_conciliacoes_ne_lancamento_id_key, DROP CONSTRAINT emenda_conciliacoes_ne_solicitacao_id_key;
CREATE INDEX emenda_l4_conc_lanc_idx ON public.emenda_conciliacoes_ne(lancamento_id,conferido_em DESC,id);
CREATE INDEX emenda_l4_conc_sol_idx ON public.emenda_conciliacoes_ne(solicitacao_id);
CREATE INDEX emenda_l4_reab_lanc_idx ON public.emenda_l4_reaberturas(lancamento_id);

CREATE FUNCTION public.emenda_l4_guard_reabertura() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
DECLARE c public.emenda_conciliacoes_ne%ROWTYPE; s public.emenda_solicitacoes%ROWTYPE;
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id AND situacao IN ('ativa','cadastrada') FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Emenda indisponível.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.emenda_l4_conciliacoes_vigentes WHERE id=NEW.conciliacao_id;
 SELECT * INTO s FROM public.emenda_solicitacoes WHERE id=NEW.solicitacao_id;
 IF auth.uid() IS NULL OR NOT coalesce(public.has_any_role(auth.uid(),ARRAY['admin'::public.app_role]),false) OR NEW.registrado_por IS DISTINCT FROM auth.uid()
 THEN RAISE EXCEPTION 'Reabertura exige administrador.' USING ERRCODE='42501'; END IF;
 IF c.id IS NULL OR c.emenda_id<>NEW.emenda_id OR c.lancamento_id<>NEW.lancamento_id OR c.solicitacao_id<>NEW.solicitacao_id OR s.status IS DISTINCT FROM 'encerrada'
 OR c.modelo_financeiro IS NULL OR c.modelo_financeiro NOT IN ('novo_subempenho','sem_movimentacao')
 OR c.total_liberado<>0 OR EXISTS(SELECT 1 FROM public.emenda_liberacoes x WHERE x.lancamento_id=c.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_blocos_pagamento x WHERE x.lancamento_id=c.lancamento_id)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamentos l WHERE l.id=c.lancamento_id AND l.emenda_id=c.emenda_id AND l.solicitacao_id=c.solicitacao_id AND l.status='emitido' AND l.excluido_em IS NULL)
 OR public.emenda_l2b_pendente(c.lancamento_id) IS NOT NULL
 OR NEW.snapshot_anterior->'conciliacao' IS DISTINCT FROM to_jsonb(c)
 THEN RAISE EXCEPTION 'Conciliação não vigente, NE indisponível, legado ou fotografia divergente.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l4_guard_reabertura() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER guard_l4_reabertura BEFORE INSERT ON public.emenda_l4_reaberturas FOR EACH ROW EXECUTE FUNCTION public.emenda_l4_guard_reabertura();

-- A mudança de estado e o registro devem estar na mesma transação.
CREATE FUNCTION public.emenda_l4_guard_evento() RETURNS trigger LANGUAGE plpgsql SET search_path='' AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM public.emenda_solicitacoes s WHERE s.id=NEW.solicitacao_id AND s.status='emitida')
 OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=NEW.lancamento_id)
 THEN RAISE EXCEPTION 'Reabertura sem transição de estado correspondente.' USING ERRCODE='23514'; END IF;
 RETURN NULL;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l4_guard_evento() FROM PUBLIC,anon,authenticated;
CREATE CONSTRAINT TRIGGER guard_l4_evento AFTER INSERT ON public.emenda_l4_reaberturas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION public.emenda_l4_guard_evento();

CREATE FUNCTION public.emenda_l4_reabrir_ne(p_conciliacao uuid,p_motivo text,p_numero text,p_link text,p_data date,p_confirmado boolean,p_chave uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $$
DECLARE ator uuid:=auth.uid(); c public.emenda_conciliacoes_ne%ROWTYPE; r public.emenda_l4_reaberturas%ROWTYPE;
BEGIN
 IF ator IS NULL OR NOT coalesce(public.has_any_role(ator,ARRAY['admin'::public.app_role]),false) THEN RAISE EXCEPTION 'Somente administrador pode reabrir NE.' USING ERRCODE='42501'; END IF;
 IF p_confirmado IS DISTINCT FROM true OR p_chave IS NULL OR p_data IS NULL OR p_data>CURRENT_DATE
 OR length(btrim(coalesce(p_motivo,''))) NOT BETWEEN 10 AND 2000 OR length(btrim(coalesce(p_numero,''))) NOT BETWEEN 1 AND 100
 OR coalesce(btrim(p_link),'') !~* '^https://[^[:space:]]+$' OR length(btrim(p_link))>2048
 THEN RAISE EXCEPTION 'Informe autorização formal de reabertura, referência SEI, data e justificativa.' USING ERRCODE='23514'; END IF;
 SELECT * INTO c FROM public.emenda_conciliacoes_ne WHERE id=p_conciliacao;
 IF NOT FOUND THEN RAISE EXCEPTION 'Conciliação não localizada.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=c.emenda_id FOR UPDATE;
 SELECT * INTO r FROM public.emenda_l4_reaberturas WHERE id=p_chave;
 IF FOUND THEN
  IF r.conciliacao_id=c.id AND r.registrado_por=ator AND r.motivo=btrim(p_motivo) AND r.numero_sei=btrim(p_numero)
  AND r.link_sei=btrim(p_link) AND r.data_documento=p_data THEN RETURN r.id; END IF;
  RAISE EXCEPTION 'Chave idempotente já utilizada com outros dados.' USING ERRCODE='23514';
 END IF;
 INSERT INTO public.emenda_l4_reaberturas(id,emenda_id,lancamento_id,solicitacao_id,conciliacao_id,motivo,numero_sei,link_sei,data_documento,snapshot_anterior,registrado_por)
 VALUES(p_chave,c.emenda_id,c.lancamento_id,c.solicitacao_id,c.id,btrim(p_motivo),btrim(p_numero),btrim(p_link),p_data,
 jsonb_build_object('conciliacao',to_jsonb(c),'competencias',(SELECT coalesce(jsonb_agg(to_jsonb(f) ORDER BY f.id),'[]'::jsonb) FROM public.emenda_competencias_filhas f WHERE f.solicitacao_id=c.solicitacao_id)),ator);
 UPDATE public.emenda_solicitacoes SET status='emitida' WHERE id=c.solicitacao_id AND status='encerrada';
 IF NOT FOUND THEN RAISE EXCEPTION 'NE não encerrada.' USING ERRCODE='23514'; END IF;
 UPDATE public.emenda_competencias_filhas SET status='aguardando_liberacao'
 WHERE solicitacao_id=c.solicitacao_id AND status='concluida'
 AND EXISTS(SELECT 1 FROM public.emenda_lancamento_meses m WHERE m.lancamento_id=c.lancamento_id AND m.competencia_id=emenda_competencias_filhas.competencia_id);
 RETURN p_chave;
END $$;
REVOKE ALL ON FUNCTION public.emenda_l4_reabrir_ne(uuid,text,text,text,date,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l4_reabrir_ne(uuid,text,text,text,date,boolean,uuid) TO authenticated;

CREATE OR REPLACE VIEW public.emenda_f_ne_painel WITH (security_invoker=true) AS
 SELECT l.emenda_id,
    l.id AS lancamento_id,
    s.id AS solicitacao_id,
    s.numero_ne,
    s.exercicio_ne,
    s.status AS status_ne,
    s.valor_ne AS valor_ne_emitida,
    COALESCE(a.total_anulado, 0::numeric)::numeric(16,2) AS total_anulado,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric))::numeric(16,2) AS ne_liquida,
    COALESCE(b.total_liberado_legado, 0::numeric)::numeric(16,2) AS liberacoes_legadas,
    COALESCE(b.total_comprometido_novo, 0::numeric)::numeric(16,2) AS compromissos_novos,
    COALESCE(b.total_subempenhado_confirmado, 0::numeric)::numeric(16,2) AS subempenhos_confirmados_valor,
    COALESCE(alc.total, 0::numeric)::numeric(16,2) AS distribuido_competencias,
    COALESCE(comp.valor_pago_novo, 0::numeric)::numeric(16,2) AS pago_liquido_novo,
    COALESCE(comp.valor_pago_legado, 0::numeric)::numeric(16,2) AS pago_legado,
    COALESCE(comp.total_competencias, 0::bigint) AS total_competencias,
    COALESCE(comp.competencias_sem_execucao, 0::bigint) AS competencias_sem_execucao,
    COALESCE(comp.competencias_executadas, 0::bigint) AS competencias_executadas,
    COALESCE(comp.competencias_pendentes, 0::bigint) AS competencias_pendentes,
    COALESCE(comp.documentos_pendentes, 0::numeric)::bigint AS documentos_pendentes,
    COALESCE(comp.subempenhos_pendentes, 0::numeric)::bigint AS subempenhos_pendentes,
    COALESCE(comp.subempenhos_nao_conciliados, 0::numeric)::bigint AS subempenhos_nao_conciliados,
    b.modelo_financeiro,
    COALESCE(conc.id IS NOT NULL, false) AS conciliada,
    conc.numero_sei AS conciliacao_numero_sei,
    conc.link_sei AS conciliacao_link_sei,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) - GREATEST(COALESCE(comp.total_protegido, 0::numeric), COALESCE(alc.total, 0::numeric), COALESCE(b.total_liberado_legado, 0::numeric), COALESCE(b.total_comprometido_novo, 0::numeric)))::numeric(16,2) AS saldo_disponivel_anular,
    (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END)::numeric(16,2) AS saldo_a_anular_fechamento,
    (
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN COALESCE(comp.valor_pago_legado, 0::numeric)
            ELSE COALESCE(comp.valor_pago_novo, 0::numeric)
        END)::numeric(16,2) AS saldo_de_pagamentos_pendentes,
    COALESCE(comp.total_competencias, 0::bigint) > 0 AND COALESCE(comp.competencias_pendentes, 0::bigint) = 0 AND COALESCE(comp.documentos_pendentes, 0::numeric) = 0::numeric AND COALESCE(comp.subempenhos_pendentes, 0::numeric) = 0::numeric AND COALESCE(comp.subempenhos_nao_conciliados, 0::numeric) = 0::numeric AND COALESCE(b.modelo_financeiro, 'sem_movimentacao'::text) <> 'conflito_entre_modelos'::text AND NOT COALESCE(doc.ne_pendente, false) AND NOT COALESCE(doc.anulacao_pendente, false) AND (s.valor_ne - COALESCE(a.total_anulado, 0::numeric) -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END) = 0::numeric AND (
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END -
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN COALESCE(comp.valor_pago_legado, 0::numeric)
            ELSE COALESCE(comp.valor_pago_novo, 0::numeric)
        END) = 0::numeric AND GREATEST(COALESCE(comp.total_protegido, 0::numeric), COALESCE(alc.total, 0::numeric)) <=
        CASE
            WHEN COALESCE(b.total_liberado_legado, 0::numeric) > 0::numeric THEN b.total_liberado_legado
            ELSE COALESCE(b.total_comprometido_novo, 0::numeric)
        END AS pronta_conciliar,
    COALESCE(doc.ne_pendente, false) AS ne_documental_pendente,
    COALESCE(doc.anulacao_pendente, false) AS anulacao_documental_pendente,
    true AS fase_i_ativa,
    conc.id AS conciliacao_vigente_id
   FROM emenda_lancamentos l
     JOIN emenda_solicitacoes s ON s.id = l.solicitacao_id
     LEFT JOIN emenda_subempenho_resumo b ON b.solicitacao_id = s.id
     LEFT JOIN public.emenda_l4_conciliacoes_vigentes conc ON conc.lancamento_id = l.id
     LEFT JOIN LATERAL ( SELECT sum(x.valor) AS total_anulado
           FROM emenda_anulacoes x
          WHERE x.lancamento_id = l.id) a ON true
     LEFT JOIN LATERAL ( SELECT sum(x.valor_alocado) AS total
           FROM emenda_ne_competencias x
          WHERE x.lancamento_id = l.id AND x.status = 'ativa'::text) alc ON true
     LEFT JOIN LATERAL ( SELECT count(*) AS total_competencias,
            sum(GREATEST(x.valor_distribuido, x.compromissos_novos)) AS total_protegido,
            count(*) FILTER (WHERE x.situacao_competencia = 'sem_execucao'::text) AS competencias_sem_execucao,
            count(*) FILTER (WHERE x.situacao_competencia = ANY (ARRAY['executada_novo'::text, 'executada_legado'::text])) AS competencias_executadas,
            count(*) FILTER (WHERE x.situacao_competencia = ANY (ARRAY['pendente'::text, 'inconsistente'::text])) AS competencias_pendentes,
            sum(x.documentos_novos_pendentes + x.documentos_legados_pendentes) AS documentos_pendentes,
            sum(x.subempenhos_pendentes) AS subempenhos_pendentes,
            sum(x.subempenhos_nao_conciliados) AS subempenhos_nao_conciliados,
            sum(x.pago_liquido_novo) AS valor_pago_novo,
            sum(x.pago_legado) AS valor_pago_legado
           FROM emenda_f_competencias_painel x
          WHERE x.lancamento_id = l.id) comp ON true
     LEFT JOIN LATERAL ( SELECT bool_or(d.contexto = 'ne'::text AND d.reaberto_em IS NOT NULL) AS ne_pendente,
            bool_or(d.contexto = 'anulacao'::text AND d.enviado_em IS NOT NULL AND d.anulacao_id IS NULL) AS anulacao_pendente
           FROM emenda_fluxo_documentos d
          WHERE d.lancamento_id = l.id) doc ON true;
CREATE OR REPLACE VIEW public.emenda_l3b_recuperacao_painel WITH (security_invoker=true) AS
 SELECT s.id AS subempenho_id,
    s.emenda_id,
    s.lancamento_id,
    p.quantidade_parcelas > 0 OR p.ultimo_evento_conciliacao IS NOT NULL OR x.legado AS historico,
    x.legado,
    p.conciliado,
    p.quantidade_parcelas,
    p.valor_programado,
    p.valor_pago_bruto,
    p.valor_pago_liquido,
    p.valor_devolvido,
    p.valor_estornado,
    x.parcelas_pendentes,
    s.status = 'subempenhado'::text AND NOT x.legado AND NOT p.conciliado AND x.parcelas_pendentes = 0 AND p.valor_pago_liquido = 0::numeric AND p.valor_programado = 0::numeric AND NOT (EXISTS ( SELECT 1
           FROM public.emenda_l4_conciliacoes_vigentes c
          WHERE c.lancamento_id = s.lancamento_id)) AND NOT (EXISTS ( SELECT 1
           FROM emenda_subempenho_documentos_painel d
             JOIN emenda_subempenhos z ON z.id = d.subempenho_id
          WHERE z.lancamento_id = s.lancamento_id AND d.reconferencia_pendente)) AND (p.quantidade_parcelas > 0 OR p.ultimo_evento_conciliacao IS NOT NULL) AS apto
   FROM emenda_subempenhos s
     JOIN emenda_pagamento_subempenhos_painel p ON p.subempenho_id = s.id
     CROSS JOIN LATERAL ( SELECT (EXISTS ( SELECT 1
                   FROM emenda_liberacoes a
                  WHERE a.lancamento_id = s.lancamento_id)) OR (EXISTS ( SELECT 1
                   FROM emenda_blocos_pagamento b
                  WHERE b.lancamento_id = s.lancamento_id OR b.subempenho_id = s.id)) AS legado,
            ( SELECT count(*) AS count
                   FROM emenda_pagamento_parcelas_painel q
                  WHERE q.subempenho_id = s.id AND (q.valor_pago_liquido IS DISTINCT FROM 0::numeric OR q.valor_programado IS DISTINCT FROM 0::numeric)) AS parcelas_pendentes) x;
CREATE OR REPLACE FUNCTION public.emenda_anular_residual(p_lancamento uuid, p_valor numeric, p_justificativa text, p_numero_sei text, p_link_sei text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 em public.emendas%ROWTYPE; ne public.emenda_f_ne_painel%ROWTYPE; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para anular NE.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 SELECT * INTO em FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL OR
  EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE indisponível para anulação.' USING ERRCODE='23514'; END IF;
 IF nullif(btrim(coalesce(em.processo_sei_numero,'')),'') IS NULL
 THEN RAISE EXCEPTION 'Informe o processo SEI principal no cadastro da emenda.'
  USING ERRCODE='23514'; END IF;
 IF p_valor IS NULL OR p_valor<=0 OR p_valor<>round(p_valor,2)
 OR length(btrim(coalesce(p_justificativa,'')))<10
 OR nullif(btrim(coalesce(p_numero_sei,'')),'') IS NULL
 OR coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Valor positivo, justificativa e documento SEI são obrigatórios.'
  USING ERRCODE='23514'; END IF;
 SELECT * INTO ne FROM public.emenda_f_ne_painel WHERE lancamento_id=p_lancamento;
 IF ne.solicitacao_id IS NULL OR ne.valor_ne_emitida IS NULL OR ne.status_ne<>'emitida'
 THEN RAISE EXCEPTION 'NE não emitida ou não localizada.' USING ERRCODE='23514'; END IF;
 IF ne.modelo_financeiro='conflito_entre_modelos' OR ne.saldo_disponivel_anular<0
 THEN RAISE EXCEPTION 'Conflito de modelos ou saldo da NE inconsistente.'
  USING ERRCODE='23514'; END IF;
 IF p_valor>ne.saldo_disponivel_anular
 THEN RAISE EXCEPTION
  'Anulação excede saldo livre de compromissos e distribuições. Reduza primeiro a distribuição não utilizada.'
  USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_anulacoes
 (emenda_id,lancamento_id,solicitacao_id,valor,motivo,
  numero_sei,link_sei,processo_principal)
 VALUES(lan.emenda_id,lan.id,lan.solicitacao_id,p_valor,btrim(p_justificativa),
  btrim(p_numero_sei),btrim(p_link_sei),em.processo_sei_numero)
 RETURNING id INTO novo;
 RETURN novo;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_bloquear_movimento_conciliado()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes
  WHERE lancamento_id=(to_jsonb(NEW)->>'lancamento_id')::uuid)
 THEN RAISE EXCEPTION 'Nota conciliada e encerrada: novos movimentos proibidos.' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;$function$;

CREATE OR REPLACE FUNCTION public.emenda_conciliar_encerrar_ne(p_lancamento uuid, p_numero_sei text, p_link_sei text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 f public.emenda_f_ne_painel%ROWTYPE; novo uuid;
 total_comprometido numeric; total_pago numeric;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para conciliar NE.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE indisponível para conciliação ou já encerrada.'
   USING ERRCODE='23514'; END IF;
 IF nullif(btrim(coalesce(p_numero_sei,'')),'') IS NULL OR
  coalesce(p_link_sei,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Informe número e link SEI da conciliação.' USING ERRCODE='23514'; END IF;
 SELECT * INTO f FROM public.emenda_f_ne_painel WHERE lancamento_id=p_lancamento;
 IF f.solicitacao_id IS NULL OR f.status_ne<>'emitida' OR NOT coalesce(f.pronta_conciliar,false)
 OR public.emenda_l2b_pendente(p_lancamento) IS NOT NULL
 THEN RAISE EXCEPTION
  'NE não conciliável: verifique competências sem execução, documentos, subempenhos, pagamentos, distribuição e residual.'
  USING ERRCODE='23514'; END IF;
 total_comprometido:=CASE WHEN f.liberacoes_legadas>0 THEN f.liberacoes_legadas
  ELSE f.compromissos_novos END;
 total_pago:=CASE WHEN f.liberacoes_legadas>0 THEN f.pago_legado
  ELSE f.pago_liquido_novo END;
 INSERT INTO public.emenda_conciliacoes_ne
 (emenda_id,lancamento_id,solicitacao_id,valor_ne,total_anulado,
  total_liberado,total_pago,competencia_total,numero_sei,link_sei,
  modelo_financeiro,total_comprometido,total_pago_liquido,total_distribuido,
  competencias_sem_execucao)
 VALUES(f.emenda_id,f.lancamento_id,f.solicitacao_id,f.valor_ne_emitida,f.total_anulado,
  f.liberacoes_legadas,total_pago,f.total_competencias,btrim(p_numero_sei),
  btrim(p_link_sei),f.modelo_financeiro,total_comprometido,total_pago,
  f.distribuido_competencias,f.competencias_sem_execucao)
 RETURNING id INTO novo;
 UPDATE public.emenda_competencias_filhas SET status='concluida'
 WHERE solicitacao_id=f.solicitacao_id
  AND EXISTS(SELECT 1 FROM public.emenda_lancamento_meses m
   WHERE m.lancamento_id=f.lancamento_id AND m.competencia_id=emenda_competencias_filhas.competencia_id)
  AND status<>'sem_execucao';
 UPDATE public.emenda_solicitacoes SET status='encerrada'
 WHERE id=f.solicitacao_id;
 RETURN novo;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_encerrar_competencia_sem_execucao(p_lancamento uuid, p_competencia uuid, p_justificativa text, p_numero text, p_link text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); lan public.emenda_lancamentos%ROWTYPE;
 comp public.emenda_f_competencias_painel%ROWTYPE;
 anterior uuid; novo uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,
 ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão para encerrar competência.' USING ERRCODE='42501'; END IF;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND THEN RAISE EXCEPTION 'Lançamento inexistente.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=lan.emenda_id FOR UPDATE;
 SELECT * INTO lan FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF lan.status<>'emitido' OR lan.solicitacao_id IS NULL OR lan.excluido_em IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'Emita a NE antes de encerrar competência; NE já encerrada não admite alteração.'
  USING ERRCODE='23514'; END IF;
 IF length(btrim(coalesce(p_justificativa,'')))<10
  OR nullif(btrim(coalesce(p_numero,'')),'') IS NULL
  OR coalesce(p_link,'') !~* '^https://[^[:space:]]+$'
 THEN RAISE EXCEPTION 'Encerramento sem execução exige justificativa e documento SEI.'
  USING ERRCODE='23514'; END IF;
 SELECT id INTO anterior FROM public.emenda_encerramentos_sem_execucao
 WHERE lancamento_id=p_lancamento AND competencia_id=p_competencia;
 IF anterior IS NOT NULL THEN RETURN anterior; END IF;
 SELECT * INTO comp FROM public.emenda_f_competencias_painel
 WHERE lancamento_id=p_lancamento AND competencia_id=p_competencia;
 IF comp.competencia_id IS NULL THEN RAISE EXCEPTION 'Competência fora da NE.'
  USING ERRCODE='23514'; END IF;
 IF comp.valor_distribuido<>0 OR comp.subempenhos_ativos<>0
  OR comp.liberado_legado<>0 OR comp.pago_legado<>0
  OR comp.documentos_legados<>0
 THEN RAISE EXCEPTION
  'Competência possui distribuição, subempenho, liberação ou documento: não é sem execução. Regularize os registros antes.'
  USING ERRCODE='23514'; END IF;
 INSERT INTO public.emenda_encerramentos_sem_execucao
 (emenda_id,lancamento_id,competencia_id,justificativa,numero_sei,link_sei)
 VALUES(lan.emenda_id,p_lancamento,p_competencia,btrim(p_justificativa),
  btrim(p_numero),btrim(p_link)) RETURNING id INTO novo;
 UPDATE public.emenda_competencias_filhas SET status='sem_execucao'
 WHERE solicitacao_id=lan.solicitacao_id AND competencia_id=p_competencia;
 RETURN novo;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_f_guard_movimento_ne_fechada()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE lanc uuid; sub uuid; em uuid;
BEGIN
 IF TG_OP='DELETE' THEN
  RAISE EXCEPTION 'Excluir registros de execução financeira é proibido.'
   USING ERRCODE='23514';
 END IF;
 IF TG_TABLE_NAME IN
 ('emenda_ne_competencias','emenda_anulacoes','emenda_liberacoes',
  'emenda_blocos_pagamento','emenda_encerramentos_sem_execucao') THEN
  lanc:=NEW.lancamento_id;
 ELSIF TG_TABLE_NAME='emenda_subempenhos' THEN
  lanc:=NEW.lancamento_id;
 ELSE
  sub:=NEW.subempenho_id;
  SELECT s.lancamento_id INTO lanc FROM public.emenda_subempenhos s
   WHERE s.id=sub;
 END IF;
 IF lanc IS NULL THEN RAISE EXCEPTION 'Lançamento financeiro não identificado.'
  USING ERRCODE='23514'; END IF;
 SELECT l.emenda_id INTO em FROM public.emenda_lancamentos l WHERE l.id=lanc;
 IF em IS NULL THEN RAISE EXCEPTION 'Lançamento não encontrado.' USING ERRCODE='23514'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=em FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=lanc)
 THEN RAISE EXCEPTION 'NE conciliada e encerrada: movimentos financeiros proibidos.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_ne_competencias' AND (to_jsonb(NEW)->>'status')='ativa'
  AND EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao e
   WHERE e.lancamento_id=lanc AND e.competencia_id=(to_jsonb(NEW)->>'competencia_id')::uuid)
 THEN RAISE EXCEPTION
  'Competência encerrada sem execução não pode receber distribuição ativa.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_liberacoes'
  AND EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao e
   WHERE e.lancamento_id=lanc AND e.competencia_id=(to_jsonb(NEW)->>'competencia_id')::uuid)
 THEN RAISE EXCEPTION
  'Competência encerrada sem execução não pode receber liberação.'
  USING ERRCODE='23514'; END IF;
 IF TG_TABLE_NAME='emenda_encerramentos_sem_execucao' THEN
  IF EXISTS(SELECT 1 FROM public.emenda_subempenhos s WHERE s.lancamento_id=lanc
   AND s.competencia_id=(to_jsonb(NEW)->>'competencia_id')::uuid AND s.status<>'cancelado')
   OR EXISTS(SELECT 1 FROM public.emenda_liberacoes l WHERE l.lancamento_id=lanc
    AND l.competencia_id=(to_jsonb(NEW)->>'competencia_id')::uuid)
   OR EXISTS(SELECT 1 FROM public.emenda_ne_competencias a
    WHERE a.lancamento_id=lanc AND a.competencia_id=(to_jsonb(NEW)->>'competencia_id')::uuid AND a.status='ativa')
   OR EXISTS(SELECT 1 FROM public.emenda_fluxo_documentos d WHERE d.lancamento_id=lanc
    AND d.contexto='lib:'||(to_jsonb(NEW)->>'competencia_id')::uuid::text)
  THEN RAISE EXCEPTION
   'Encerramento sem execução incompatível com movimentação ou documento existente.'
   USING ERRCODE='23514'; END IF;
 END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_fluxo_validar(p_lancamento uuid, p_contexto text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE l public.emenda_lancamentos%ROWTYPE; ator uuid:=auth.uid(); c uuid;
BEGIN
 IF ator IS NULL OR NOT public.has_any_role(ator,ARRAY['admin'::public.app_role,'acp'::public.app_role])
 THEN RAISE EXCEPTION 'Sem permissão.' USING ERRCODE='42501'; END IF;
 SELECT * INTO l FROM public.emenda_lancamentos WHERE id=p_lancamento;
 IF NOT FOUND OR l.excluido_em IS NOT NULL THEN RAISE EXCEPTION 'Lançamento indisponível.'; END IF;
 PERFORM 1 FROM public.emendas WHERE id=l.emenda_id FOR UPDATE;
 IF p_contexto='ne' THEN
  IF l.status NOT IN ('formalizado','emitido') THEN RAISE EXCEPTION 'Solicitação deve estar formalizada.'; END IF;
 ELSIF p_contexto='anulacao' THEN
  IF l.status<>'emitido' THEN RAISE EXCEPTION 'NE não emitida.'; END IF;
 ELSIF p_contexto LIKE 'lib:%' THEN
  IF l.status<>'emitido' THEN RAISE EXCEPTION 'NE não emitida.'; END IF;
  BEGIN c:=substring(p_contexto,5)::uuid; EXCEPTION WHEN invalid_text_representation THEN
   RAISE EXCEPTION 'Competência inválida.'; END;
  IF NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses WHERE lancamento_id=p_lancamento AND competencia_id=c)
  THEN RAISE EXCEPTION 'Competência fora do lançamento.'; END IF;
 ELSE RAISE EXCEPTION 'Contexto desconhecido.'; END IF;
 IF (p_contexto='ne' AND EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne WHERE lancamento_id=p_lancamento))
 OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes WHERE lancamento_id=p_lancamento)
 THEN RAISE EXCEPTION 'NE encerrada; edição proibida.'; END IF;
 RETURN l.emenda_id;
END;$function$;

CREATE OR REPLACE FUNCTION public.emenda_k_rascunho_salvar(p_subempenho uuid, p_tipo text, p_versao integer, p_campos jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
 IF sub.status IS DISTINCT FROM esperado OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=sub.lancamento_id)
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
$function$;

CREATE OR REPLACE FUNCTION public.emenda_l3_validar_cancelamento(a emenda_subempenhos, n emenda_subempenhos)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
 OR a.status='cancelado'
 OR (public.emenda_l3_tem_pagamentos(a.id) AND (
   a.status<>'subempenhado' OR NOT public.emenda_l3b_regularizado(a.id)
   OR c.snapshot_anterior->'recuperacao_financeira' IS DISTINCT FROM public.emenda_l3b_fotografia(a.id)
 ))
 OR (NOT public.emenda_l3_tem_pagamentos(a.id) AND c.snapshot_anterior->>'recuperacao_financeira' IS NOT NULL)
 OR public.emenda_l2b_pendente(a.lancamento_id) IS NOT NULL
 OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes x WHERE x.lancamento_id=a.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_liberacoes x WHERE x.lancamento_id=a.lancamento_id)
 OR EXISTS(SELECT 1 FROM public.emenda_encerramentos_sem_execucao x WHERE x.lancamento_id=a.lancamento_id AND x.competencia_id=a.competencia_id)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamentos l JOIN public.emenda_solicitacoes s ON s.id=l.solicitacao_id
 WHERE l.id=a.lancamento_id AND l.emenda_id=a.emenda_id AND s.id=a.solicitacao_id AND s.emenda_id=a.emenda_id AND l.status='emitido' AND l.excluido_em IS NULL AND s.status='emitida' AND s.valor_ne IS NOT NULL)
 OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses m WHERE m.lancamento_id=a.lancamento_id AND m.competencia_id=a.competencia_id)
 THEN RAISE EXCEPTION 'Cancelamento formal incompatível com o histórico, a NE, os valores ou movimentos de pagamento.' USING ERRCODE='23514'; END IF;
END $function$;

CREATE OR REPLACE FUNCTION public.emenda_l_concluir_interno(p_subempenho uuid, p_tipo text, p_documento_esperado uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); sub public.emenda_subempenhos%ROWTYPE;
 doc public.emenda_subempenho_documentos%ROWTYPE;
 politica public.emenda_subempenho_matrizes%ROWTYPE;
 pendentes integer; estado_esperado text; novo_estado text; anterior public.emenda_subempenho_conclusoes%ROWTYPE; em_reconferencia boolean; bloqueio uuid;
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
 bloqueio:=public.emenda_l2b_pendente(sub.lancamento_id);
 IF bloqueio IS NOT NULL AND bloqueio<>doc.id THEN RAISE EXCEPTION 'Reconferência documental pendente nesta NE.' USING ERRCODE='23514'; END IF;
 SELECT c.* INTO anterior FROM public.emenda_subempenho_revisoes r JOIN public.emenda_subempenho_conclusoes c ON c.id=r.conclusao_anterior_id
 WHERE r.documento_novo_id=doc.id;
 em_reconferencia:=FOUND;
 IF em_reconferencia AND (p_documento_esperado IS DISTINCT FROM doc.id OR bloqueio IS DISTINCT FROM doc.id
 OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=sub.lancamento_id))
 THEN RAISE EXCEPTION 'Reconferência indisponível ou NE encerrada.' USING ERRCODE='23514'; END IF;
 SELECT * INTO politica FROM public.emenda_subempenho_matrizes WHERE id=doc.politica_id;
 IF politica.id IS NULL THEN
  RAISE EXCEPTION 'Documento sem matriz homologada de assinaturas.' USING ERRCODE='23514'; END IF;

 estado_esperado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho'
  WHEN 'movimento_liquidacao' THEN 'solicitado'
  WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 novo_estado:=CASE p_tipo WHEN 'solicitacao_liquidacao' THEN 'solicitado'
  WHEN 'movimento_liquidacao' THEN 'em_liquidacao'
  WHEN 'aviso_subempenho' THEN 'subempenhado' END;
 IF NOT em_reconferencia AND sub.status IS DISTINCT FROM estado_esperado THEN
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

 IF em_reconferencia THEN
  IF anterior.status_resultante<>novo_estado
  OR (p_tipo='aviso_subempenho' AND sub.valor_subempenhado IS DISTINCT FROM doc.valor_documentado)
  OR NOT (CASE sub.status WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 WHEN 'subempenhado' THEN 3 ELSE 0 END >=
          CASE novo_estado WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 ELSE 3 END)
  THEN RAISE EXCEPTION 'Conclusão histórica incompatível com o estado financeiro atual.' USING ERRCODE='23514'; END IF;
 ELSE
  UPDATE public.emenda_subempenhos SET status=novo_estado,
   valor_subempenhado=CASE WHEN p_tipo='aviso_subempenho' THEN doc.valor_documentado ELSE NULL END,
   atualizado_em=now()
  WHERE id=sub.id;
 END IF;
 INSERT INTO public.emenda_subempenho_conclusoes
 (emenda_id,subempenho_id,documento_id,status_resultante,concluido_por)
 VALUES(sub.emenda_id,sub.id,doc.id,novo_estado,ator);
 RETURN true;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_l_retificar_link(p_documento uuid, p_versao_esperada integer, p_link_novo text, p_motivo text, p_numero_sei text, p_data_documento date, p_mesmo_documento boolean, p_chave uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
 IF s.status='cancelado' OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=s.lancamento_id)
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
$function$;

CREATE OR REPLACE FUNCTION public.emenda_l_revisar_interno(p_documento uuid, p_numero text, p_link text, p_data date, p_motivo text, p_referencia_sei text, p_referencia_link text, p_confirmado boolean, p_chave uuid, p_concluida boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE ator uuid:=auth.uid(); d public.emenda_subempenho_documentos%ROWTYPE; s public.emenda_subempenhos%ROWTYPE;
 r public.emenda_subempenho_revisoes%ROWTYPE; n public.emenda_subempenho_documentos%ROWTYPE; versao integer; esperado text; conclusao public.emenda_subempenho_conclusoes%ROWTYPE; resultante text;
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
  IF r.documento_anterior_id=d.id AND (r.conclusao_anterior_id IS NOT NULL)=p_concluida AND r.registrado_por=ator AND r.motivo=btrim(p_motivo) AND r.referencia_sei=btrim(p_referencia_sei)
  AND r.referencia_link=btrim(p_referencia_link) AND n.numero_sei=btrim(p_numero) AND n.link_sei=btrim(p_link) AND n.data_documento=p_data THEN RETURN n.id; END IF;
  RAISE EXCEPTION 'Chave idempotente utilizada com outros dados.' USING ERRCODE='23514';
 END IF;
 esperado:=CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 'rascunho' WHEN 'movimento_liquidacao' THEN 'solicitado' WHEN 'aviso_subempenho' THEN 'em_liquidacao' END;
 IF p_concluida IS NULL OR d.politica_id IS NULL OR s.status='cancelado'
 OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=s.lancamento_id)
 THEN RAISE EXCEPTION 'NE encerrada, subempenho cancelado ou matriz inexistente.' USING ERRCODE='23514'; END IF;
 IF public.emenda_l2b_pendente(s.lancamento_id) IS NOT NULL THEN
 RAISE EXCEPTION 'Conclua a reconferência documental pendente nesta NE antes de iniciar outra revisão.' USING ERRCODE='23514'; END IF;
 SELECT * INTO conclusao FROM public.emenda_subempenho_conclusoes c WHERE c.documento_id=d.id;
 resultante:=CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 'solicitado' WHEN 'movimento_liquidacao' THEN 'em_liquidacao' WHEN 'aviso_subempenho' THEN 'subempenhado' END;
 IF p_concluida THEN
  IF conclusao.id IS NULL OR conclusao.status_resultante<>resultante
  OR NOT (CASE s.status WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 WHEN 'subempenhado' THEN 3 ELSE 0 END >=
          CASE resultante WHEN 'solicitado' THEN 1 WHEN 'em_liquidacao' THEN 2 ELSE 3 END)
  OR (d.tipo='aviso_subempenho' AND s.valor_subempenhado IS DISTINCT FROM d.valor_documentado)
  THEN RAISE EXCEPTION 'A etapa não possui conclusão compatível com o estado e valor atuais.' USING ERRCODE='23514'; END IF;
 ELSE
  IF s.status IS DISTINCT FROM esperado OR conclusao.id IS NOT NULL
  OR EXISTS(SELECT 1 FROM public.emenda_subempenho_documentos x WHERE x.subempenho_id=d.subempenho_id AND x.tipo<>d.tipo AND
   CASE x.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END >
   CASE d.tipo WHEN 'solicitacao_liquidacao' THEN 1 WHEN 'movimento_liquidacao' THEN 2 ELSE 3 END)
  THEN RAISE EXCEPTION 'Subetapa concluída ou indisponível; use a revisão específica para etapas concluídas.' USING ERRCODE='23514'; END IF;
 END IF;
 IF NOT (NOT EXISTS(SELECT 1 FROM public.emenda_subempenho_revisoes rv WHERE rv.documento_anterior_id=d.id)) THEN RAISE EXCEPTION 'Documento substituído; atualize a prévia.' USING ERRCODE='40001'; END IF;
 SELECT coalesce(max(x.versao),1)+1 INTO versao FROM public.emenda_subempenho_revisoes x WHERE x.subempenho_id=d.subempenho_id AND x.tipo=d.tipo;
 INSERT INTO public.emenda_subempenho_revisoes(id,emenda_id,subempenho_id,tipo,versao,documento_anterior_id,documento_novo_id,motivo,referencia_sei,referencia_link,snapshot_anterior,registrado_por,conclusao_anterior_id)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,versao,d.id,p_chave,btrim(p_motivo),btrim(p_referencia_sei),btrim(p_referencia_link),
 jsonb_build_object('documento',to_jsonb(d),
 'link_vigente',coalesce((SELECT x.link_novo FROM public.emenda_subempenho_retificacoes x WHERE x.documento_id=d.id ORDER BY x.versao DESC LIMIT 1),d.link_sei),
 'assinaturas',coalesce((SELECT jsonb_agg(to_jsonb(a) ORDER BY a.grupo) FROM public.emenda_subempenho_assinaturas a WHERE a.documento_id=d.id),'[]'::jsonb),
 'encaminhamento',(SELECT to_jsonb(e) FROM public.emenda_subempenho_encaminhamentos e WHERE e.documento_id=d.id),
 'conclusao',CASE WHEN p_concluida THEN to_jsonb(conclusao) ELSE NULL END),ator,CASE WHEN p_concluida THEN conclusao.id ELSE NULL END);
 INSERT INTO public.emenda_subempenho_documentos(id,emenda_id,subempenho_id,tipo,numero_sei,link_sei,data_documento,valor_documentado,politica_id,registrado_por)
 VALUES(p_chave,d.emenda_id,d.subempenho_id,d.tipo,btrim(p_numero),btrim(p_link),p_data,d.valor_documentado,d.politica_id,ator);
 RETURN p_chave;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_ne_competencia_validar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE
 l public.emenda_lancamentos%ROWTYPE;
 ne public.emenda_solicitacoes%ROWTYPE;
 anuladas numeric(16,2);
 demais numeric(16,2);
 reservado_competencia numeric(16,2);
BEGIN
 IF TG_OP='DELETE' THEN
  RAISE EXCEPTION 'Distribuição da NE não pode ser apagada. Utilize cancelamento documentado.'
   USING ERRCODE='23514';
 END IF;
 IF TG_OP='UPDATE' THEN
  IF ROW(NEW.emenda_id,NEW.lancamento_id,NEW.solicitacao_id,NEW.competencia_id,
         NEW.registrado_por,NEW.registrado_em)
    IS DISTINCT FROM
     ROW(OLD.emenda_id,OLD.lancamento_id,OLD.solicitacao_id,OLD.competencia_id,
         OLD.registrado_por,OLD.registrado_em)
  THEN RAISE EXCEPTION 'Identidade da distribuição é imutável.' USING ERRCODE='23514'; END IF;
  IF OLD.status='cancelada' AND NEW.status<>'ativa' THEN
   RAISE EXCEPTION 'Distribuição cancelada somente admite reativação formal.' USING ERRCODE='23514';
  END IF;
  IF NEW.status NOT IN ('ativa','cancelada') OR
     (NEW.valor_alocado IS DISTINCT FROM OLD.valor_alocado OR NEW.status IS DISTINCT FROM OLD.status)
     AND length(btrim(coalesce(NEW.motivo_revisao,'')))<10
  THEN RAISE EXCEPTION 'Alteração ou cancelamento exige justificativa de pelo menos 10 caracteres.'
   USING ERRCODE='23514'; END IF;
 END IF;

 PERFORM 1 FROM public.emendas e
 WHERE e.id=NEW.emenda_id AND e.situacao IN ('cadastrada','ativa')
 FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Emenda indisponível para distribuição.' USING ERRCODE='23514'; END IF;

 SELECT * INTO l FROM public.emenda_lancamentos WHERE id=NEW.lancamento_id;
 SELECT * INTO ne FROM public.emenda_solicitacoes WHERE id=NEW.solicitacao_id;
 IF l.id IS NULL OR ne.id IS NULL OR l.emenda_id<>NEW.emenda_id
    OR l.solicitacao_id IS DISTINCT FROM ne.id
    OR l.status<>'emitido' OR l.excluido_em IS NOT NULL
    OR ne.emenda_id<>NEW.emenda_id OR ne.status<>'emitida'
    OR ne.numero_ne IS NULL OR ne.valor_ne IS NULL
 THEN RAISE EXCEPTION 'Distribuição exige NE emitida no lançamento informado.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes x WHERE x.lancamento_id=l.id)
    OR NOT EXISTS(SELECT 1 FROM public.emenda_lancamento_meses x
      WHERE x.lancamento_id=l.id AND x.competencia_id=NEW.competencia_id)
 THEN RAISE EXCEPTION 'Competência não pertence ao lançamento ou NE já conciliada.'
  USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_liberacoes x WHERE x.lancamento_id=l.id) THEN
  RAISE EXCEPTION 'Execução legada existente: conciliação necessária antes de distribuir esta NE.'
   USING ERRCODE='23514';
 END IF;

 SELECT coalesce(sum(x.valor),0) INTO anuladas FROM public.emenda_anulacoes x
 WHERE x.lancamento_id=l.id;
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
 SELECT coalesce(sum(CASE WHEN x.status='subempenhado'
                          THEN x.valor_subempenhado ELSE x.valor_solicitado END),0)
 INTO reservado_competencia
 FROM public.emenda_subempenhos x
 WHERE x.solicitacao_id=ne.id AND x.competencia_id=NEW.competencia_id
   AND x.status<>'cancelado';

 IF NEW.status='cancelada' THEN
  IF reservado_competencia>0 THEN
   RAISE EXCEPTION 'Não é possível cancelar distribuição com subempenhos ativos.'
    USING ERRCODE='23514'; END IF;
  RETURN NEW;
 END IF;
 IF NEW.valor_alocado<>round(NEW.valor_alocado,2) THEN
  RAISE EXCEPTION 'Valor de distribuição deve ter precisão de centavos.'
   USING ERRCODE='23514'; END IF;
 IF NEW.valor_alocado<reservado_competencia THEN
  RAISE EXCEPTION 'Distribuição inferior aos compromissos da competência (solicitados e confirmados).'
   USING ERRCODE='23514'; END IF;
 IF demais+NEW.valor_alocado>ne.valor_ne-anuladas THEN
  RAISE EXCEPTION 'Reserva e compromissos das demais competências ultrapassariam a NE líquida.'
   USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_subempenho_validar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
  SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes x WHERE x.lancamento_id=NEW.lancamento_id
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
$function$;

CREATE OR REPLACE FUNCTION public.emenda_f_conciliacao_validar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE f public.emenda_f_ne_painel%ROWTYPE; compromisso numeric; pago numeric;
BEGIN
 PERFORM 1 FROM public.emendas WHERE id=NEW.emenda_id FOR UPDATE;
 SELECT * INTO f FROM public.emenda_f_ne_painel WHERE lancamento_id=NEW.lancamento_id;
 IF f.solicitacao_id IS NULL OR f.solicitacao_id<>NEW.solicitacao_id OR f.emenda_id<>NEW.emenda_id
 OR f.status_ne<>'emitida' OR EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.lancamento_id=NEW.lancamento_id OR c.solicitacao_id=NEW.solicitacao_id)
 OR public.emenda_l2b_pendente(NEW.lancamento_id) IS NOT NULL
 OR NOT coalesce(f.pronta_conciliar,false) THEN
  RAISE EXCEPTION 'Não é permitido conciliar NE com pendências financeiras ou documentais.'
   USING ERRCODE='23514'; END IF;
 compromisso:=CASE WHEN f.liberacoes_legadas>0 THEN f.liberacoes_legadas
  ELSE f.compromissos_novos END;
 pago:=CASE WHEN f.liberacoes_legadas>0 THEN f.pago_legado ELSE f.pago_liquido_novo END;
 IF ROW(NEW.valor_ne,NEW.total_anulado,NEW.total_liberado,NEW.total_pago,NEW.competencia_total,
        NEW.modelo_financeiro,NEW.total_comprometido,NEW.total_pago_liquido,
        NEW.total_distribuido,NEW.competencias_sem_execucao)
 IS DISTINCT FROM
 ROW(f.valor_ne_emitida,f.total_anulado,f.liberacoes_legadas,pago,f.total_competencias,
     f.modelo_financeiro,compromisso,pago,f.distribuido_competencias,f.competencias_sem_execucao)
 THEN RAISE EXCEPTION 'Valores da conciliação devem reproduzir a fotografia financeira atual.'
  USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_c_guard_ne_distribuida()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF OLD.status IS DISTINCT FROM NEW.status AND OLD.status IN ('emitida','encerrada') AND NEW.status IN ('emitida','encerrada')
 AND (to_jsonb(NEW)-'status') IS NOT DISTINCT FROM (to_jsonb(OLD)-'status')
 AND ((OLD.status='emitida' AND NEW.status='encerrada' AND EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.solicitacao_id=NEW.id))
 OR (OLD.status='encerrada' AND NEW.status='emitida' AND NOT EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.solicitacao_id=NEW.id)
 AND EXISTS(SELECT 1 FROM public.emenda_l4_reaberturas r WHERE r.solicitacao_id=NEW.id)))
 THEN RETURN NEW; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.solicitacao_id=OLD.id)
 AND (to_jsonb(NEW)-'status') IS DISTINCT FROM (to_jsonb(OLD)-'status')
 THEN RAISE EXCEPTION 'Identidade e dados da NE com conciliação histórica permanecem imutáveis.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.solicitacao_id=OLD.id) AND OLD.status IS DISTINCT FROM NEW.status
 THEN RAISE EXCEPTION 'Transição de NE com histórico exige ato formal.' USING ERRCODE='23514'; END IF;
 IF ROW(NEW.numero_ne,NEW.exercicio_ne,NEW.valor_ne,NEW.status)
   IS DISTINCT FROM ROW(OLD.numero_ne,OLD.exercicio_ne,OLD.valor_ne,OLD.status)
   AND EXISTS(SELECT 1 FROM public.emenda_ne_competencias x
    WHERE x.solicitacao_id=NEW.id AND x.status='ativa')
 THEN
  IF NOT (NEW.numero_ne IS NOT DISTINCT FROM OLD.numero_ne
    AND NEW.exercicio_ne IS NOT DISTINCT FROM OLD.exercicio_ne
    AND NEW.valor_ne IS NOT DISTINCT FROM OLD.valor_ne
    AND OLD.status='emitida' AND NEW.status='encerrada'
    AND EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c
     WHERE c.solicitacao_id=NEW.id))
  THEN RAISE EXCEPTION
   'NE com distribuição ativa: alteração não permitida sem conciliação formal.'
   USING ERRCODE='23514'; END IF;
 END IF;
 RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.emenda_guard_ne_subempenhada()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF OLD.status IS DISTINCT FROM NEW.status AND OLD.status IN ('emitida','encerrada') AND NEW.status IN ('emitida','encerrada')
 AND (to_jsonb(NEW)-'status') IS NOT DISTINCT FROM (to_jsonb(OLD)-'status')
 AND ((OLD.status='emitida' AND NEW.status='encerrada' AND EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.solicitacao_id=NEW.id))
 OR (OLD.status='encerrada' AND NEW.status='emitida' AND NOT EXISTS(SELECT 1 FROM public.emenda_l4_conciliacoes_vigentes c WHERE c.solicitacao_id=NEW.id)
 AND EXISTS(SELECT 1 FROM public.emenda_l4_reaberturas r WHERE r.solicitacao_id=NEW.id)))
 THEN RETURN NEW; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.solicitacao_id=OLD.id)
 AND (to_jsonb(NEW)-'status') IS DISTINCT FROM (to_jsonb(OLD)-'status')
 THEN RAISE EXCEPTION 'Identidade e dados da NE com conciliação histórica permanecem imutáveis.' USING ERRCODE='23514'; END IF;
 IF EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.solicitacao_id=OLD.id) AND OLD.status IS DISTINCT FROM NEW.status
 THEN RAISE EXCEPTION 'Transição de NE com histórico exige ato formal.' USING ERRCODE='23514'; END IF;
 IF EXISTS(
  SELECT 1 FROM public.emenda_subempenhos s
  WHERE s.solicitacao_id=NEW.id AND s.status<>'cancelado'
 ) AND (
  ROW(NEW.numero_ne,NEW.exercicio_ne,NEW.valor_ne,NEW.status) IS DISTINCT FROM
  ROW(OLD.numero_ne,OLD.exercicio_ne,OLD.valor_ne,OLD.status)
 ) THEN RAISE EXCEPTION 'NE com subempenhos: alterações exigem retificação controlada.'
  USING ERRCODE='23514'; END IF;
 RETURN NEW;
END;
$function$;

-- L4 CORE END
NOTIFY pgrst,'reload schema';
COMMIT;
