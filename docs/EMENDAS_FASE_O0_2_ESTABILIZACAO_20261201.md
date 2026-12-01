# PACTO Joinville — O0.2: estabilização e fechamento da preparação
Data: 01/12/2026. Base: PR #88; correções integradas nos PRs #89, #90 e #91. Sem alteração SQL produtiva.

## 1. Correções por domínio
- [#89 Piso](https://github.com/bruvini/pacto-joinville/pull/89): 8 falhas anteriores eliminadas na execução do PR (824 aprovados, 4 falhas externas; 828 testes). Duplicidade sem ID: ignorar só quando o ID de edição foi informado. Listagem: grupo 11 encerrado, grupo 10 anulação; preservar reconferência. Testes da Portaria na etapa 2, reconferência de pré-requisitos e encerramento na etapa 9, sem dispensar evidências anteriores.
- [#90 CACON](https://github.com/bruvini/pacto-joinville/pull/90): 2 falhas eliminadas (817 aprovados, 10 externas; 827 testes). Média calculada a partir de centavos inteiros, sem modificar total ou arredondar média fracionária; teste do texto atual verifica separadamente memorando e anexo.
- [#91 Dashboard/etapas](https://github.com/bruvini/pacto-joinville/pull/91): 2 falhas eliminadas (816 aprovados, 10 externas; 826 testes). Fixture PVH completa entradas obrigatórias; teste de prazo mantém nível crítico e etapa pendente, ajusta texto vigente.
- Nenhum teste removido ou ignorado. Três novos cenários adicionados. CI combinado após os merges: [execução 46662709845](https://github.com/bruvini/pacto-joinville/actions/runs/46662709845): **829/829 testes e 114/114 arquivos aprovados**, build e TypeScript aprovados. Nenhuma falha restante.

## 2. Reconciliação de migrations
- Manifesto [SQL somente leitura](../scripts/emendas-fase-o0-2-reconciliacao-readonly.sql) contém nomes, versões e Git blob SHAs de 153 arquivos na base. Há 152 versões distintas; `20260705_add_parent_id.sql` e `20260705_parcelas_competencia.sql` compartilham prefixo de oito dígitos. Verificar efeito e ordem; não renomear ou reaplicar cegamente.
- Fotografia O0: 5 versões registradas no histórico, 3 coincidentes, estruturas de Emendas presentes. Não equivale a prova de aplicação integral. O acesso de banco Lovable atingiu a cota de ações; nova consulta não foi executada.
- Executar a reconciliação e guardar JSON em local restrito; conferir H0/H2/H3, pós-matriz e O0 ampliado na mesma sessão de revisão. Para cada migration, registrar estado: registrada e efeito final compatível; substituída por alteração posterior; efeito presente sem registro; ausência confirmada; divergente; pendente de comprovação. Revisar cumulativamente definições e dependências; comparar com schema restaurado em homologação. Não classificar arquivo pelo nome apenas. Não rodar db push, migration repair ou reaplicar arquivos históricos antes da aprovação e teste em cópia.
- O relatório de reconciliação não modifica a tabela de migrations. A decisão de alinhar histórico deverá ser específica, fundamentada no efeito final e aprovada. Revisar particularmente migrations com versões duplicadas, não renomear arquivos já aplicados cegamente.

## 3. Ambiente segregado e backup
Escolha técnica proposta: Supabase local em Docker Desktop no computador autorizado (sem contratação de projeto adicional). O repositório inclui configuração de endpoint de produção; não iniciar o frontend usando o .env original. O Supabase do PACTO não está listado no conector direto; acesso ao banco Lovable limitado por cota. O ambiente atual de execução não possui Docker, CLI Supabase, psql nem acesso de rede para clonar o GitHub. Portanto **nenhum ambiente isolado foi efetivamente iniciado, backup baixado ou restauração realizada**.

Procedimento:
1. Operador autorizado confirma projeto/endpoint e versão publicada no Lovable, identifica mecanismo de backup/exportação autorizado. Se não houver exportação disponível no painel Lovable, solicitar ao administrador do projeto acesso de leitura/backup; nunca compartilhar senha, JWT ou chave privilegiada no chat/Git.
2. Consultar documentação oficial [backups](https://supabase.com/docs/guides/platform/backups), [desenvolvimento local](https://supabase.com/docs/guides/local-development), [restauração](https://supabase.com/docs/guides/platform/migrating-within-supabase) e versão instalada da CLI. Backup do banco não inclui automaticamente bytes de objetos Storage; conferir separadamente.
3. Preparar diretório de homologação separado, fora do clone produtivo, com Docker Desktop e Supabase CLI. Conferir supabase --version, supabase init --help, supabase start --help e documentação para versão instalada; iniciar stack local vazia e confirmar endpoints em localhost/127.0.0.1. Não vincular a CLI ao projeto produtivo. Não usar db reset --linked. Não executar replay de 153 migrations até reconciliar histórico e dependências. Usar cópia de schema aprovada do banco real como referência; habilitar extensões e papéis de acordo com provedor.
4. Exportar backup autorizado para armazenamento criptografado e restrito; validar checksum e data de corte. Restaurar em instância segregada com versão compatível, utilizando procedimento do provedor e ferramenta correspondente ao formato (pg_restore para arquivo custom ou psql para SQL plain). Verificar host de destino antes de qualquer escrita. Nunca restaurar backup na produção para testar. Não misturar a cópia restrita de restauração com ambiente de testes de escrita; depois de comparar integridade, usar esquema com massa sintética para testes.
5. Após restaurar, repetir H0 e O0 ampliado; comparar fingerprints com mesma versão, timezone, DateStyle e mesma fotografia de origem. Documentar diferenças por anonimização e inconsistências. Conferir RLS, funções, constraints, índices, triggers, Auth/Storage/Edge Functions e segredos separadamente. Testar usuários Admin, ACP, ACO e anon no ambiente sintético.
6. Frontend de homologação deve usar apenas URL e chave pública locais, sem secrets de produção; desativar e-mail/webhooks e demais integrações externas. Conferir requisições no browser e testar isolamento. Registrar nome do ambiente, endereço local, data, operador, commit, backup ID/checksum, resultado de restauração e aceite. Não registrar credenciais.

## 4. Portões restantes
- O0.01: confirmar SHA efetivamente sincronizado/publicado e endpoint.
- O0.02: executar script e reconciliar efeitos cumulativos; permanece parcial.
- O0.06 e O0.07: ambiente segregado e restauração pendentes; bloqueiam Fase I.
- O0.08: concluído; CI combinado aprovado, sem testes ignorados.
- O0.09: medir browser e planos de execução no ambiente segregado.
- O0.10: validar ADR-01/02 com ACP/financeiro e atribuições administrativas.
O0 não está homologada. Merge de documentação e correções de regressão não autoriza mudança do motor financeiro. Publicação Lovable cabe ao operador.
