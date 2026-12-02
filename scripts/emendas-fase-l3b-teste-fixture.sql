-- EXCLUSIVAMENTE fixture descartável fase_k. Substitui tabelas mínimas anteriores
-- por E1/E2/E3 reais. Nunca executar este arquivo no banco produtivo.
DO $$ BEGIN IF current_database()<>'fase_k' THEN RAISE EXCEPTION 'Banco incorreto'; END IF; END $$;
DROP TABLE public.emenda_pagamento_parcelas,public.emenda_pagamento_programacoes,public.emenda_pagamento_comprovantes,public.emenda_pagamento_ajustes,public.emenda_pagamento_retificacoes,public.emenda_pagamento_conciliacoes;
GRANT SELECT ON public.emenda_liberacoes,public.emenda_blocos_pagamento,public.emenda_conciliacoes_ne TO authenticated;
