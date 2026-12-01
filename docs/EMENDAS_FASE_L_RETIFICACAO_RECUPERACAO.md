# Fase L — Retificação e recuperação
## Entrega L1: correção do link do mesmo documento
Base K4. A estrutura documental D2 é imutável e D3 projeta status, assinatura e encaminhamento. K4 fixa politica_id; K1b distingue rascunho e formalização. Em E2 já existem emenda_pag_retificar, emenda_pag_programar, emenda_pag_ajustar e emenda_pag_conciliar. F3 bloqueia movimentos quando existe qualquer conciliação da NE, e preserva conciliações; não remover esses bloqueios.
## Matriz de impacto e decisão conservadora
| Operação | Impacto e dependências | Entrega |
|---|---|---|
| Link incorreto do mesmo documento | Correção não financeira, número/data idênticos, ateste explícito; projeção do link vigente | L1 |
| Substituição de documento, data ou número | Reconferir evidência, assinaturas e envio; não usar L1 | Pendente |
| Signatário ou encaminhamento incorreto | Revisão da evidência e requisitos dependentes | Pendente |
| Rascunho sem documento | Cancelamento já existente; compromisso liberado pelas regras vigentes | Reutilizar |
| Cancelamento formal ou alteração de valor | Validar programação, pagamento líquido, saldo/reserva, ato real | Pendente |
| Estorno, devolução, reprogramação, retificação de pagamento | Usar livro E2; sem duplicar | Existente, integração a verificar |
| NE conciliada | Nova vigência por eventos e snapshots, revisão de todas as travas F3 e views F1; não apagar conciliação | Pendente |
## Segurança e procedimento L1
Piloto conservador: admin registra diretamente uma correção estritamente cadastral após conferir o mesmo documento no SEI; ACP/ACO consultam histórico. Decisão técnica de menor privilégio, sujeita a validação institucional. Não há presunção de aprovação para cancelamento, reabertura ou alteração financeira. NE conciliada/cancelada bloqueada. Lock da emenda, versão esperada, chave idempotente e RLS; livro append-only, nenhuma alteração de documento original. A view D3 conserva todas as colunas e só projeta link vigente. As evidências de assinaturas e envio conservam seus próprios links originais; correções destes são outro procedimento.
SQL manual após K4: scripts/emendas-fase-l1-retificacao-link.sql; postflight read-only: scripts/emendas-fase-l1-pos-implantacao-readonly.sql. Nenhum DML na instalação. Antes do SQL, interface indica indisponibilidade. Após SQL, abrir documento formalizado → Retificação documental; conferir número/data, link e motivo; marcar ateste e confirmar. Não usar para documento substituto.
## Aceite
Executar CI da aplicação e cenário PostgreSQL sintético (D1-D3 + K1b/K4 + L1). Teste real de produção apenas em documento legítimo, com autorização; não criar ato fictício. L1 não encerra toda a Fase L. Restauração isolada O0 ainda pendente; manter cancelamento formal, valores e reabertura bloqueados até suas próprias entregas e testes.

## L2a — substituição e reconferência antes da conclusão
L1 implantada conforme retorno do operador: RLS ativa, RPC autenticada, sem acesso anônimo, sem escrita direta, nenhuma divergência. L2a preserva todas as linhas documentais e evidências originais, cria revisão imutável com referência administrativa SEI, snapshot e novo documento com ID próprio, matriz e valor originais. A view operacional projeta apenas a versão vigente; o histórico guarda versões anteriores. Assinaturas e encaminhamento não são copiados. RPCs antigas rejeitam evidência substituída; conclusão explícita por ID vigente e confirmação K3 mantêm atomicidade. Somente admin inicia revisão; admin/ACP reconferem pelas regras existentes. A revisão também pode repetir número/data/link quando a conferência estiver errada. Escopo limitado a subetapa ainda não concluída e NE aberta; etapas concluídas ou com dependências posteriores permanecem bloqueadas para entrega específica L2b. Nenhuma mudança de saldo, pagamentos ou anulações. SQL manual: scripts/emendas-fase-l2-revisao-documental.sql; postflight: scripts/emendas-fase-l2-pos-implantacao-readonly.sql. CI sintético não substitui homologação real nem restauração de backup.
