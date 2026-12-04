DO $$ BEGIN IF current_database()<>'piso_dou_fixture' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN;
CREATE TABLE public.piso_competencias(id integer PRIMARY KEY,portaria_gm_url_dou text, observacao text);
INSERT INTO public.piso_competencias VALUES(1,'https://legacy.example.org/old',null),(2,null,null);
GRANT SELECT,INSERT,UPDATE ON public.piso_competencias TO authenticated;
