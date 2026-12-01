-- Fase L1: correção estritamente de endereço eletrônico do MESMO documento SEI.
-- Não substitui evidência, assinatura, número, data, valor ou conclusão.
-- Aplicação manual após K4. Nenhum registro de produção criado pela instalação.
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='90s';
DO $pre$
BEGIN
 IF to_regclass('public.emenda_sub_matriz_institucional') IS NULL OR to_regclass('public.emenda_subempenho_rascunhos') IS NULL THEN
  RAISE EXCEPTION 'Implante K1b e K4 antes de L1.'; END IF;
 IF md5(pg_get_viewdef('public.emenda_subempenho_documentos_painel'::regclass,false)) IS DISTINCT FROM 'a47bd2f5a4f19a4b4f262f9fd1e5209c' THEN
  RAISE EXCEPTION 'Painel documental divergente; reconcilie o contrato antes de instalar L1.'; END IF;
END
$pre$;
CREATE TABLE public.emenda_subempenho_retificacoes (
 id uuid PRIMARY KEY,
 emenda_id uuid NOT NULL,
 subempenho_id uuid NOT NULL,
 documento_id uuid NOT NULL,
 versao integer NOT NULL CHECK(versao>0),
 anterior_id uuid REFERENCES public.emenda_subempenho_retificacoes(id) ON DELETE RESTRICT,
 link_anterior text NOT NULL,
 link_novo text NOT NULL CHECK(link_novo ~* '^https://[^[:space:]]+$' AND length(link_novo)<=2048),
 motivo text NOT NULL CHECK(length(btrim(motivo)) BETWEEN 10 AND 2000),
 numero_sei_conferido text NOT NULL,
 data_documento_conferida date NOT NULL,
 registrado_por uuid NOT NULL REFERENCES auth.users(id),
 registrado_em timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT emenda_l1_doc_fk FOREIGN KEY(documento_id,emenda_id,subempenho_id)
 REFERENCES public.emenda_subempenho_documentos(id,emenda_id,subempenho_id) ON DELETE RESTRICT,
 UNIQUE(documento_id,versao),
 CHECK(link_anterior<>link_novo)
);
ALTER TABLE public.emenda_subempenho_retificacoes ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.emenda_subempenho_retificacoes FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.emenda_subempenho_retificacoes TO authenticated;
CREATE POLICY emenda_l1_leitura ON public.emenda_subempenho_retificacoes FOR SELECT TO authenticated
 USING(public.has_any_role((SELECT auth.uid()),ARRAY['admin'::public.app_role,'acp'::public.app_role,'aco'::public.app_role]));
CREATE TRIGGER guard_emenda_l1_imutavel BEFORE UPDATE OR DELETE ON public.emenda_subempenho_retificacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_sub_evidencia_imutavel();
CREATE TRIGGER audit_emenda_l1 AFTER INSERT ON public.emenda_subempenho_retificacoes
 FOR EACH ROW EXECUTE FUNCTION public.emenda_auditar_lancamento();

-- Prévia e histórico vêm da leitura autorizada. A RPC repete a verificação sob lock da emenda.
-- Regra conservadora de piloto: somente administrador, NE aberta, mesmo documento atestado.
CREATE FUNCTION public.emenda_l_retificar_link(p_documento uuid,p_versao_esperada integer,p_link_novo text,p_motivo text,
 p_numero_sei text,p_data_documento date,p_mesmo_documento boolean,p_chave uuid)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $body$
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
 IF s.status='cancelado' OR EXISTS(SELECT 1 FROM public.emenda_conciliacoes_ne c WHERE c.lancamento_id=s.lancamento_id)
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
$body$;
REVOKE ALL ON FUNCTION public.emenda_l_retificar_link(uuid,integer,text,text,text,date,boolean,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.emenda_l_retificar_link(uuid,integer,text,text,text,date,boolean,uuid) TO authenticated;

CREATE OR REPLACE VIEW public.emenda_subempenho_documentos_painel
WITH (security_invoker=true) AS
SELECT
 d.id,d.emenda_id,d.subempenho_id,d.tipo,d.numero_sei,coalesce(r.link_novo,d.link_sei) AS link_sei,d.data_documento,
 d.valor_documentado,d.registrado_em,d.politica_id,
 m.versao AS matriz_versao,m.grupos_obrigatorios,m.exige_encaminhamento,
 m.destino_encaminhamento,m.referencia_sei,
 coalesce(a.total_assinaturas,0)::integer AS assinaturas_conferidas,
 coalesce(f.grupos_pendentes,ARRAY[]::text[]) AS grupos_pendentes,
 e.id AS encaminhamento_id,e.data_encaminhamento,e.numero_sei AS encaminhamento_numero_sei,
 e.link_sei AS encaminhamento_link_sei,e.confirmado_em,
 c.id AS conclusao_id,c.concluido_em,c.status_resultante,
 CASE
  WHEN c.id IS NOT NULL THEN 'concluido'
  WHEN coalesce(cardinality(f.grupos_pendentes),0)>0 THEN 'aguardando_assinaturas'
  WHEN m.exige_encaminhamento AND e.id IS NULL THEN 'aguardando_encaminhamento'
  ELSE 'pronto_concluir'
 END AS status_documental
FROM public.emenda_subempenho_documentos d
LEFT JOIN public.emenda_subempenho_matrizes m ON m.id=d.politica_id
LEFT JOIN LATERAL (
 SELECT x.link_novo FROM public.emenda_subempenho_retificacoes x
 WHERE x.documento_id=d.id ORDER BY x.versao DESC LIMIT 1
) r ON true
LEFT JOIN LATERAL (
 SELECT count(*) AS total_assinaturas
 FROM public.emenda_subempenho_assinaturas x WHERE x.documento_id=d.id
) a ON true
LEFT JOIN LATERAL (
 SELECT array_agg(g.grupo ORDER BY g.pos) AS grupos_pendentes
 FROM unnest(coalesce(m.grupos_obrigatorios,ARRAY[]::text[]))
 WITH ORDINALITY AS g(grupo,pos)
 WHERE NOT EXISTS (
  SELECT 1 FROM public.emenda_subempenho_assinaturas x
  WHERE x.documento_id=d.id AND x.grupo=g.grupo
 )
) f ON true
LEFT JOIN public.emenda_subempenho_encaminhamentos e ON e.documento_id=d.id
LEFT JOIN public.emenda_subempenho_conclusoes c ON c.documento_id=d.id;

NOTIFY pgrst, 'reload schema';
COMMIT;
