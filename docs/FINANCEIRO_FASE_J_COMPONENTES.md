# PACTO — Fase J: componentes financeiros compartilhados
Base 3c3a77f, PR da Fase I #94 integrado; SQL I confirmado pelo operador em 01/12/2026, 12h18 (saldo zero, 4 gatilhos, livros preservados). Aceite visual I ainda não demonstrado.

## Escopo
- [x] Inventariar interfaces e identificar limites de compartilhamento.
- [x] Extrair componentes controlados de campos SEI, status, cabeçalhos de etapa, matriz, linhas de requisito, assinatura conferida e seção de pagamento.
- [x] Emendas, PVH e Piso usam as primitivas; o BlocoAssinaturas só adota a apresentação financeira quando o DocumentoCard do Piso opta explicitamente.
- [x] PVH continua referência para a sequência documental.
- [x] Manter mutations, queries, RPCs, validações, permissões e regras existentes nos componentes de módulo, sem criar um segundo conjunto de regras nem substituir o BlocoAssinaturas.
- [x] Testes de renderização e contratos, além da suíte anterior.
- [ ] CI do PR e pós-merge; publicação e aceite visual.
- [ ] Fase K: política institucional versionada e exceções (não implementada aqui).
- [ ] Fase L: recuperação documental e vínculo do valor efetivo da anulação.
- [ ] Fase O: restauração do backup, permissões e homologação completa.

## Contratos preservados
Piso: autosave ao sair do campo, matriz de slots existente, fluxo de encaminhamento próprio.
PVH: fila de autosave, confirmação de encaminhamento depois de persistir, retirada de assinatura com histórico.
Emendas: registro explícito de evidência SEI, data real, matriz vinculada ao documento, conclusão por RPC; preservação das regras da Fase I.
Pagamentos: PVH mantém formulário de parcela e Emendas mantém eventos imutáveis e ações de exceção. Só as seções visuais são comuns.
Não há alteração de banco, migration, pacote ou conexão.
As telas fora desses fluxos e a unificação de contratos de dados mais amplos ficam fora desta entrega: não introduzir adaptadores redundantes quando os controladores existentes cumprem esse papel.

## Aceite operacional
Abrir uma competência de cada módulo, conferir documento, matriz e pagamento sem gravar dados fictícios em produção. Verificar campos existentes, estado bloqueado, ações disponíveis e dados de leitura. Realizar gravações somente com atos reais autorizados. A validação automatizada não substitui esse aceite.
