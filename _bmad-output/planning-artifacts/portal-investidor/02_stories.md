# Backlog BMAD: Portal do Investidor (Flutter)

- `[DONE]` **STORY-1.1 (Core Dart & Rules):** Criar `domain/investidor_models.dart`, `data/investidor_repository.dart`, `application/investidor_providers.dart` em `app/lib/src/features/investidor/` e mesclar rules de `01-spec.md` em `firestore.rules` e `storage.rules`.
- `[DONE]` **STORY-1.2 (Auth & GoRouter Guard):** Criar `investidor_cadastro_screen.dart` e `investidor_aguardando_screen.dart`, registrando rotas no `GoRouter` com guard bloqueando investidores com `status_aprovacao != 'aprovado'`.
- `[DONE]` **STORY-1.3 (Perfil & Dados Bancários):** Criar `investidor_perfil_screen.dart` (CRUD `dados_bancarios` + atualização de senha via Firebase Auth).
- `[DONE]` **STORY-2.1 (Admin KPIs):** Criar `admin_investidores_screen.dart` com cards KPI (Total Captado, A Pagar, Ativos, Docs em Análise laranja, Aportes <= 30d) e tabela da carteira.
- `[DONE]` **STORY-2.2 (Admin Aportes):** Criar `novo_aporte_dialog.dart` para aprovar investidor e vincular `aporte` a um `lote_id` existente no SIGO com cálculo automático de lucro e vencimento + upload do PDF do contrato.
- `[DONE]` **STORY-2.3 (Admin Marcos & Prazos):** Adicionar ação de renovar/liquidar aporte e formulário para publicar eventos em `marcos_lote`.
- `[DONE]` **STORY-3.1 (Investidor Dashboard):** Criar `investidor_dashboard_screen.dart` e `aporte_countdown_card.dart` com resumo financeiro, lista de imóveis vinculados e contador regressivo até `data_vencimento`.
- `[DONE]` **STORY-3.2 (Investidor Obra):** Criar `investidor_lote_detalhe_screen.dart` lendo progresso físico/etapas da coleção `lotes` + timeline `marcos_lote`.
- `[DONE]` **STORY-4.1 (Investidor Documentos):** Criar `investidor_documentos_screen.dart` (upload Storage de CNH/CPF/Certidão, status/motivo rejeição e download/visualização de contrato).
- `[DONE]` **STORY-4.2 (Admin Auditoria Docs):** Criar `auditoria_doc_drawer.dart` para visualizar documentos `em_analise` e aprovar ou rejeitar com motivo.