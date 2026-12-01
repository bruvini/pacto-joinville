-- Após instalar as três funções e view reais, no banco descartável.
CREATE TRIGGER guard_reserva BEFORE INSERT OR UPDATE OR DELETE ON public.emenda_ne_competencias FOR EACH ROW EXECUTE FUNCTION public.emenda_ne_competencia_validar();
CREATE TRIGGER guard_sub BEFORE INSERT OR UPDATE ON public.emenda_subempenhos FOR EACH ROW EXECUTE FUNCTION public.emenda_c_guard_subempenho_distribuicao();
CREATE TRIGGER guard_anulacao BEFORE INSERT OR UPDATE ON public.emenda_anulacoes FOR EACH ROW EXECUTE FUNCTION public.emenda_c_guard_anulacao_distribuicao();
DO $test$
DECLARE em uuid:='00000000-0000-0000-0000-000000000001'; lan uuid:='20000000-0000-0000-0000-000000000001';
 ne uuid:='10000000-0000-0000-0000-000000000001'; a uuid:='30000000-0000-0000-0000-000000000001'; b uuid:='30000000-0000-0000-0000-000000000002'; c uuid:='30000000-0000-0000-0000-000000000003';
 reserva uuid;
BEGIN
 INSERT INTO public.emenda_ne_competencias(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_alocado) VALUES(em,lan,ne,a,60) RETURNING id INTO reserva;
 INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES(em,lan,ne,b,40);
 IF (SELECT saldo_disponivel_anular FROM public.emenda_f_ne_painel WHERE lancamento_id=lan) IS DISTINCT FROM 0::numeric THEN RAISE EXCEPTION 'Saldo incorreto, reserva de outra competência consumida'; END IF;
 BEGIN
  INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES(em,lan,ne,b,0.01);
  RAISE EXCEPTION 'Excesso de subempenho não rejeitado';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  INSERT INTO public.emenda_ne_competencias(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_alocado) VALUES(em,lan,ne,c,1);
  RAISE EXCEPTION 'Reserva acima do saldo não rejeitada';
 EXCEPTION WHEN check_violation THEN NULL; END;
 BEGIN
  INSERT INTO public.emenda_anulacoes(emenda_id,lancamento_id,valor) VALUES(em,lan,1);
  RAISE EXCEPTION 'Anulação indevida não rejeitada';
 EXCEPTION WHEN check_violation THEN NULL; END;
 INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES(em,lan,ne,a,30);
 BEGIN
  UPDATE public.emenda_ne_competencias SET valor_alocado=29,motivo_revisao='Revisão de teste sintético' WHERE id=reserva;
  RAISE EXCEPTION 'Redução abaixo do compromisso não rejeitada';
 EXCEPTION WHEN check_violation THEN NULL; END;
 UPDATE public.emenda_ne_competencias SET valor_alocado=30,motivo_revisao='Revisão de teste sintético' WHERE id=reserva;
 IF (SELECT saldo_disponivel_anular FROM public.emenda_f_ne_painel WHERE lancamento_id=lan) IS DISTINCT FROM 30::numeric THEN RAISE EXCEPTION 'Revisão incorreta'; END IF;
 BEGIN
  INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES(em,lan,ne,a,1);
  RAISE EXCEPTION 'Teto específico não rejeitou excedente';
 EXCEPTION WHEN check_violation THEN NULL; END;
 INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES(em,lan,ne,b,20);
 INSERT INTO public.emenda_anulacoes(emenda_id,lancamento_id,valor) VALUES(em,lan,10);
 IF (SELECT saldo_disponivel_anular FROM public.emenda_f_ne_painel WHERE lancamento_id=lan) IS DISTINCT FROM 0::numeric THEN RAISE EXCEPTION 'Saldo após anulação incorreto'; END IF;
 IF (SELECT compromissos_novos FROM public.emenda_f_ne_painel WHERE lancamento_id=lan) IS DISTINCT FROM 90::numeric THEN RAISE EXCEPTION 'Compromissos alterados indevidamente'; END IF;
 INSERT INTO public.emenda_subempenhos(emenda_id,lancamento_id,solicitacao_id,competencia_id,valor_solicitado) VALUES('00000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002',a,100);
 IF (SELECT saldo_disponivel_anular FROM public.emenda_f_ne_painel WHERE lancamento_id='20000000-0000-0000-0000-000000000002') IS DISTINCT FROM 0::numeric THEN RAISE EXCEPTION 'NE independente sem reserva falhou'; END IF;
 RAISE NOTICE 'Fase I: cenários financeiros sintéticos aprovados';
END
$test$;
