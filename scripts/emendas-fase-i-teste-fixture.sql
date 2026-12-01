-- Fixture estritamente sintética; não representa o schema completo do PACTO.
-- Executar exclusivamente em instância descartável, banco fase_i.
DO $$ BEGIN IF current_database()<>'fase_i' THEN RAISE EXCEPTION 'Banco de teste incorreto'; END IF; END $$;
CREATE TABLE public.emendas(id uuid PRIMARY KEY,situacao text);
CREATE TABLE public.emenda_solicitacoes(id uuid PRIMARY KEY,emenda_id uuid,status text,numero_ne text,exercicio_ne integer,valor_ne numeric(16,2));
CREATE TABLE public.emenda_lancamentos(id uuid PRIMARY KEY,emenda_id uuid,solicitacao_id uuid,status text,excluido_em timestamptz);
CREATE TABLE public.emenda_lancamento_meses(lancamento_id uuid,competencia_id uuid,PRIMARY KEY(lancamento_id,competencia_id));
CREATE TABLE public.emenda_ne_competencias(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),emenda_id uuid,lancamento_id uuid,solicitacao_id uuid,competencia_id uuid,valor_alocado numeric(16,2),status text DEFAULT 'ativa',motivo_revisao text,registrado_por uuid,registrado_em timestamptz DEFAULT now(),UNIQUE(solicitacao_id,competencia_id));
CREATE TABLE public.emenda_subempenhos(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),emenda_id uuid,lancamento_id uuid,solicitacao_id uuid,competencia_id uuid,status text DEFAULT 'rascunho',valor_solicitado numeric(16,2),valor_subempenhado numeric(16,2));
CREATE TABLE public.emenda_anulacoes(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),emenda_id uuid,lancamento_id uuid,valor numeric(16,2));
CREATE TABLE public.emenda_liberacoes(lancamento_id uuid,valor numeric(16,2));
CREATE TABLE public.emenda_conciliacoes_ne(id uuid,lancamento_id uuid,numero_sei text,link_sei text);
CREATE TABLE public.emenda_encerramentos_sem_execucao(lancamento_id uuid,competencia_id uuid);
CREATE TABLE public.emenda_fluxo_documentos(lancamento_id uuid,contexto text,reaberto_em timestamptz,enviado_em timestamptz,anulacao_id uuid);
CREATE VIEW public.emenda_subempenho_resumo AS
 SELECT s.id AS solicitacao_id,0::numeric AS total_liberado_legado,
 coalesce((SELECT sum(CASE WHEN x.status='subempenhado' THEN x.valor_subempenhado ELSE x.valor_solicitado END) FROM public.emenda_subempenhos x WHERE x.solicitacao_id=s.id AND x.status<>'cancelado'),0) AS total_comprometido_novo,
 coalesce((SELECT sum(x.valor_subempenhado) FROM public.emenda_subempenhos x WHERE x.solicitacao_id=s.id AND x.status='subempenhado'),0) AS total_subempenhado_confirmado,
 'novo_subempenho'::text AS modelo_financeiro FROM public.emenda_solicitacoes s;
CREATE VIEW public.emenda_f_competencias_painel AS
 SELECT m.lancamento_id,m.competencia_id,
 coalesce((SELECT sum(a.valor_alocado) FROM public.emenda_ne_competencias a WHERE a.lancamento_id=m.lancamento_id AND a.competencia_id=m.competencia_id AND a.status='ativa'),0) AS valor_distribuido,
 coalesce((SELECT sum(CASE WHEN x.status='subempenhado' THEN x.valor_subempenhado ELSE x.valor_solicitado END) FROM public.emenda_subempenhos x WHERE x.lancamento_id=m.lancamento_id AND x.competencia_id=m.competencia_id AND x.status<>'cancelado'),0) AS compromissos_novos,
 'pendente'::text AS situacao_competencia,0::bigint AS documentos_novos_pendentes,0::bigint AS documentos_legados_pendentes,
 0::bigint AS subempenhos_pendentes,0::bigint AS subempenhos_nao_conciliados,0::numeric AS pago_liquido_novo,0::numeric AS pago_legado
 FROM public.emenda_lancamento_meses m;
-- IDs determinísticos apenas para testes.
INSERT INTO public.emendas SELECT ('00000000-0000-0000-0000-00000000000'||n)::uuid,'ativa' FROM generate_series(1,3)n;
INSERT INTO public.emenda_solicitacoes SELECT ('10000000-0000-0000-0000-00000000000'||n)::uuid,('00000000-0000-0000-0000-00000000000'||n)::uuid,'emitida',n::text,2026,100 FROM generate_series(1,3)n;
INSERT INTO public.emenda_lancamentos SELECT ('20000000-0000-0000-0000-00000000000'||n)::uuid,('00000000-0000-0000-0000-00000000000'||n)::uuid,('10000000-0000-0000-0000-00000000000'||n)::uuid,'emitido',NULL FROM generate_series(1,3)n;
INSERT INTO public.emenda_lancamento_meses SELECT l.id,('30000000-0000-0000-0000-00000000000'||n)::uuid FROM public.emenda_lancamentos l CROSS JOIN generate_series(1,3)n;
