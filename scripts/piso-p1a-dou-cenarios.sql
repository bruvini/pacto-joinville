DO $$ DECLARE r record; BEGIN FOR r IN SELECT * FROM (VALUES
('https://www.in.gov.br/web/dou/-/portaria-1',true),
('https://in.gov.br/web/dou/portaria',true),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=03/12/2026',true),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?data=29%2F02%2F2024&pagina=1&jornal=515',true),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=29/02/2026',false),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=03/12/2026&pagina=1',false),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=0&data=03/12/2026',false),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&data=03/12/2026',false),
('http://www.in.gov.br/web/dou/x',false),
('https://www.in.gov.br.evil.com/web/dou/x',false),
('https://evil.in.gov.br/web/dou/x',false),
('https://evil@www.in.gov.br/web/dou/x',false),
('https://www.in.gov.br:443/web/dou/x',false),
('https://www.in.gov.br/x/web/dou/x',false),
('https://www.in.gov.br/web/dou/../x',false),
('https://www.in.gov.br/web/dou/%2e%2e/x',false),
('https://www.in.gov.br/web/dou/',false),
('https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=03/12/2026#x',false),
('https://www.in.gov.br/web/dou/x?ref=abc',true)
) AS t(url,esperado) LOOP IF public.piso_url_dou_valida(r.url) IS DISTINCT FROM r.esperado THEN RAISE EXCEPTION 'Falha de contrato: %',r.url; END IF; END LOOP; END $$;
SET ROLE authenticated;
UPDATE public.piso_competencias SET observacao='legado preservado' WHERE id=1;
UPDATE public.piso_competencias SET portaria_gm_url_dou='https://pesquisa.in.gov.br/imprensa/jsp/visualiza/index.jsp?jornal=515&pagina=177&data=03/12/2026' WHERE id=2;
DO $$ BEGIN BEGIN UPDATE public.piso_competencias SET portaria_gm_url_dou='https://evil.example/x' WHERE id=2; RAISE EXCEPTION 'URL indevida aceita'; EXCEPTION WHEN check_violation THEN NULL; END; BEGIN INSERT INTO public.piso_competencias VALUES(3,'https://evil.example/x',null); RAISE EXCEPTION 'INSERT indevido'; EXCEPTION WHEN check_violation THEN NULL; END; END $$;
RESET ROLE;
DO $$ BEGIN IF has_function_privilege('anon','public.piso_url_dou_valida(text)','EXECUTE') OR has_function_privilege('authenticated','public.piso_guard_url_dou()','EXECUTE') THEN RAISE EXCEPTION 'Grants indevidos'; END IF; END $$;
