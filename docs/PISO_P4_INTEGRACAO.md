# P4 — integração de execução AFC (candidata, NÃO IMPLANTAR)
Uma única entrega P4. A cobertura autorizada pela ACO limita a execução por instituição sem reescrever apuração, homologação ou empenho histórico. A cobertura parcial não permite encerramento nem anulação definitiva. A reserva permanece protegida, inclusive durante reconferência.
O SQL candidato é restrito ao banco sintético `piso_p1b_fixture`. A interface depende do retorno explícito do banco e não autoriza execução quando a RPC estiver ausente. O pré-flight compara contratos históricos, mas não substitui conferência do catálogo produtivo.
## Homologação obrigatória antes de liberar
- Suite de aplicação e PostgreSQL sintético; a fixture reproduz funções selecionadas, não o schema produtivo completo.
- Verificar catálogo, permissões, triggers de dependências e NE compartilhada e concorrência com P3 no ambiente real.
- Implementar e validar reconciliação do extrato após pagamento, baixa de reserva e liberação formal de saldo residual, sem dupla disponibilidade.
- Validar cobertura complementar após execução parcial, retificação federal e atos documentais em ambiente de homologação.
- Conferir UI, relatórios e notificações; nenhuma migração produtiva antes dos critérios.

## Validação complementar e proteção dos comprovantes
A reautorização representa o teto **acumulado**, não uma parcela adicional. Por exemplo: 8.000 pagos + autorização acumulada de 10.099,68 = 2.099,68 ainda a pagar. A reserva continua integral enquanto o extrato não for conciliado. O diagnóstico não é baixa nem confirmação bancária. A estrutura antiga possui somente um registro de pagamento/documento por NE e uma notificação por instituição; portanto reutilizar o comprovante anterior para incrementar pagamento é bloqueado. Complementação na mesma NE exige eventos de pagamento e de comunicação independentes, com documentos e histórico próprios. Não emitir uma nova NE artificialmente para contornar o modelo.

## Livro de eventos de pagamento
A competência excepcional passa a ter eventos por cadeia de subempenho. Cada programação, pagamento e comunicação possui documento SEI próprio e autoria/data do servidor. Não se admite reuso de comprovante na mesma NE nem escrita direta do agregado. A competência regular permanece no fluxo legado. Eventos com programação congelam a cadeia utilizada; nova cadeia pode ser registrada na mesma NE. Não há estorno, cancelamento de programação ou importação automática de pagamentos históricos nesta candidata. A matriz atual não exige assinatura nos dois documentos de pagamento (consulta produtiva retornou zero linhas); se passar a exigir, novas operações são bloqueadas até integração. A reserva continua integral e o extrato não é atualizado. A liberação financeira após conciliação ainda não está pronta.
