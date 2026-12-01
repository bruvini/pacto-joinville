# Fase K — Governança das assinaturas e padronização operacional
## K1a — primeira entrega incremental
Base Fase J 7889b53. Preferência do operador: salvar ao sair do campo, usar a matriz existente, encaminhamento Emendas conforme PVH, saldo preservado.
- PVH: remover temporizador da cadeia de subempenho; salvar por blur, troca de etapa e fechamento. Calcular diferença dentro da fila, mostrar falha e permitir nova tentativa. Estados de avanço usam valores persistidos.
- Campos SEI compartilhados: não disparar blur ao mover foco dentro do próprio seletor de link.
- Piso já salva por blur; revisar fila e hidratação em K1b.
- Emendas tem documentos imutáveis: K1b requer rascunho persistente separado e RPC de formalização explícita. Não chamar a RPC imutável por blur.
- K2/K4: reaproveitar cadastro de signatários, matriz existente e histórico, homologar política institucional com referência SEI e preservar exceções por emenda. A aprovação administrativa não está presumida.
- K3: manter evidência real de envio, investigar RPC transacional que reúna confirmação e conclusão. Não inventar evidência nem remover a conferência.
Nenhuma alteração SQL nesta entrega. Não modifica saldo, assinatura, pagamento, encaminhamento ou registros históricos. A Fase K permanece em execução; aceite operacional e testes reais de banco continuam pendentes.

## K1b — rascunhos e K3 — confirmação transacional
Script manual aditivo em scripts/emendas-fase-k1b-rascunhos-e-envio.sql. Preflight de contratos D2/B2 verificados no banco. Rascunho persistente por subempenho/subetapa, revisão otimista, grants somente leitura e RPC de gravação autorizada. A formalização usa o snapshot persistido e a RPC anterior. Sem DML na implantação. UI conserva fluxo anterior se tabela nova ausente; falhas de leitura não são tratadas como ausência. Envio de Emendas usa confirmação no padrão PVH; com a RPC nova, confirma evidência e conclui a etapa 2 atomicamente. Reutilização da evidência do documento exige escolha explícita; evidência distinta continua disponível. Antes do SQL, permanece a transição anterior. Não executar em produção até aprovação do CI SQL e revisão dos contratos.

## K2 — matriz existente e catálogo compartilhado
O BlocoAssinaturas usado pelo Piso e os controladores PVH/Emendas passam a compartilhar seletores de signatário e nome manual. Selecionar/digitar não registra assinatura: ação Conferir assinatura usa a persistência original. O histórico usa um único hook, incluindo nomes realmente registrados em Emendas, com overrides existentes. O cadastro assinaturas_config e slots por módulo permanecem os mesmos. Consumidores não financeiros do BlocoAssinaturas mantêm seu fluxo anterior. Não há SQL nesta entrega.
## K4 — política institucional de Emendas
- Instalação manual aditiva, após K1b, sem aprovação automática e sem atualizar livros financeiros.
- Matriz de Assinaturas SEI em Configurações: admin homologa versão por referência SEI e justificativa real. A política usa os mesmos grupos vigentes.
- Matrizes locais preexistentes são preservadas como regras específicas. Novos documentos sem exceção recebem a versão institucional vigente, por snapshot local. Documento anterior mantém politica_id e evidência originais.
- O piloto versiona a política de subempenhos de Emendas; não migra retroativamente as políticas do Piso/PVH. A revisão geral dessas regras permanece pendente.
- SQL: scripts/emendas-fase-k4-politica-institucional.sql e scripts/emendas-fase-k4-pos-implantacao-readonly.sql. Fixture isolada cobre papéis, ausência de aprovação, versões e imutabilidade.
