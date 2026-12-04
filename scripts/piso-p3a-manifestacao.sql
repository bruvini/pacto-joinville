-- P3a: manifestação ACO e fotografia documental, SEM reserva ou autorização de execução.
BEGIN;
ALTER TABLE public.piso_competencias ADD COLUMN IF NOT EXISTS manifestacao_financeira_afc jsonb;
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
   IF valor>disponivel THEN RAISE EXCEPTION 'Valor proposto acima da disponibilidade aritmética.' USING ERRCODE='23514'; END IF;
   foto:=jsonb_build_object('conta_id',conta.id,'identificacao',conta.identificacao,'data_saldo',conta.data_saldo,'saldo_bancario',conta.saldo_bancario,'compromissos_preexistentes',conta.compromissos_preexistentes,'documento_sei',conta.documento_sei,'documento_link',conta.documento_link,'outras_reservas',outras,'disponibilidade',disponivel);
 ELSE
   IF p->>'valor_proposto' IS NOT NULL OR p->>'conta_id' IS NOT NULL THEN RAISE EXCEPTION 'Situação sem proposta não admite valores de execução.' USING ERRCODE='23514'; END IF;
 END IF;
 NEW.manifestacao_financeira_afc:=p || jsonb_build_object('extrato',foto,'registrado_por',auth.uid(),'registrado_em',now(),'valor_proposto',valor,'autoriza_execucao',false,'reserva_efetuada',false,'conferencia_federal',OLD.portaria_conferencia);
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_p3a_guardar_manifestacao() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS trg_piso_p3a_manifestacao ON public.piso_competencias;
CREATE TRIGGER trg_piso_p3a_manifestacao BEFORE INSERT OR UPDATE OF manifestacao_financeira_afc ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_p3a_guardar_manifestacao();
COMMIT;
