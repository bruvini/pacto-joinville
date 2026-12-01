# PACTO Joinville — Fase O0: preparação e baseline
Data de referência: 01/12/2026. Base auditada: `cff62890528885fc75a4f5c8d5fca17422de5911`.
Estado: **parcialmente executada; bloqueio de aceite e da Fase I**. Este PR é exclusivamente documental e de diagnóstico somente leitura; não contém migrations nem mudanças de runtime. A integração deste kit não constitui homologação ou autorização de publicação de alterações financeiras.

## Como reproduzir
Executar os scripts abaixo no banco correto e, quando disponível, na restauração segregada. Guardar o resultado em repositório de evidências privado, com data, commit, referência do ambiente e operador. Não anexar resultados produtivos, fingerprints, nomes de pessoas, tokens ou backups a este repositório público.

1. [H0](../scripts/emendas-fase-h0-baseline-readonly.sql): fotografia financeira e legado.
2. [H2](../scripts/emendas-fase-h2-seguranca-readonly.sql): inspeção estática de segurança.
3. [H3](../scripts/emendas-fase-h3-pos-implantacao-readonly.sql): integridade e cobertura observada.
4. [Matriz estruturada](../scripts/emendas-matriz-pvh-pos-implantacao-20261127.sql): presença da atualização de 27/11.
5. [O0 ampliado](../scripts/emendas-fase-o0-baseline-ampliado-readonly.sql): contagens e fingerprints de 35 tabelas de Emendas e cinco tabelas compartilhadas de assinaturas, somatórios novo/legado, fingerprints de colunas, views, funções, triggers, constraints, policies, índices e grants efetivos anon/authenticated. O SQL contém transação READ ONLY; a consulta SELECT isolada também foi exercitada via conector. A fotografia usa MD5 para detectar diferenças, não para assinatura criptográfica. A comparação deve utilizar a mesma versão, configuração de sessão e metodologia; hashes de todas as colunas podem mudar com alterações operacionais legítimas. Uma diferença não comprova corrupção.
6. Conferir a lista de versões em supabase_migrations.schema_migrations contra os arquivos de migrations no commit auditado. Não reaplicar migrations antigas nem inserir registros artificiais na tabela de controle. Investigar histórico de execução por Lovable/SQL Editor e equivalência de contratos por inspeção antes de reconciliar versões.

## Execução e pendências
| Item | Estado | Evidência/condição restante |
|---|---|---|
| O0.01 | Parcial | SHA da main confirmado; banco correspondente acessível pelo conector Lovable; confirmar versão efetivamente publicada no editor e vínculo exato do endpoint |
| O0.02 | Parcial | H2/H3 e pós-matriz executados; contratos catalogados; histórico formal de migrations divergente dos arquivos do Git, exige reconciliação sem replay |
| O0.03 | Executado | H0/H2/H3 e pós-matriz retornaram resultados; somente SELECT |
| O0.04 | Executado | O0 ampliado retornou contagens, somas e fingerprints; arquivar evidências completas em local privado |
| O0.05 | Executado | Inventário de livros financeiros, documentos, assinaturas, políticas e auditoria; nenhuma linha pessoal exportada |
| O0.06 | Bloqueado | Instância segregada ainda não comprovada; não usar banco operacional como homologação |
| O0.07 | Bloqueado | Backup restaurável e restauração ainda não comprovados |
| O0.08 | Parcial | Última execução no commit-base: 814/826 testes aprovados; build e tsc aprovados; 12 falhas investigadas abaixo; PR dispara novo CI |
| O0.09 | Pendente | Medição de rede e interação em browser autorizado; EXPLAIN em homologação |
| O0.10 | Parcial | ADRs revisadas; aprovação ACP/financeiro ainda necessária |

A verificação estática não substitui testes autenticados de RLS e concorrência. A presença material de uma função/coluna não comprova toda a equivalência de uma migration. Zero ocorrências de um cenário H3 significa não exercitado, não aprovado.

