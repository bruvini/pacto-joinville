# Emendas — Fase I: simplificação operacional
Base a9e9df3. Restrição O0: backup exportado e inspecionado, restauração não testada e ambiente separado indisponível. Desenvolvimento convencional aprovado pelo operador, implantação sujeita à conferência. Não reaplicar migrations históricas.

## Contrato financeiro
Por NE e competência: C = soma dos valores solicitados vigentes ou efetivamente confirmados; R = reserva ativa (zero se inexistente). Proteção global = soma de max(R,C) por competência, sem duplicar. Legado preservado e mistura bloqueada pelas regras existentes. Saldo livre = NE líquida menos proteção; com reserva ativa o máximo adicional é R-C, sem reserva é o saldo global livre. Não há rateio ou criação automática de reserva. Preservadas as RPCs, assinaturas, cancelamento de rascunho, anulações, histórico e regras de fechamento.

## Implantação
1. Confirmar backup recente e janela sem operações. Reexecutar O0 ampliado antes e após para comparar fingerprints dos livros (contratos mudarão intencionalmente). Arquivar em ambiente restrito.
2. Aplicar exclusivamente [SQL Fase I](../scripts/emendas-fase-i-saldo-facultativo.sql) no banco PACTO. É script manual transacional fora da pasta de migrations, pois o histórico formal diverge e a CLI não está disponível. O preflight verifica hashes exatos dos corpos C2/B2 e views F1 lidos no banco de produção, locks e invariantes. Não reaplicar se abortar; investigar.
3. [Pós-implantação](../scripts/emendas-fase-i-pos-implantacao-readonly.sql): marcador verdadeiro, sem saldo negativo, sem excesso de reserva e triggers ativos. Comparar saldos e fingerprints dos livros com o pré-flight. Não criar dados fictícios em produção.
4. Frontend usa o marcador fase_i_ativa devolvido por SELECT * da view. Sem ele não abre novas solicitações sem reserva. Publicar pelo Lovable só após verificação SQL e CI.
5. Revisão para anulação: mostra reservas não utilizadas por competência e abre o painel de revisão. Ajustar ao compromisso ou cancelar sem compromisso com justificativa pelas RPCs existentes; revalidação transacional antes de anular. Não anular automaticamente. Confirmar no Aviso de Movimento o valor real. Não iniciar novos atos durante uma anulação já encaminhada; a vinculação explícita do valor do Aviso será tratada na Fase L.
6. Homologar com casos sintéticos em ambiente isolado quando disponível; até lá, teste de interface de leitura em produção e registros reais autorizados apenas. CI de frontend e testes de modelo não demonstram execução de triggers ou concorrência real. Não marcar homologação integral.

## Critérios
- Sem reserva, nova solicitação por saldo global; com reserva, teto específico preservado.
- Reserva de outra competência protegida; valores vigentes não alterados; múltiplas NEs independentes.
- Excesso, competência fechada, legado e NE conciliada bloqueados.
- Revisão explícita das reservas antes da anulação; fluxo documental inalterado.
- Preservar Piso/PVH; nenhuma alteração em suas tabelas ou regras.
- O0 ambiente isolado, restauração e reconciliação completa seguem pendentes.
