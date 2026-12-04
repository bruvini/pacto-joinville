-- Complemento sintético das fixtures P1b e P3; nunca em produção.
DO $$ BEGIN IF current_database()<>'piso_p1b_fixture' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql STABLE AS $$ SELECT current_user::text $$;
ALTER TABLE public.piso_competencias ADD COLUMN municipal_config jsonb DEFAULT '{}', ADD COLUMN total_publicado_municipal numeric, ADD COLUMN relatorio_gerado_em timestamptz;
ALTER TABLE public.piso_obrigacoes ADD COLUMN valor_a_liquidar numeric, ADD COLUMN valor_aplicado numeric, ADD COLUMN alocacao_manual boolean DEFAULT true, ADD COLUMN ne_competencias text[], ADD COLUMN fonte text, ADD COLUMN cr_dotacao text, ADD COLUMN origem_recurso text DEFAULT 'atual', ADD COLUMN data_solicitacao_liquidacao date;
ALTER TABLE public.piso_subempenhos ADD COLUMN participante_id uuid, ADD COLUMN obrigacao_id uuid, ADD COLUMN legado boolean DEFAULT false, ADD COLUMN sequencia integer DEFAULT 1;
ALTER TABLE public.piso_documentos ADD COLUMN obrigacao_id uuid, ADD COLUMN participante_id uuid, ADD COLUMN subempenho_id uuid;
ALTER TABLE public.piso_encaminhamentos ADD COLUMN ocorrido_em timestamptz DEFAULT now();
ALTER TABLE public.piso_notificacoes_email ADD COLUMN participante_id uuid, ADD COLUMN processo_sei_numero text, ADD COLUMN processo_sei_link text, ADD COLUMN destinatarios text[], ADD COLUMN assunto text, ADD COLUMN corpo text;
CREATE TABLE public.piso_assinatura_matriz(tipo_documento text, slot_key text, opcional boolean);
CREATE TABLE public.piso_documento_assinaturas(id uuid DEFAULT gen_random_uuid() PRIMARY KEY, documento_id uuid, slot text);
GRANT SELECT,INSERT,UPDATE,DELETE ON public.piso_assinatura_matriz,public.piso_documento_assinaturas TO authenticated;
UPDATE public.piso_obrigacoes SET valor_solicitado=16000,fonte='fixture',cr_dotacao='fixture';
INSERT INTO public.piso_documentos(id,competencia_id,tipo,numero,numero_sei,link_sei,data_documento,obrigacao_id) VALUES
('70000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','nota_empenho','123/2026','123','https://sei.example.org/123','2026-12-04','40000000-0000-0000-0000-000000000001'),
('70000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000001','solicitacao_ne',null,'124','https://sei.example.org/124','2026-12-04','40000000-0000-0000-0000-000000000001');
INSERT INTO public.piso_encaminhamentos(id,documento_id,acao) VALUES(gen_random_uuid(),'70000000-0000-0000-0000-000000000002','encaminhado');

CREATE OR REPLACE FUNCTION public.has_any_role(uuid,public.app_role[]) RETURNS boolean LANGUAGE sql AS $$ SELECT CASE $1 WHEN '00000000-0000-0000-0000-000000000001'::uuid THEN 'acp'::public.app_role=ANY($2) WHEN '00000000-0000-0000-0000-000000000002'::uuid THEN 'aco'::public.app_role=ANY($2) WHEN '00000000-0000-0000-0000-000000000003'::uuid THEN 'admin'::public.app_role=ANY($2) ELSE false END $$;
INSERT INTO auth.users VALUES ('00000000-0000-0000-0000-000000000003');

CREATE TABLE IF NOT EXISTS public.profiles(id uuid PRIMARY KEY,nome text);
CREATE TABLE IF NOT EXISTS public.historico_logs(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),piso_competencia_id uuid,usuario_id uuid,usuario_nome text,acao text,detalhes jsonb,data_hora timestamptz DEFAULT now());
GRANT SELECT ON public.historico_logs TO authenticated;

ALTER TABLE public.piso_competencias ADD COLUMN IF NOT EXISTS competencia text DEFAULT '11/2026', ADD COLUMN IF NOT EXISTS exercicio_referencia integer, ADD COLUMN IF NOT EXISTS investsus_resumo jsonb, ADD COLUMN IF NOT EXISTS investsus_auditoria jsonb;
ALTER TABLE public.piso_obrigacoes ADD COLUMN IF NOT EXISTS exercicio integer;
INSERT INTO public.piso_assinatura_matriz(tipo_documento,slot_key,opcional) VALUES ('solicitacao_ne','auditor_fiscal',false),('solicitacao_ne','comissao',false),('solicitacao_ne','coordenador_ufi',false),('solicitacao_ne','diretora_financeira',false),('solicitacao_liquidacao','comissao',false),('aviso_liquidacao','comissao',false);
INSERT INTO public.piso_documento_assinaturas(documento_id,slot) SELECT '70000000-0000-0000-0000-000000000002',slot_key FROM public.piso_assinatura_matriz WHERE tipo_documento='solicitacao_ne';

-- Matriz sintética com os quatro slots obrigatórios observados em produção.
ALTER TABLE public.piso_assinatura_matriz ADD COLUMN cargos text[] DEFAULT ARRAY['Cargo fixture'];
ALTER TABLE public.piso_documento_assinaturas ADD COLUMN servidor_nome text DEFAULT 'Signatário fixture', ADD COLUMN cargo text DEFAULT 'Cargo fixture', ADD COLUMN assinado_em timestamptz DEFAULT now();
ALTER TABLE public.piso_encaminhamentos ADD COLUMN destino text;
ALTER TABLE public.piso_documentos ADD COLUMN created_at timestamptz DEFAULT now();
INSERT INTO public.piso_assinatura_matriz(tipo_documento,slot_key,opcional) VALUES ('solicitacao_anulacao','fiscal',false),('solicitacao_anulacao','gerente',false),('solicitacao_anulacao','diretor',false),('solicitacao_anulacao','financeira',false);
GRANT INSERT ON public.historico_logs TO authenticated;
