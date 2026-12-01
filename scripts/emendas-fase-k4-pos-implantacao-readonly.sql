-- Somente leitura. Antes da aprovação institucional, o esperado é zero versões ativas.
SELECT count(*) AS versoes, count(*) FILTER(WHERE ativa) AS ativas FROM public.emenda_sub_matriz_institucional;
SELECT count(*) AS matrizes_locais, count(*) FILTER(WHERE politica_institucional_id IS NOT NULL) AS derivadas FROM public.emenda_subempenho_matrizes;
SELECT has_table_privilege('anon','public.emenda_sub_matriz_institucional','SELECT') AS anon_leitura,
 has_table_privilege('authenticated','public.emenda_sub_matriz_institucional','INSERT') AS escrita_direta,
 has_function_privilege('anon','public.emenda_k_matriz_institucional_homologar(text,text,text)','EXECUTE') AS anon_homologa,
 has_function_privilege('authenticated','public.emenda_k_resolver_matriz(uuid,text)','EXECUTE') AS resolver_exposto;
