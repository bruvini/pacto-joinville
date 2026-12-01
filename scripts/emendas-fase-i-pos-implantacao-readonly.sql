-- Fase I · verificação pós-implantação. Somente leitura.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY;
SELECT jsonb_build_object(
 'fase_i_ativa', EXISTS(SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='emenda_f_ne_painel' AND column_name='fase_i_ativa'),
 'nes', (SELECT count(*) FROM public.emenda_f_ne_painel),
 'ne_liquida', (SELECT coalesce(sum(ne_liquida),0) FROM public.emenda_f_ne_painel),
 'compromissos', (SELECT coalesce(sum(compromissos_novos),0) FROM public.emenda_f_ne_painel),
 'reservas', (SELECT coalesce(sum(distribuido_competencias),0) FROM public.emenda_f_ne_painel),
 'pago_novo', (SELECT coalesce(sum(pago_liquido_novo),0) FROM public.emenda_f_ne_painel),
 'saldo_livre', (SELECT coalesce(sum(saldo_disponivel_anular),0) FROM public.emenda_f_ne_painel),
 'saldo_negativo', (SELECT count(*) FROM public.emenda_f_ne_painel WHERE saldo_disponivel_anular<0),
 'acima_da_reserva', (SELECT count(*) FROM public.emenda_f_competencias_painel WHERE valor_distribuido>0 AND compromissos_novos>valor_distribuido),
 'view_security_invoker',(SELECT coalesce('security_invoker=true'=ANY(reloptions),false) FROM pg_class WHERE oid='public.emenda_f_ne_painel'::regclass),
 'triggers_ativos',(SELECT count(*) FROM pg_trigger WHERE tgname IN ('guard_emenda_ne_competencias','guard_emenda_c_subempenho_distribuicao','guard_emenda_c_anulacao_distribuicao','guard_emenda_subempenhos') AND tgenabled IN ('O','A'))
) AS fase_i;
COMMIT;
