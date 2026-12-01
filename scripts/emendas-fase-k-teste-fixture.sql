-- Banco descartável exclusivamente sintético. Não executar em produção.
DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco de teste incorreto'; END IF; END $$;
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE SCHEMA auth;
CREATE TABLE auth.users(id uuid PRIMARY KEY);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
CREATE TYPE public.app_role AS ENUM ('admin','acp','aco');
CREATE FUNCTION public.has_any_role(p_uid uuid,p_roles public.app_role[]) RETURNS boolean LANGUAGE sql STABLE AS $$
 SELECT CASE p_uid::text WHEN '00000000-0000-0000-0000-000000000001' THEN 'admin'::public.app_role=ANY(p_roles)
 WHEN '00000000-0000-0000-0000-000000000002' THEN 'acp'::public.app_role=ANY(p_roles)
 WHEN '00000000-0000-0000-0000-000000000003' THEN 'aco'::public.app_role=ANY(p_roles)
 ELSE false END $$;
GRANT USAGE ON SCHEMA auth TO authenticated,anon;
CREATE TABLE public.emendas(id uuid PRIMARY KEY);
CREATE TABLE public.emenda_subempenhos(id uuid PRIMARY KEY,emenda_id uuid NOT NULL REFERENCES public.emendas(id),lancamento_id uuid NOT NULL,status text NOT NULL,valor_subempenhado numeric(16,2),atualizado_em timestamptz DEFAULT now(),UNIQUE(id,emenda_id));
CREATE TABLE public.emenda_conciliacoes_ne(lancamento_id uuid PRIMARY KEY);
CREATE FUNCTION public.emenda_auditar_lancamento() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RETURN NEW; END $$;
INSERT INTO auth.users SELECT ('00000000-0000-0000-0000-00000000000'||n)::uuid FROM generate_series(1,3)n;
INSERT INTO public.emendas VALUES('10000000-0000-0000-0000-000000000001');
INSERT INTO public.emenda_subempenhos(id,emenda_id,lancamento_id,status) VALUES
 ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','rascunho');
