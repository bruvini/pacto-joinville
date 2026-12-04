# Piso — P0/P1a: DOU e extração documental

Base: 835e869. Não incluir dados produtivos ou fingerprints neste repositório. Baseline agregado consultado em leitura; backup restaurável e reconciliação integral de migrations continuam pendentes.

P1a aceita os dois endereços oficiais, unifica validação TS e regra SQL com corpus comum, permite extrair metadados mensais quando a linha municipal não for extraída (somente se não houver valores oficiais já registrados; controle de concorrência), e evita apresentar valor calculado como zero quando faltam componentes. Não confirma ausência, não altera InvestSUS, não conclui Etapa 2 por exceção, não modifica disponibilidade, empenhos, reservas, pagamentos ou papéis. A 13ª mantém o requisito de conferência de valores.

Instalação controlada: executar scripts/piso-p1a-dou-oficial.sql e scripts/piso-p1a-dou-postflight.sql. O gatilho não revalida URL histórica inalterada, mas rejeita novos links inválidos. Nenhuma atualização de registros durante DDL. Validar publicação mensal e 13ª no navegador; Edge Function exige implantação própria se usada. A função de validação comprova formato, não autenticidade.

P1b ainda requer confirmação humana vinculada a PDF/hash, autoria, reconferência, bloqueio transacional de novas operações financeiras no estado excepcional e testes de autorização. Não habilitar a conclusão excepcional antes dessas garantias. P2–P6 continuam separados. Não considerar valor apurado como autorização.
