-- P1a: validação da origem oficial da publicação. Não atualiza registros existentes.
BEGIN;
CREATE OR REPLACE FUNCTION public.piso_url_dou_valida(p_url text)
RETURNS boolean LANGUAGE plpgsql IMMUTABLE SECURITY INVOKER SET search_path='' AS $$
DECLARE partes text[]; host text; caminho text; q text; par text; chave text; v text; chaves text[] := '{}'; dt text; d int; m int; a int;
BEGIN
 IF p_url IS NULL THEN RETURN false; END IF;
 p_url := btrim(p_url);
 IF p_url ~ '[[:space:][:cntrl:]]' OR strpos(p_url,chr(92))>0 THEN RETURN false; END IF;
 partes := regexp_match(p_url,'^https://([^/?#]+)(/[^?#]*)(?:\?([^#]*))?(?:#([^#]*))?$');
 IF partes IS NULL THEN RETURN false; END IF;
 host:=lower(partes[1]); caminho:=partes[2]; q:=partes[3];
 IF host IN ('www.in.gov.br','in.gov.br') THEN
   RETURN left(caminho,9)='/web/dou/' AND length(caminho)>9
     AND caminho !~* '(^|/)\.{1,2}(/|$)|%2e|%2f|%5c'
     AND caminho !~ '[^!-~]';
 END IF;
 IF host<>'pesquisa.in.gov.br' OR caminho<>'/imprensa/jsp/visualiza/index.jsp' OR partes[4] IS NOT NULL OR q IS NULL THEN RETURN false; END IF;
 IF cardinality(string_to_array(q,'&'))<>3 THEN RETURN false; END IF;
 FOREACH par IN ARRAY string_to_array(q,'&') LOOP
   chave:=split_part(par,'=',1); v:=split_part(par,'=',2);
   IF chave=ANY(chaves) THEN RETURN false; END IF;
   chaves:=array_append(chaves,chave);
   IF chave IN ('jornal','pagina') AND par ~ '^(jornal|pagina)=[1-9][0-9]{0,8}$' THEN CONTINUE;
   ELSIF chave='data' AND par ~* '^data=[0-9]{2}(/|%2f)[0-9]{2}(/|%2f)[0-9]{4}$' THEN
      dt:=regexp_replace(v,'%2f','/','gi'); d:=split_part(dt,'/',1)::int; m:=split_part(dt,'/',2)::int; a:=split_part(dt,'/',3)::int;
      IF a<1900 OR a>9999 THEN RETURN false; END IF;
      PERFORM make_date(a,m,d);
   ELSE RETURN false;
   END IF;
 END LOOP;
 RETURN chaves @> ARRAY['jornal','pagina','data']::text[];
EXCEPTION WHEN datetime_field_overflow OR invalid_datetime_format THEN RETURN false;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_url_dou_valida(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.piso_url_dou_valida(text) TO authenticated, service_role;
CREATE OR REPLACE FUNCTION public.piso_guard_url_dou()
RETURNS trigger LANGUAGE plpgsql SECURITY INVOKER SET search_path='' AS $$
BEGIN
 IF TG_OP='UPDATE' AND NEW.portaria_gm_url_dou IS NOT DISTINCT FROM OLD.portaria_gm_url_dou THEN RETURN NEW; END IF;
 IF NEW.portaria_gm_url_dou IS NOT NULL AND NOT public.piso_url_dou_valida(NEW.portaria_gm_url_dou) THEN
    RAISE EXCEPTION 'URL oficial do DOU inválida.' USING ERRCODE='23514';
 END IF;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.piso_guard_url_dou() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS trg_piso_guard_url_dou ON public.piso_competencias;
CREATE TRIGGER trg_piso_guard_url_dou BEFORE INSERT OR UPDATE OF portaria_gm_url_dou ON public.piso_competencias FOR EACH ROW EXECUTE FUNCTION public.piso_guard_url_dou();
COMMIT;
