# Emendas — Fase O: homologação integrada

Data: 03/12/2026. Base de revisão: `449e9c0a318c01a1138c295daf89ea035fa05ea1` (PR #107).
Escopo congelado: não criar funcionalidades, migrations, permissões, fluxos ou atos administrativos. Somente testes, evidências e correções comprovadas. Não publicar automaticamente.

## Evidência inicial e limites

- O operador confirmou instalação e pós-flight N em 03/12/2026: seis contratos invoker, seis executáveis por authenticated, nenhum por anon, índice válido e nenhuma NE com saldo negativo. Valores e JSON produtivos ficam em custódia restrita, fora do repositório público.
- CI main do PR #107: [aplicação](https://github.com/bruvini/pacto-joinville/actions/runs/46955157007), log de 880/880 testes, 124/124 arquivos, build e contratos aprovados; diagnóstico TypeScript sem erro identificado no log. [SQL N](https://github.com/bruvini/pacto-joinville/actions/runs/46955156949) aprovado.
- A Fase O aciona as três suítes PostgreSQL (I, K/L e N) e a validação geral no mesmo PR e na integração; permite reexecução manual das suítes SQL. TypeScript passa a ser bloqueante. Não há alteração de runtime nem de SQL produtivo.
- Os fixtures PostgreSQL são descartáveis e parcialmente independentes; não são restauração integral da aplicação. Não inferir aceite operacional, equivalência de migrations, concorrência integral ou homologação institucional de seu sucesso.
- Resultados de CI O e aceite humano devem ser registrados com SHA exato e links, sem dados reais nem credenciais neste repositório.

## Matriz obrigatória (38 cenários)

P = evidência parcial ou teste sintético existente a reexecutar, ainda sem aceite integral; A = evidência automatizada geral anterior a reconfirmar no CI O; N = não demonstrado integralmente. Nenhum destes estados é aceite operacional. Os nomes abaixo indicam evidência candidata, não resultado novo. Para cada caso guardar ambiente/commit, perfil, resultado esperado e observado, referência da evidência e situação.

| ID | Verificação | Evidência / complemento | Estado inicial |
|---|---|---|---|
| O.F01 | Solicitação sem reserva | I: guard e view em fixture; validar RPC integral | P |
| O.F02 | Multi-competência e múltiplas NEs | I: NEs independentes; operação integral | P |
| O.F03 | Múltiplos subempenhos mesma competência | I: proteção agregada; RPC integral | P |
| O.F04 | Reservas mistas protegidas | I: cenários de excesso/teto | P |
| O.F05 | Solicitação concorrente | I: duas sessões, um vencedor; RPC integral | P |
| O.F06 | Idempotência e payload incompatível | K/L: casos específicos; B2/RPC de criação integral | P |
| O.F07 | Anulação residual e valor efetivo do aviso | I: guarda/revisão; evidência do aviso e divergência | P |
| O.F08 | NE encerrada e legado | L4: bloqueio de NE; conflito legado a validar | P |
| O.D01 | Fiscal opcional e Comissão obrigatória | K: envio sem assinatura bloqueado; validar matriz real | P |
| O.D02 | Envio SEFAZ exigível | K: envio e avanço atômicos em fixture | P |
| O.D03 | Política vigente e exceção | K4: versão vigente e exceção preexistente; homologação real | P |
| O.D04 | Política histórica preservada | K4: documento mantém versão anterior | P |
| O.D05 | Ausência de política | K4: formalização bloqueada; sem aprovação automática | P |
| O.D06 | Retificação e reconferência | K/L: L1, L2 e L2b; aceite visual | P |
| O.D07 | Blur, erro, rascunho e envio nos 3 módulos | K: rascunho, versão e bloqueio; navegador Piso/PVH/Emendas | P |
| O.D08 | Matriz existente compartilhada | CI aplicação; validar requisitos reais por módulo | P |
| O.D09 | Encaminhamento padrão PVH | K: persistência e transição; comparar UI | P |
| O.P01 | Pagamentos integral/parcial | E/L3b/L4: RPCs reais em fixture; ciclo completo | P |
| O.P02 | Reprogramação/cancelamento | E/L3b: histórico regularizado; operação completa | P |
| O.P03 | Devolução/estorno e limites | E/L3b: recuperação; testar limite e concorrência | P |
| O.P04 | Bloqueio sem aviso/acima do valor | E: testes existentes; RPC integral e evidências | P |
| O.P05 | Cancelamento de rascunho | B/I: regressão de saldo; cenário integral | P |
| O.P06 | Cancelamento formal autorizado | L3a/L3b: ato, autorização e histórico | P |
| O.P07 | Retificação incompatível bloqueada | L3b: quitação, programação, saldo e rollback | P |
| O.P08 | Reabertura e nova conciliação | L4: snapshots, idempotência, nova conciliação | P |
| O.P09 | Operações incompatíveis durante revisão | L2b/L4: gates específicos; revisar todos | P |
| O.S01 | Perfis Admin/ACP/ACO e demais | K/L/N: papéis sintéticos; perfis reais e matriz formal | P |
| O.S02 | Anon e não autorizado | K/L/N: grants e rejeições em fixture | P |
| O.S03 | Escopo cruzado | N: identificadores cruzados; mutações ainda a validar | P |
| O.S04 | Escrita direta | K/L: negativas específicas; todos os livros a validar | P |
| O.S05 | Grants/RLS/invoker/definer/search_path/chaves | H2 e pós-flights, inspeção estática; auditoria integral pendente | P |
| O.S06 | Preservação de registros | O0: fotografias de corte; comparar novo baseline e eventos legítimos | P |
| O.S07 | Piso integral | CI geral, roteiro funcional abaixo | P |
| O.S08 | PVH integral | CI geral, roteiro funcional abaixo | P |
| O.S09 | Suite geral, build, TypeScript | CI #107: 880/880; reexecutar e conferir sem skips | A |
| O.S10 | Dashboard, filtros, indicadores, exportação | M/N: testes de projeção e cursor; aceite navegador | P |
| O.S11 | Paginação e ganho medido | N: 206 eventos sem omissão; benchmark p50/p95 ainda ausente | P |
| O.S12 | Carregamento/recarga sem escrita | Verificar rede e snapshots em ambiente segregado | N |

## Execução automatizada

Os quatro workflows existentes são acionados juntos neste PR. No banco descartável, I executa o guard de saldo e corrida de duas sessões; K/L executa cadeia D2, K1b/K4, retificações, cancelamentos e livro E, L4; N executa contratos de leitura, escopo e cursor. A aplicação executa `bun run test`, `bun run build` (contratos incluídos) e `bunx tsc --noEmit` obrigatórios. Inspecionar logs, quantidade de testes e eventuais skips. Não aceitar somente estado verde de um subconjunto. Não usar credenciais produtivas nos workflows. Para rodar novamente, abrir Actions e executar manualmente os workflows SQL no mesmo ref e a validação de aplicação.

## Roteiro de homologação funcional

Pré-requisitos: ambiente separado, endpoint identificado, dados sintéticos/minimizados autorizados, usuários de homologação Admin/ACP/ACO/não autorizado, integrações externas desligadas. Caso ausente, classificar como bloqueado; não simular atos em produção. O [runbook O0.2](EMENDAS_FASE_O0_2_ESTABILIZACAO_20261201.md) e [roteiro H](EMENDAS_FASE_H_HOMOLOGACAO_ACP_20261126.md) permanecem aplicáveis. Smoke RLS existente: `scripts/emendas-fase-h-smoke-rls.mjs`, somente com ambiente segregado confirmado e tokens próprios.

1. Emendas: abrir NE, verificar próxima ação e saldos; criar solicitações integrais/parciais/múltiplas, com/sem reserva; testar limites, anulação e legado. Repetir com sessões concorrentes (solicitação × solicitação, solicitação × anulação).
2. Cadeia documental: gravar por blur, recarregar, simular falha de rede em ambiente isolado, confirmar ausência de formalização automática. Conferir assinatura opcional/obrigatória, encaminhamento, versão vigente e exceção, política ausente, correção e reconferência.
3. Pagamentos: registrar programação e comprovante, parcial/integral, estorno, cancelamento e substituição; verificar que saldo e evidências permanecem protegidos. Testar pagamento × estorno, reabertura × movimentação, nova conciliação e histórico.
4. Piso: 13ª/AFC, NE multicompetência, gravação de documentos, reconferência, assinaturas, pagamento e anulação. PVH: cadeia de subempenho, blur, matriz, encaminhamento, programação, pagamento e encerramento. CACON/dashboard: verificar regressões relevantes.
5. Perfis: observar controles e testar chamadas diretas por perfil, identificadores cruzados e negações de escrita. Confirmar regra administrativa por referência real, não por suposição de autoridade do admin técnico.
6. Central operacional: comparar indicadores, filtros, exportação, estados vazios, mensagens de erro, histórico paginado e navegação. Inspecionar Network antes e depois de abrir/recarregar páginas: diferenciar leitura RPC POST de mutação; confrontar baseline e trilha de auditoria.
7. Desempenho: mesmo conjunto de dados, navegador, dispositivo, conexão e cache; separar cold/warm, registrar pelo menos 20 amostras por rota/versão, requisições essenciais, bytes, tempo de interação, p50/p95 e abertura de seção secundária. Se baseline comparável indisponível, registrar medição atual sem afirmar ganho de 40%.

## Leituras de produção (operador autorizado)

Sem DDL/DML, sem testes sintéticos, sem rodar scripts de implantação novamente. Usar os scripts versionados em `scripts/` antes e após publicação autorizada:
- `emendas-fase-o0-baseline-ampliado-readonly.sql`: repetir fotografia de 40 livros no mesmo ambiente; comparar fingerprints por tabela e totais com corte anterior; mudanças legítimas devem ser justificadas.
- `emendas-fase-h2-seguranca-readonly.sql` e `emendas-fase-h3-pos-implantacao-readonly.sql`: auditoria estática e inconsistências. H2 tem escopo legado e heurísticas; verificar achados, não tratar toda divergência como defeito.
- Pós-flights I, K1b/K4, L1/L2/L2b/L3a/L3b/L4 e N: verificar contratos instalados; não são comprovação de RLS dinâmica. Conservar o retorno completo em arquivo institucional restrito, sem anexar ao GitHub.

## Gate de encerramento

- O.01: matriz e evidências consolidadas, casos pendentes explícitos.
- O.02: CI completo (aplicação + I + K/L + N) aprovado no commit candidato e pós-merge.
- O.03: reconciliar contratos, migrations e tipos com ambiente efetivo; não reaplicar migrations históricas por contagem.
- O.04: aceite técnico, permissões e integridade comprovados.
- O.05: aceite ACP com usuários representativos.
- O.06: backup em custódia autorizada, restauração comprovada, versão compatível de rollback e responsáveis designados. Não desfazer atos financeiros novos; corrigir para frente se rollback for incompatível.
- O.07: publicar somente após autorização expressa; verificar versão publicada (sincronização do editor não é publicação).
- O.08: pós-publicação somente leitura, reconciliar alterações legítimas.
- O.09: observar trabalho real, sem simulações produtivas.

Bloqueios herdados: restauração integral não comprovada, ambiente isolado completo não comprovado, reconciliação material das migrations pendente, benchmarks comparáveis ausentes, competências administrativas e aceite funcional ainda não confirmados. Não reclassificar O0 ou I–N como homologados com base apenas no CI. Encerrar desenvolvimento funcional; registrar homologação como em execução enquanto houver bloqueios. Não há SQL de instalação O.