## CI: classificação inicial (execução 46011777519)
- Etapas (1): divergência na mensagem de prazo; validar semântica de atraso antes de corrigir expectativa.
- CACON memorando (1): divergência de conteúdo documental; comparar com template oficial e dados de entrada.
- Dashboard alertas (1): TypeError ao acessar filter de undefined; verificar contrato da fixture e comportamento com dados ausentes. Não mascarar dados obrigatórios.
- Dashboard CACON financeiro (1): total em centavos correto, divisão da média resulta em representação binária de ponto flutuante; decidir arredondamento/contrato de apresentação, preservar total.
- Piso listagem (1): filtro retorna dois itens em vez de um; revisar combinação de filtros e fixture.
- Piso identidade de parcelas (2): duplicidade da 13ª e exercício; validar regra institucional e restrições do banco antes de alterar comportamento.
- Piso reconferência (3): bloqueio reporta pré-requisitos em vez de reconferência; revisar ordem das validações e preservação das marcas.
- Piso regras (2): requisitos de Portaria/cálculo CNES e relatório executivo/notificação; conferir aderência às regras vigentes e fixtures.
Total: 12 falhas em 8 arquivos. Nenhuma falha identificada em Emendas na execução-base. Classificação é preliminar, não declaração de que os testes estão obsoletos. Corrigir em PRs específicos, sem skip, sem alterar regras financeiras para passar no CI. Fonte: https://github.com/bruvini/pacto-joinville/actions/runs/46011777519.

## O0.06–O0.07: portão de ambiente
Confirmar, em painel administrativo autorizado, URL e ID de produção, plano e mecanismo de backup/exportação disponíveis. Provisionar homologação separada somente com autorização e custo conhecido; credenciais e autenticação independentes. Não colocar service_role no cliente. Usar massa sintética para testes de escrita. Restaurar backup autorizado em destino segregado, comparar H0 e O0, documentar diferenças legitimamente anonimizadas e verificar arquivos Storage/segredos separadamente. Não copiar dados pessoais desnecessários para testes. Registrar operador, data, destino e teste de restauração; sem estes elementos, não marcar concluído.

## O0.09: protocolo de desempenho
Medir no browser autenticado em ambiente segregado, com mesma massa, perfil e condições. Para lista, detalhe, lançamento e cadeia de subempenho: 20 aberturas frias e 20 quentes por rota, registrar contagem de requisições REST/RPC, bytes transferidos, tempos até resumo utilizável e interação principal, p50/p95; não armazenar cabeçalhos de autorização ou payloads pessoais em HAR compartilhado. Registrar versão, hardware e rede. No banco isolado, EXPLAIN (ANALYZE, BUFFERS) apenas em SELECTs de leitura representativos, não em RPCs de escrita. Comparar na Fase N.

## O0.10: decisões a homologar
| ADR | Decisão proposta | Aprovação necessária |
|---|---|---|
| 01 | Reserva facultativa, ausência não bloqueia subempenho | ACP/financeiro: validar fluxo e limites |
| 02 | Preservar reservas existentes; definir teto específico para novas reservas | ACP/financeiro: validar exemplos e anulação |
| 03 | Componentes compartilhados, adaptadores, sem fusão de tabelas | revisão técnica e regressão |
| 04 | Política institucional versionada por módulo, exceções documentadas | autoridade competente e evidência SEI |
| 05 | Retificação por eventos, histórico preservado | ACP/financeiro, evidências de dependências |
| 06 | Autoridade para cancelamento, reabertura e retificação financeira | definir perfis e competência administrativa |
| 07 | Indicadores e prazos comuns, legado explícito | ACP: validar dicionário |
| 08 | Implantação incremental e rollback compatível | revisão técnica, ensaio em homologação |

Nenhum aceite institucional presumido. Fase I não deve alterar o motor financeiro antes de ADR-01/02, backup/restauração, segregação, reconciliação de contratos e estabilização de testes relevantes. PR documental pode ser integrado separadamente sem alteração da aplicação. Publicação no Lovable continua a cargo do operador; verificar SHA sincronizado e não confundir merge com deploy.
