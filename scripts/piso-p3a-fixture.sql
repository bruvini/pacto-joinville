-- Complemento de fixture P1b. Executar em banco descartável.
DO $$ BEGIN IF current_database()<>'piso_p1b_fixture' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
CREATE TABLE public.piso_afc_contas_fms(id uuid PRIMARY KEY,identificacao text,data_saldo date,saldo_bancario numeric,compromissos_preexistentes numeric,documento_sei text,documento_link text);
ALTER TABLE public.piso_afc_conciliacoes ADD COLUMN conta_id uuid, ADD COLUMN valor_reservado numeric DEFAULT 0;
GRANT SELECT ON public.piso_afc_contas_fms TO authenticated;
INSERT INTO public.piso_afc_contas_fms VALUES('60000000-0000-0000-0000-000000000001','Conta fixture','2026-12-04',18000,4000,'123','https://sei.example.org/extrato');
INSERT INTO public.piso_afc_conciliacoes(id,competencia_id,situacao,conta_id,valor_reservado) VALUES('60000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000002','confirmada','60000000-0000-0000-0000-000000000001',2000);
