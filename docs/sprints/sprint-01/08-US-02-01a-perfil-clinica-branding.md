# `US-02-01a` — Cadastro Institucional da Clínica, Validação por `CountryPack` e Branding (Upload em 2 Fases)

- **Fatia:** `US-02-01a` (História-mãe: `US-02-01` | Épico: `EP-02` | Sprint 1 — Ordem `08/09`)
- **Branch sugerida:** `feat/us-02-01a-perfil-clinica-branding`
- **Commit base:** `feat(clinic): add clinic institutional profile, CountryPack validation and logo branding upload (US-02-01)`
- **Módulos:** `MOD-CORE`, `MOD-LOC-BR`
- **Rastreabilidade:** `RF-CLI-001`, `RF-CLI-002`, `RF-CLI-003`, `RF-CLI-004`, `RN-CLI-001`, `RN-CLI-002`, `RN-CLI-003`, `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RN-LOC-001`, `RN-LOC-004`, `RN-LOC-005`, `RF-MOD-004`, `RN-MOD-004`, `RN-MOD-005`, `RN-MOD-006`, `RN-PER-003`, `RN-AUD-001`, `RNF-SEG-001`, `RNF-SEG-002`, `RNF-USA-003`, `RNF-ARQ-001`, `ADR-0002`, `ADR-0003`, `ADR-0004`, `ADR-0005`, `ADR-0006`, `ADR-0007`, `ADR-0008`
- **Pré-requisitos assumidos:** `02-US-01-06a` (`CountryPack` + `MOD-LOC-BR` base), `03-US-01-01a` (schema `clinic_profiles` + `tenants.storage_used_bytes` + RLS), `04-US-02-04a` (auth/RBAC/gates), `05-US-01-02a` (engine de entitlements e cota `PLAN_LIMIT_EXCEEDED`), `06-US-01-03a` (shell Flutter modular + Dio/Riverpod) e `07-US-01-06b` (alternância regional, `localization.ValidateDocumentOnChange` e `localizationProvider`).
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [Fatia 02 — Motor Núcleo de Localização (`02-US-01-06a`)](02-US-01-06a-country-pack-nucleo.md)
  - [Backlog MVP — Núcleo e Clínica (`US-02-01`)](../../mvp/02-backlog-mvp-nucleo-e-clinica.md)
  - [Especificação Funcional — Núcleo, Clínica, Usuários e Auditoria](../../especificacao-funcional/02-nucleo-clinica-usuarios-auditoria.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [Modelagem de Dados do MVP](../../arquitetura/modelo-de-dados-mvp.md)
  - [Guia e Template de Módulos de Localização](../../arquitetura/guia-modulos-localizacao.md)
  - [Ambiente de Desenvolvimento Local](../../arquitetura/ambiente-desenvolvimento-local.md)
  - [ADR-0005 — Cloud Storage (Signed URLs) e PDFs Server-Side](../../adr/0005-storage-gcs-signed-urls-e-pdfs-server-side.md)
  - [ADR-0006 — Frontend Flutter Web Modular](../../adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md)
  - [ADR-0007 — Estratégia de Testes Automatizados e ATDD](../../adr/0007-estrategia-testes-tdd-e-isolamento.md)
  - [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização](../../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)
  - [AGENTS.md — Frontend Flutter](../../../apps/manager/AGENTS.md)

### Recorte Exato do PR
- **Entra nesta fatia:**
  - **Backend Go (`services/api/internal/platform/storage/`, `services/api/internal/modules/core/` + `docs/api/openapi.yaml` — zero novas migrations, reutilizando `clinic_profiles.logo_size_bytes` e `logo_mono_size_bytes` entregues na `03-US-01-01a`):**
    - **Expansão de `internal/platform/storage.Client` e `storage/local`:** amplia `services/api/internal/platform/storage/storage.go` (atualmente apenas `PresignUpload` sem `RequiredHeaders`) adicionando `RequiredHeaders map[string]string` em `SignedURL` e os métodos `PresignDownload`, `Stat`, `Get`, `Put` e `Delete`, implementando todos os métodos em `services/api/internal/platform/storage/local/` (validando `Content-Type` e `x-goog-content-length-range` no `/upload` contra os parâmetros assinados) e expondo a rota dev-only `/dev/storage/download` diretamente no `chi` (fora do Huma v2 / OpenAPI) com validação HMAC-SHA256, TTL, bloqueio de *path traversal*, `404` para objetos ausentes, cabeçalho `X-Content-Type-Options: nosniff` e `Content-Type` seguro (assinado na URL ou detectado via `http.DetectContentType` restrito à allowlist). Fora de `APP_ENV=local` (antes da `US-01-05b` que entregará o adaptador GCS), `StorageClient == nil` deve falhar fechado (`501`/`503`) em chamadas de logo sem quebrar o registro de rotas em `cmd/openapi-gen`.
    - `GET /api/v1/clinic/profile` (`core:clinic:view`): retorna o perfil institucional da unidade ativa (`X-Unit-Id` validado contra `user_units`, default = unidade padrão) contendo `entity_type` (`INDIVIDUAL` | `ORGANIZATION`, lido de `tenants.entity_type`), `legal_name`, `trade_name`, `tax_id_type`, `tax_id_normalized`, `tax_id_formatted`, `health_facility_reg`, `sanitary_license_num`, `sanitary_license_expires_at`, `technical_director_user_id`, array enxuto `eligible_technical_directors` (`user_id`, `full_name`, `license_formatted` — consultado em `users` + `dentist_profiles` ativos do tenant sob RLS, alimentando o seletor da UI sem depender de `GET /api/v1/users` da Sprint 2), indicador `clinical_docs_ready` (`RN-CLI-003`, avaliado dinamicamente contra usuário `ACTIVE` + licença profissional válida sob o `CountryPack` atual), `address`, `country_metadata`, `contacts` (telefone e WhatsApp em formato livre, e-mail, website, redes sociais), `primary_color`, `footer_text`, Signed URLs temporárias (5–15 min, geradas via `storage.Client.PresignDownload`) `logo_url` e `logo_mono_url`, `version` no JSON e header `ETag: "v<int>"`.
    - `PUT /api/v1/clinic/profile` (`core:clinic:edit`): exige concorrência otimista (`If-Match: "v<int>"` sobre `clinic_profiles.version` → `412 CONCURRENT_MODIFICATION`), resolve o `CountryPack` efetivo via `localization.Registry.Resolve(coalesce(unit, tenant), enabledModules)`, valida formato de `primary_color` (`#RRGGBB`) e persiste telefones/WhatsApp em formato livre (sem obrigatoriedade de `E.164`), valida e normaliza `tax_id` (conforme `entity_type`), `address` e `country_metadata` (`MOD-LOC-BR`: CPF/CNPJ, CEP/UF e chaves `cnes`, `cro_cl`, `municipal_reg`, `state_reg`, `tax_regime`, `ibge_city_code`; `GENERIC`: validação estrutural neutra), aplica preservação pós-troca regional (`RN-LOC-004` — não bloqueia edição de outros campos quando o documento, o endereço **ou `country_metadata`** legado não foi alterado), valida `technical_director_user_id` contra usuário `ACTIVE` e dentista com licença válida no mesmo tenant (`RN-CLI-003`), persiste atomicamente `clinic_profiles` e (quando alterado) `tenants.entity_type` + incremento de `tenants.version` dentro da mesma `WithTenantTx`, grava trilha *append-only* em `audit_logs` (`before_state_json`/`after_state_json`) e mantém documentos históricos intactos (`RN-CLI-001`).
    - **Upload seguro em 2 fases de logomarca (`PNG`/`JPEG` até `2 MiB`, sem `SVG` — `ADR-0005`, `RF-CLI-003`, `RN-MOD-005`):**
      - `POST /api/v1/clinic/logo/upload-url` (`core:clinic:edit`): valida `variant` (`PRIMARY` | `MONOCHROME`), `content_type` (`image/png` | `image/jpeg` — rejeitando `image/svg+xml` e demais MIMEs com `422 VALIDATION_ERROR`), tamanho máximo (`2 MiB`) e cota `max_storage_bytes` (`403 PLAN_LIMIT_EXCEEDED` considerando delta líquido contra `logo_size_bytes`/`logo_mono_size_bytes` via `entitlements.EvaluateStorageQuota`, preservando *grandfathering* quando `delta <= 0`), emitindo Signed URL V4 temporária para `staging/{tenant_id}/{upload_id}` acompanhada de **`required_headers`** (`Content-Type` e `x-goog-content-length-range`) via `internal/platform/storage.Client.PresignUpload` (GCS em produção / `storage/local` HMAC em `APP_ENV=local`).
      - `POST /api/v1/clinic/logo/confirm` (`core:clinic:edit` + `If-Match`, recebendo `upload_id` em formato `uuid` contra *path traversal* **e** `variant` `PRIMARY` | `MONOCHROME` no DTO Huma v2): verifica existência e tamanho real `<= 2 MiB` em `staging/{tenant_id}/{upload_id}` via `Stat` e leitura limitada por `io.LimitReader(..., 2 MiB + 1)` antes de carregar bytes em memória (rejeitando `> 2 MiB` com `422 VALIDATION_ERROR` e limpando `staging/`), valida *magic bytes*/MIME real (`image/png` ou `image/jpeg`), checa dimensões máximas contra *image bombs* via **`image.DecodeConfig` antes de `image.Decode`** (teto explícito determinístico: **`width <= 4096 && height <= 4096`**) e integridade de decodificação usando apenas a stdlib Go (`image/png`, `image/jpeg` — **zero nova dependência em `services/api/go.mod`**), abre `WithTenantTx` travando `tenants` e `clinic_profiles` com **`SELECT ... FOR UPDATE`** para validar `If-Match`/versão e revalidar atomicamente a cota `max_storage_bytes` pelo delta líquido chamando **`entitlements.EvaluateStorageQuota` diretamente na mesma transação** (não usar `PostgresLimitChecker.CheckStorage`, que abre transação própria sem `FOR UPDATE`; respeitando *grandfathering* quando `delta <= 0`), promove o ativo via `Put` para `tenants/{tenant_id}/branding/...`, atualiza `clinic_profiles.logo_gcs_path` + `logo_size_bytes` (ou `logo_mono_gcs_path` + `logo_mono_size_bytes`) + `version` e `tenants.storage_used_bytes` pelo delta líquido (`GREATEST(0, storage_used_bytes + delta)`), grava auditoria e somente após commit remove o objeto em `staging/` e o ativo anterior substituído via `Delete`, devolvendo Signed URL temporária via `PresignDownload` + novo `ETag`. Todas as rotas `/api/v1/clinic/*` desta fatia devem ser registradas incondicionalmente em `platformhttp.NewServer` (tolerando dependências `nil` quando `cmd/openapi-gen` invoca `ServerOptions{}`).
    - Regeneração do contrato `docs/api/openapi.yaml` via `cmd/openapi-gen` e do cliente Dart em `apps/manager/lib/generated/` via `swagger_parser`.
  - **Frontend Flutter (`apps/manager/lib/features/clinic/` + `apps/manager/pubspec.yaml`):**
    - **Dependência justificada (`AGENTS.md §5`, `ADR-0006`):** adição explícita do plugin oficial **`file_selector`** em `apps/manager/pubspec.yaml` para seleção portável de arquivos (`PNG`/`JPEG`) operando exclusivamente sobre **`XFile`** (`readAsBytes()` / `openRead()`, **proibido** usar `File(path)` de `dart:io`), enviando bytes/stream diretamente para a Signed URL através de uma **instância `Dio` limpa sem interceptor de autenticação** (nunca enviar `Authorization: Bearer` nem `X-Session-Id` para o GCS; enviar apenas `required_headers`), com validação de tipo/tamanho no cliente (UX) e no servidor (segurança). **Nenhuma** dependência de SVG (`flutter_svg`) é adicionada.
    - Tela *Configurações → Dados da Clínica e Identidade Visual* orientada por `ClientLocalizationMetadata` (via `localizationProvider`/`sessionBootstrapProvider`), alternando dinamicamente rótulos, máscaras e campos extras entre `INDIVIDUAL` vs. `ORGANIZATION` e `MOD-LOC-BR` vs. `GENERIC` sem nenhum hardcode de país (`ADR-0008`, `RNF-USA-003`), utilizando os **pickers nativos do Material** (`showDatePicker`) para campos de data (ex.: validade do alvará sanitário).
    - Pré-visualização (`Image.network`) e upload em 2 fases da logomarca principal (`PNG`/`JPEG` até `2 MiB`) e monocromática (P&B), seletor de cor primária institucional (`#RRGGBB`), campo de texto de rodapé institucional e seletor/indicador do Responsável Técnico.
    - Respeito visual a RBAC (`core:clinic:view` vs. `core:clinic:edit`), modo `READ_ONLY` (`RN-MOD-004`) e tratamento de erros RFC 9457 (`412 CONCURRENT_MODIFICATION`, `403 PLAN_LIMIT_EXCEEDED`, `422 INVALID_COUNTRY_DOCUMENT`).
- **Não entra nesta fatia:**
  - Novas tabelas ou migrations PostgreSQL (reutiliza integralmente `clinic_profiles.logo_size_bytes` e `logo_mono_size_bytes` consolidados em `00002_core_multi_tenant_foundation.sql` na `03-US-01-01a`).
  - Suporte a arquivos `SVG` e rasterização server-side (descontinuado no MVP / eventual release futura via `resvg` CLI conforme `ADR-0005`).
  - `PostalLookupProvider` e endpoint `GET /api/v1/localization/postal-lookup` (preenchimento automático de endereço via CEP + código IBGE no `MOD-LOC-BR`, `US-02-01` CA 3 / `RF-CLI-004` — diferidos formalmente para `US-02-01b` na Sprint 3 conforme entrega faseada ISP de `02-US-01-06a` e `ADR-0008`).
  - Recorte (*crop*) interativo e redimensionamento automático de logomarca (`US-02-01` CA 2 / `RF-CLI-003` — diferidos formalmente para `US-02-01b` na Sprint 3; nesta fatia entram upload em 2 fases `PNG`/`JPEG` até `2 MiB`, pré-visualização, validação de *magic bytes*/decodificação/dimensões/tamanho e cota de storage).
  - `MetadataSchemaValidator` (validação de `dentist_profiles.country_metadata_json` — entra na Sprint 2 em `US-02-03`, estendido depois a `EP-05`/`EP-08`; `clinic_profiles.country_metadata_json` já é validado nesta fatia via `CountryPack.ValidateClinicMetadata`).
  - Jornada de funcionamento, feriados, salas/cadeiras e timeout de inatividade configurável (`US-02-02` — Sprint 2).
  - CRUD completo de usuários/dentistas e convites (`US-02-03` — Sprint 2).
  - Geração real de PDFs clínicos/recibos consumindo o branding (`EP-07` — Sprints 6–7).

---

## 1. Objetivo

Permitir que o Administrador da Clínica cadastre e atualize os dados institucionais, registros sanitários/profissionais, endereço postal internacional, contatos e identidade visual (logomarca principal/monocromática, cor primária e rodapé) de consultórios individuais (`INDIVIDUAL`) ou organizações (`ORGANIZATION`), com validação 100% delegada ao `CountryPack` ativo (`MOD-LOC-BR` ou `GENERIC`), upload seguro em 2 fases via Signed URLs respeitando a cota de armazenamento e interface Flutter dinâmica sem hardcode de país.

---

## 2. Regras de Negócio e Invariantes

- **Núcleo agnóstico de país e delegação estrita ao `CountryPack` (`RF-CLI-001`, `RF-CLI-004`, `RF-LOC-001`, `RF-LOC-002`, `RN-LOC-001`, `ADR-0008`):** o módulo `core` **nunca** importa `internal/modules/loc/...` nem hardcoda regras de CPF, CNPJ, CRO, CEP ou chaves brasileiras; resolve sempre o pacote efetivo por `localization.Registry.Resolve(coalesce(unit.CountryCode, tenant.CountryCode), enabledModules)` (`RN-LOC-005`), delegando `ValidateClinicTaxID`, `ValidateAddress`, `ValidateClinicMetadata`, `ValidateProfessionalLicense` e `FormatDocument` ao pack ativo (ou `GENERIC`).
- **Validação fiscal/cadastral proporcional ao `CountryPack` (`RN-CLI-002`):** no `MOD-LOC-BR`, `entity_type = INDIVIDUAL` exige `CPF` e `ORGANIZATION` exige `CNPJ` (módulo 11), `CEP` de 8 dígitos + `UF` oficial e `country_metadata` restrito às chaves declaradas (`cnes`, `cro_cl`, `municipal_reg`, `state_reg`, `tax_regime`, `ibge_city_code`); no `GENERIC`, aplicam-se validações estruturais neutras.
- **Preservação de cadastros antigos após alternância regional (`RN-LOC-004`):** reutilizando `localization.ValidateDocumentOnChange` (entregue na `07-US-01-06b`), se `(entity_type, tax_id_type, tax_id)`, `address` e/ou `country_metadata` não forem modificados em relação ao estado persistido em `clinic_profiles`/`tenants`, o `PUT /api/v1/clinic/profile` **não** bloqueia a atualização de outros campos (como nome fantasia, cor primária ou rodapé) por incompatibilidade do documento, endereço ou metadados legados com o novo `CountryPack` (inclusive na transição `MOD-LOC-BR → GENERIC` preservando `country_metadata_json` anterior); cada bloco só é revalidado quando alterado.
- **Responsável Técnico e prontidão clínica (`RF-CLI-002`, `RN-CLI-003`):** `technical_director_user_id` (quando informado) deve referenciar um usuário `ACTIVE` do **mesmo tenant**, marcado como `is_dentist = true` e com registro profissional válido em `dentist_profiles` segundo o `CountryPack` ativo. Caso esteja ausente (`null`), o cadastro administrativo pode ser salvo, mas a API expõe `clinical_docs_ready = false` para orientar o Administrador e bloquear futuras emissões de documentos clínicos institucionais.
- **Imutabilidade de documentos históricos (`RN-CLI-001`, `ADR-0005`):** alterações em razão social, endereço, rodapé ou logomarca aplicam-se exclusivamente a novos documentos gerados no futuro; documentos clínicos e recibos já emitidos permanecem intactos com seu snapshot original.
- **Upload seguro em 2 fases (`PNG`/`JPEG` até `2 MiB`, sem `SVG`) e cota de storage (`RF-CLI-003`, `ADR-0005`, `RN-MOD-005`, `RNF-SEG-002`):** nenhum binário trafega pelo handler principal nem fica sem verificação. O cliente sobe via Signed URL V4 (usando cliente HTTP sem headers de autenticação da API) para `staging/{tenant_id}/{upload_id}` (`image/png` ou `image/jpeg`, máx. `2 MiB`; `image/svg+xml` é bloqueado; `upload_id` validado como `uuid`); na confirmação (que recebe `upload_id` + `variant`), o backend lê o objeto de `staging/` sob `Stat` + `io.LimitReader(..., 2 MiB + 1)`, valida tamanho real, *magic bytes*/MIME real, dimensões máximas contra *image bombs* (`width <= 4096 && height <= 4096` via `image.DecodeConfig` **antes** de `image.Decode`) e integridade de decodificação (`image/png`/`image/jpeg` da stdlib Go), trava `tenants` + `clinic_profiles` com `FOR UPDATE` dentro de `WithTenantTx`, aplica a cota `tenants.plan_limits_json.max_storage_bytes` via `entitlements.EvaluateStorageQuota` (`403 PLAN_LIMIT_EXCEEDED`, respeitando *grandfathering* quando `delta <= 0`), promove o objeto para `tenants/{tenant_id}/branding/...`, persiste `logo_size_bytes`/`logo_mono_size_bytes` em `clinic_profiles` e ajusta `tenants.storage_used_bytes` atomicamente em `O(1)` pelo delta líquido (descontando ativo anterior substituído, sem jamais negativar o contador).
- **Adaptador `storage/local` dev-only seguro (`ADR-0005`, `ambiente-desenvolvimento-local.md`):** os novos métodos de `storage.Client` (`PresignDownload`, `Stat`, `Get`, `Put`, `Delete`) e a rota `/dev/storage/download` são montados exclusivamente em `APP_ENV=local` direto no `chi` (nunca expostos no Huma v2 nem em `docs/api/openapi.yaml`), exigindo assinatura HMAC-SHA256 válida, TTL vigente e proteção contra *path traversal*.
- **Concorrência otimista (`ETag`/`If-Match`) e auditoria imutável (`RN-AUD-001`, `ADR-0002`, `ADR-0004`):** `GET /api/v1/clinic/profile` expõe `version` e header `ETag: "v<int>"`; `PUT /api/v1/clinic/profile` e `POST /api/v1/clinic/logo/confirm` exigem `If-Match` válido (`412 CONCURRENT_MODIFICATION` em divergência ou ausência) e gravam registro *append-only* em `audit_logs` com `before_state_json`/`after_state_json`.
- **Segurança em camadas, RLS e modo `READ_ONLY` (`RNF-SEG-001`, `RN-MOD-004`, `RN-MOD-006`, `RN-PER-003`, `RF-MOD-004`, `ADR-0003`):** toda query roda em `WithTenantTx` sob RLS `odontobit_app`; `GET /api/v1/clinic/profile` requer `core:clinic:view` e permanece liberado em `READ_ONLY`; mutações (`PUT /api/v1/clinic/profile`, `POST /api/v1/clinic/logo/upload-url`, `POST /api/v1/clinic/logo/confirm`) requerem `core:clinic:edit` e retornam `403 TENANT_READ_ONLY` em `READ_ONLY`.
- **UI Flutter 100% orientada por `ClientLocalizationMetadata`, `.arb`, `file_selector` (`XFile`) e pickers Material nativos (`RF-LOC-003`, `RNF-USA-003`, `ADR-0006`, `ADR-0008`):** nenhum literal de país (`CPF`, `CNPJ`, `CEP`, `CNES`, `CRO-CL`) pode ser hardcoded nos widgets de `lib/features/clinic/`; rótulos, máscaras e campos extras derivam exclusivamente do DTO tipado `localization` e dos arquivos `.arb`; a seleção de arquivos usa exclusivamente `file_selector` com `XFile` (`readAsBytes()`/`openRead()`, sem `File(path)` de `dart:io`) validando tipo (`PNG`/`JPEG`) e tamanho (`<= 2 MiB`) no cliente para UX antes do upload à Signed URL.

---

## 3. Casos de Borda Obrigatórios

1. **Incompatibilidade `entity_type` × `tax_id_type`, dígitos inválidos, CEP inválido e chave desconhecida em `country_metadata` (`MOD-LOC-BR`):** rejeitados com RFC 9457 `422 INVALID_COUNTRY_DOCUMENT` e `reason_code` estruturado → `CA-03`.
2. **Edição de campos secundários após alternância regional com documento, endereço ou `country_metadata` legados (`RN-LOC-004`):** alternar `GENERIC` (`BO`) → `MOD-LOC-BR` (ou `MOD-LOC-BR` → `GENERIC` com `{"cnes":"1234567"}` preservado) e editar apenas `trade_name`/`footer_text` sem tocar nos blocos regionais legados não pode falhar → `CA-04`.
3. **Responsável Técnico inválido, inativo, sem licença ou ausente (`RN-CLI-003`):** usuário não-dentista, sem licença válida ou `INACTIVE` retorna `422 VALIDATION_ERROR`; `null` é aceito com `clinical_docs_ready = false` → `CA-05`.
4. **Concorrência otimista em edição de perfil e confirmação de logo (`If-Match` divergente ou ausente):** retorna `412 CONCURRENT_MODIFICATION` sem alterar banco nem `storage_used_bytes` → `CA-06`, `CA-18`.
5. **Adulteração de arquivo/MIME (*magic bytes* falsos), tentativa de envio de `SVG` e *image bomb* (dimensões excessivas):** arquivo texto renomeado para `.png`, payload `SVG` enviado como `image/svg+xml` ou disfarçado de `.png`/`.jpg`, e imagem com dimensões acima do limite de segurança são rejeitados sem persistir; `PNG` e `JPEG` íntegros são aceitos → `CA-09`.
6. **Upload fora dos limites de MIME (`application/pdf`, `image/svg+xml`), tamanho (`> 2 MiB`) ou `upload_id` inexistente em `staging/`:** rejeitados antes de persistir, sem corromper `storage_used_bytes` → `CA-10`.
7. **Estouro de cota `max_storage_bytes` (`RN-MOD-005`) e substituição de logomarca (delta líquido via `logo_size_bytes`/`logo_mono_size_bytes`):** bloqueia excesso com `403 PLAN_LIMIT_EXCEEDED` (com `limit_key`, `current_usage`, `max_allowed`); substituição de `PRIMARY` e inclusão de `MONOCHROME` atualizam `logo_size_bytes`, `logo_mono_size_bytes` e `tenants.storage_used_bytes` exatamente pelo delta líquido → `CA-11`, `CA-12`.
8. **Preservação de documentos históricos (`RN-CLI-001`) e trilha *append-only* (`RN-AUD-001`):** alterar razão social/endereço/logo audita `before`/`after` e não modifica snapshots de documentos já emitidos → `CA-07`.
9. **Matriz mínima de segurança HTTP (`ADR-0007`):** `401` sem token/`SESSION_REVOKED`, `403 MODULE_DISABLED`, `403 PERMISSION_DENIED` / `PASSWORD_EXPIRED` / `LEGAL_ACCEPTANCE_REQUIRED`, `403 TENANT_READ_ONLY` (com `GET` liberado) / `TENANT_SUSPENDED` e isolamento Tenant A vs. Tenant B (incluindo `X-Unit-Id`, `upload_id` em `staging/` e `technical_director_user_id` de outro tenant) → `CA-13`, `CA-14`, `CA-15`, `CA-16`, `CA-17`.
10. **Renderização dinâmica Flutter (`MOD-LOC-BR` vs. `GENERIC`, `INDIVIDUAL` vs. `ORGANIZATION`), fluxo de upload, tratamento de erros `403`/`412` e bloqueios visuais RBAC/`READ_ONLY`:** validados em testes de widget comportamentais → `CA-19`, `CA-20`, `CA-21`, `CA-22`.
11. **Segurança de `storage/local` expandido (`PresignDownload`, `Stat`, `Get`, `Put`, `Delete` e `/dev/storage/download`):** download assinado válido retorna bytes + `Content-Type` seguro + `X-Content-Type-Options: nosniff`; assinatura adulterada, URL expirada, `path traversal` e chave ausente são bloqueados sem vazar em `docs/api/openapi.yaml` → `CA-23`.
12. **Zero hardcode de país no núcleo Go (`depguard`), zero `dart:io` `File(path)` / `dart:html` em `apps/manager/lib/{core,features}` e zero literais de país nos widgets Flutter (checks estáticos no DoD):** verificados via `golangci-lint run` e inspeção do diff no DoD (Seção 5).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Cadastro institucional da clínica, validação por CountryPack e branding com upload em 2 fases
  Como Administrador da Clínica
  Quero configurar os dados legais, sanitários, endereço, contatos, responsável técnico e logomarca da clínica
  Para manter a identidade institucional padronizada em novos documentos sem acoplar o núcleo a um único país

  Regra: Consulta e atualização do perfil institucional com delegação ao CountryPack

    @http-contract
    Cenário: CA-01 — GET /api/v1/clinic/profile retorna perfil institucional completo com ETag e Signed URLs
      Dado um tenant ativo no país "BR" com "MOD-LOC-BR" habilitado, perfil institucional na versão 2 e logomarca principal já cadastrada no storage
      Quando um usuário autenticado com permissão "core:clinic:view" envia GET para "/api/v1/clinic/profile"
      Então o status HTTP deve ser 200 e o cabeçalho "ETag" deve ser "\"v2\""
      E o corpo deve conter "entity_type", "legal_name", "trade_name", "tax_id_type", "tax_id_normalized", "tax_id_formatted", "health_facility_reg", "sanitary_license_num", "sanitary_license_expires_at", "technical_director_user_id", "eligible_technical_directors", "address", "country_metadata", "contacts", "primary_color", "footer_text", "clinical_docs_ready" e "version = 2"
      E "logo_url" deve ser uma Signed URL temporária válida sem expor credenciais de storage

    @http-contract @modular
    Esquema do Cenário: CA-02 — PUT /api/v1/clinic/profile valida e persiste dados segundo o CountryPack ativo (MOD-LOC-BR vs. GENERIC)
      Dado um tenant ativo com país "<pais>" e "MOD-LOC-BR" "<estado_br>", perfil na versão 1 e usuário autenticado com "core:clinic:edit"
      Quando envio PUT para "/api/v1/clinic/profile" com cabeçalho If-Match "\"v1\"", entity_type "<entidade>", tax_id_type "<doc_tipo>", tax_id "<doc_valor>", postal_code "<postal>", region "<regiao>" e country_metadata '<meta>'
      Então o status HTTP deve ser 200 e o cabeçalho "ETag" deve ser "\"v2\""
      E o perfil retornado deve conter "entity_type = <entidade>", "tax_id_normalized = <doc_norm>", "tax_id_formatted = <doc_fmt>" e "version = 2"

      Exemplos:
        | pais | estado_br    | entidade     | doc_tipo | doc_valor          | postal    | regiao | meta                                                                                                                     | doc_norm       | doc_fmt            |
        | BR   | habilitado   | ORGANIZATION | CNPJ     | 11.222.333/0001-81 | 01310-100 | SP     | {"cnes":"1234567","cro_cl":"CRO-SP-CL-999","municipal_reg":"12345","state_reg":"ISENTO","tax_regime":"SIMPLES_NACIONAL","ibge_city_code":"3550308"} | 11222333000181 | 11.222.333/0001-81 |
        | BR   | habilitado   | INDIVIDUAL   | CPF      | 529.982.247-25     | 01310100  | SP     | {"tax_regime":"AUTONOMO_PF","ibge_city_code":"3550308"}                                                                   | 52998224725    | 529.982.247-25     |
        | BO   | desabilitado | ORGANIZATION | TAX_ID   | NIT-1020304050     | 0000      | LP     | {}                                                                                                                        | NIT1020304050  | NIT1020304050      |

    @http-contract
    Esquema do Cenário: CA-03 — PUT /api/v1/clinic/profile rejeita documento, endereço ou metadados inválidos no MOD-LOC-BR
      Dado um tenant ativo no país "BR" com "MOD-LOC-BR" habilitado, perfil na versão 1 e usuário autenticado com "core:clinic:edit"
      Quando envio PUT para "/api/v1/clinic/profile" com cabeçalho If-Match "\"v1\"", entity_type "<entidade>", tax_id_type "<doc_tipo>", tax_id "<doc_valor>", postal_code "<postal>", region "<regiao>" e country_metadata '<meta>'
      Então o status HTTP deve ser 422 com Content-Type "application/problem+json"
      E o corpo deve conter "code = INVALID_COUNTRY_DOCUMENT" e "reason_code = <reason>"

      Exemplos:
        | entidade     | doc_tipo | doc_valor          | postal    | regiao | meta                        | reason               |
        | INDIVIDUAL   | CNPJ     | 11.222.333/0001-81 | 01310-100 | SP     | {}                          | UNSUPPORTED_DOC_TYPE |
        | ORGANIZATION | CPF      | 529.982.247-25     | 01310-100 | SP     | {}                          | UNSUPPORTED_DOC_TYPE |
        | ORGANIZATION | CNPJ     | 11.111.111/1111-11 | 01310-100 | SP     | {}                          | INVALID_CHECK_DIGIT  |
        | ORGANIZATION | CNPJ     | 11.222.333/0001-81 | 1234      | SP     | {}                          | INVALID_POSTAL_CODE  |
        | ORGANIZATION | CNPJ     | 11.222.333/0001-81 | 01310-100 | SP     | {"campo_desconhecido":"x"}  | UNKNOWN_METADATA_KEY |

    @http-contract @modular
    Esquema do Cenário: CA-04 — Edição de campos não fiscais preserva documento, endereço e country_metadata legados após alternância regional (RN-LOC-004)
      Dado um tenant originalmente cadastrado em "<pais_origem>" com entity_type "ORGANIZATION", tax_id_type "<doc_tipo>", tax_id "<doc_valor>", endereço "<postal>"/"<regiao>" e country_metadata '<meta>' que foi alternado para "<pais_destino>" na versão 3
      Quando um Administrador envia PUT para "/api/v1/clinic/profile" com If-Match "\"v3\"" mantendo entity_type, tax_id_type, tax_id, address e country_metadata inalterados e atualizando apenas "trade_name", "primary_color = #1E40AF" e "footer_text"
      Então o status HTTP deve ser 200 com "version = 4"
      E "trade_name", "primary_color" e "footer_text" devem ser persistidos preservando o "tax_id", o endereço e o "country_metadata" legados sem erro de validação

      Exemplos:
        | pais_origem | pais_destino | doc_tipo | doc_valor          | postal    | regiao | meta                  |
        | BO          | BR           | TAX_ID   | NIT-1020304050     | 0000      | LP     | {}                    |
        | BR          | BO           | CNPJ     | 11.222.333/0001-81 | 01310-100 | SP     | {"cnes":"1234567"}    |

    @http-contract
    Esquema do Cenário: CA-05 — Validação de Responsável Técnico e sinalização de prontidão clínica (RN-CLI-003)
      Dado um tenant ativo no país "BR" com "MOD-LOC-BR" habilitado, perfil na versão 1 e usuários cadastrados no mesmo tenant para cada caso de teste
      Quando um Administrador envia PUT para "/api/v1/clinic/profile" com If-Match "\"v1\"" definindo "technical_director_user_id" como "<alvo>"
      Então o status HTTP deve ser <status>
      E quando <status> for 200 o campo "clinical_docs_ready" deve ser <pronto>
      E quando <status> for 422 o corpo deve conter "code = VALIDATION_ERROR"

      Exemplos:
        | alvo                                    | status | pronto |
        | dentista_ativo_com_cro_sp_12345         | 200    | true   |
        | nulo                                    | 200    | false  |
        | recepcionista_ativo_nao_dentista        | 422    | false  |
        | dentista_ativo_sem_licenca_valida       | 422    | false  |
        | dentista_inativo_com_cro_sp_99999       | 422    | false  |

    @http-contract
    Esquema do Cenário: CA-06 — Concorrência otimista em PUT /api/v1/clinic/profile exige If-Match atual
      Dado um tenant ativo com perfil institucional na versão 2 e usuário autenticado com "core:clinic:edit"
      Quando envio PUT para "/api/v1/clinic/profile" com cabeçalho If-Match "<if_match>" tentando atualizar "trade_name"
      Então o status HTTP deve ser 412 com Content-Type "application/problem+json"
      E o corpo deve conter "code = CONCURRENT_MODIFICATION" e o registro no PostgreSQL deve permanecer na versão 2

      Exemplos:
        | if_match |
        | "v1"     |
        |          |

    @integration-db
    Cenário: CA-07 — Atualização de perfil grava trilha append-only em audit_logs e preserva snapshots históricos em document_verifications (RN-CLI-001)
      Dado um tenant no PostgreSQL real sob RLS com perfil institucional na versão 1 e um registro histórico já persistido em "document_verifications" contendo o snapshot da razão social original ("clinic_name")
      Quando executo a atualização do perfil alterando "legal_name", "address" e "footer_text" dentro de "WithTenantTx"
      Então um registro append-only deve ser inserido em "audit_logs" com "action_type = UPDATE", "entity_type = ClinicProfile" e "before_state_json" / "after_state_json" coerentes
      E o registro pré-existente em "document_verifications" deve permanecer 100% inalterado com o "clinic_name" original

  Regra: Upload seguro em 2 fases de logomarca (PNG/JPEG), validação de imagem e cota de armazenamento (ADR-0005, RN-MOD-005)

    @http-contract
    Cenário: CA-08 — Fluxo completo em 2 fases de logomarca PNG atualiza branding, logo_size_bytes, storage_used_bytes e auditoria
      Dado um tenant ativo com cota "max_storage_bytes = 10485760", "storage_used_bytes = 0", perfil na versão 1 e um arquivo PNG válido de 4096 bytes
      Quando um Administrador solicita POST "/api/v1/clinic/logo/upload-url" para variant "PRIMARY" com "image/png" e 4096 bytes, conclui o PUT na Signed URL em staging e confirma via POST "/api/v1/clinic/logo/confirm" com If-Match "\"v1\""
      Então a confirmação deve retornar status HTTP 200 com "ETag = \"v2\"" e "logo_url" apontando para Signed URL temporária de leitura
      E o objeto deve existir em "tenants/{tenant_id}/branding/" e não existir mais em "staging/"
      E "clinic_profiles.logo_size_bytes" e "tenants.storage_used_bytes" devem ser 4096 e um evento "UPDATE" deve constar em "audit_logs"

    @unit
    Esquema do Cenário: CA-09 — Verificador de ativos valida magic bytes, decodificação PNG/JPEG, teto 4096x4096 (via DecodeConfig) e rejeita SVG ou adulteração
      Dado o verificador de ativos de branding do backend Go (usando exclusivamente stdlib image/png e image/jpeg com image.DecodeConfig antes de image.Decode e teto máximo "width <= 4096 && height <= 4096")
      Quando processo um arquivo enviado com MIME declarado "<mime>" e conteúdo "<amostra>"
      Então o processamento deve resultar em "<resultado>"

      Exemplos:
        | mime          | amostra                                        | resultado   |
        | image/png     | png_valido_com_assinatura_89_50_4e_47          | aceito_png  |
        | image/jpeg    | jpeg_valido_com_assinatura_ff_d8_ff            | aceito_jpeg |
        | image/png     | texto_plano_renomeado_para_png                 | rejeitado   |
        | image/svg+xml | svg_vetorial_qualquer                          | rejeitado   |
        | image/png     | svg_renomeado_para_png                         | rejeitado   |
        | image/png     | png_com_dimensoes_acima_do_limite_image_bomb   | rejeitado   |

    @http-contract
    Esquema do Cenário: CA-10 — Rejeição de MIME inválido (incluindo SVG), arquivo acima de 2 MiB ou upload_id ausente em staging
      Dado um tenant ativo com perfil na versão 1 e usuário autenticado com "core:clinic:edit"
      Quando executo a chamada "<endpoint>" com "<cenario_invalido>"
      Então o status HTTP deve ser <status> com Content-Type "application/problem+json" e "code = <code_erro>"
      E "tenants.storage_used_bytes" deve permanecer inalterado

      Exemplos:
        | endpoint                            | cenario_invalido                                                             | status | code_erro        |
        | POST /api/v1/clinic/logo/upload-url | content_type "application/pdf" e 1024 bytes                                  | 422    | VALIDATION_ERROR |
        | POST /api/v1/clinic/logo/upload-url | content_type "image/svg+xml" e 1024 bytes                                    | 422    | VALIDATION_ERROR |
        | POST /api/v1/clinic/logo/upload-url | content_type "image/png" e 3145728 bytes (> 2 MiB)                           | 422    | VALIDATION_ERROR |
        | POST /api/v1/clinic/logo/confirm    | upload_id inexistente em staging com If-Match "v1"                           | 404    | NOT_FOUND        |
        | POST /api/v1/clinic/logo/confirm    | objeto em staging com SVG disfarçado de PNG (remove staging/) com If-Match "v1" | 422 | VALIDATION_ERROR |
        | POST /api/v1/clinic/logo/confirm    | objeto em staging com tamanho real > 2 MiB (remove staging/) com If-Match "v1"  | 422 | VALIDATION_ERROR |
        | POST /api/v1/clinic/logo/confirm    | objeto em staging com image bomb acima do limite (remove staging/) com If-Match "v1" | 422 | VALIDATION_ERROR |

    @http-contract @integration-db
    Esquema do Cenário: CA-11 — Upload de logomarca bloqueado com 403 PLAN_LIMIT_EXCEEDED ao exceder max_storage_bytes em upload-url e confirm
      Dado um tenant ativo com "plan_limits_json.max_storage_bytes = 100000", "storage_used_bytes = 95000", perfil na versão 1 e sem logomarca "PRIMARY" prévia ("logo_size_bytes = 0")
      Quando um Administrador envia POST para "<endpoint>" para variant "PRIMARY" com arquivo PNG de 20000 bytes (com objeto previamente presente em staging e cabeçalho If-Match "\"v1\"" no caso de "/confirm")
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter "code = PLAN_LIMIT_EXCEEDED", "limit_key = max_storage_bytes", "current_usage = 95000" e "max_allowed = 100000"
      E "tenants.storage_used_bytes" deve permanecer 95000

      Exemplos:
        | endpoint                            |
        | /api/v1/clinic/logo/upload-url      |
        | /api/v1/clinic/logo/confirm         |

    @integration-db
    Cenário: CA-12 — Substituição de logo principal sob cota apertada e adição de logo monocromática ajustam logo_size_bytes e storage_used_bytes pelo delta líquido
      Dado um tenant no PostgreSQL real com "plan_limits_json.max_storage_bytes = 140000", "storage_used_bytes = 120000" e "clinic_profiles.logo_size_bytes = 120000" referentes à logomarca "PRIMARY" atual
      Quando solicito "upload-url" e confirmo a substituição da variante "PRIMARY" por um JPEG de 80000 bytes (delta líquido -40000) e em seguida confirmo a variante "MONOCHROME" com um PNG de 50000 bytes
      Então ambas as operações devem ser aceitas sem falso "403 PLAN_LIMIT_EXCEEDED"
      E "clinic_profiles.logo_gcs_path" e "clinic_profiles.logo_mono_gcs_path" devem apontar para os novos objetos em "tenants/{tenant_id}/branding/"
      E "clinic_profiles.logo_size_bytes" deve ser 80000 e "clinic_profiles.logo_mono_size_bytes" deve ser 50000
      E "tenants.storage_used_bytes" deve ser exatamente 130000 (delta líquido -40000 + 50000)

    @unit @security
    Esquema do Cenário: CA-23 — Adaptador storage/local expandido (PresignDownload, Stat, Get, Put, Delete e /dev/storage/download) garante integridade e segurança HMAC
      Dado o adaptador "storage/local" configurado em "APP_ENV=local" com um objeto armazenado via "Put" e verificado via "Stat"/"Get"
      Quando um cliente acessa "/dev/storage/download" sob a condição "<condicao>"
      Então o status HTTP deve ser <status>
      E quando <status> for 200 os bytes retornados devem corresponder exatamente ao objeto gravado com "Content-Type" seguro e cabeçalho "X-Content-Type-Options: nosniff"
      E após chamar "Delete" uma consulta subsequente via "Stat" deve indicar objeto inexistente

      Exemplos:
        | condicao                     | status |
        | url_assinada_valida          | 200    |
        | assinatura_hmac_adulterada   | 403    |
        | url_assinada_expirada        | 403    |
        | chave_com_path_traversal     | 400    |
        | objeto_inexistente_assinado  | 404    |

  Regra: Matriz mínima de segurança HTTP (ADR-0007)

    @http-contract @security
    Esquema do Cenário: CA-13 — Rotas de perfil e branding rejeitam requisições sem token ou com sessão revogada com 401
      Dado uma requisição para "<metodo> <rota>" com estado de autenticação "<auth_estado>"
      Quando a API processa a requisição
      Então o status HTTP deve ser 401 com Content-Type "application/problem+json"
      E o corpo deve conter "code = <code_erro>"

      Exemplos:
        | metodo | rota                             | auth_estado      | code_erro          |
        | GET    | /api/v1/clinic/profile           | sem_token        | AUTH_TOKEN_INVALID |
        | PUT    | /api/v1/clinic/profile           | sessao_revogada  | SESSION_REVOKED    |
        | POST   | /api/v1/clinic/logo/upload-url   | sessao_revogada  | SESSION_REVOKED    |
        | POST   | /api/v1/clinic/logo/confirm      | sem_token        | AUTH_TOKEN_INVALID |

    @http-contract @modular
    Esquema do Cenário: CA-14 — ModuleGuard retorna 403 MODULE_DISABLED em todas as rotas de perfil/logo quando MOD-CORE está desabilitado no registro de teste
      Dado um tenant de teste cujo registro de entitlements tem "MOD-CORE" desabilitado para verificação do ModuleGuard
      Quando um usuário autenticado envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter "code = MODULE_DISABLED" e "module = MOD-CORE"

      Exemplos:
        | metodo | rota                           |
        | GET    | /api/v1/clinic/profile         |
        | PUT    | /api/v1/clinic/profile         |
        | POST   | /api/v1/clinic/logo/upload-url |
        | POST   | /api/v1/clinic/logo/confirm    |

    @http-contract @security
    Esquema do Cenário: CA-15 — Gates de RBAC, senha expirada e aceite pendente de Termos/DPA retornam 403
      Dado um tenant ativo com perfil na versão 1 e usuário autenticado na condição "<condicao>"
      Quando o usuário envia "<metodo>" para "<rota>"
      Então o status HTTP deve ser 403 com Content-Type "application/problem+json"
      E o corpo deve conter "code = <code_erro>"

      Exemplos:
        | condicao                              | metodo | rota                           | code_erro                 |
        | perfil_sem_core_clinic_view           | GET    | /api/v1/clinic/profile         | PERMISSION_DENIED         |
        | perfil_apenas_core_clinic_view        | PUT    | /api/v1/clinic/profile         | PERMISSION_DENIED         |
        | perfil_apenas_core_clinic_view        | POST   | /api/v1/clinic/logo/upload-url | PERMISSION_DENIED         |
        | perfil_apenas_core_clinic_view        | POST   | /api/v1/clinic/logo/confirm    | PERMISSION_DENIED         |
        | usuario_com_senha_expirada            | GET    | /api/v1/clinic/profile         | PASSWORD_EXPIRED          |
        | tenant_com_termos_dpa_pendentes       | PUT    | /api/v1/clinic/profile         | LEGAL_ACCEPTANCE_REQUIRED |

    @http-contract @security
    Esquema do Cenário: CA-16 — Ciclo de assinatura bloqueia mutações em READ_ONLY (mantendo GET) e bloqueia tudo em SUSPENDED/PENDING_PAYMENT
      Dado um tenant com status de assinatura "<tenant_status>" e um Administrador autenticado com perfil na versão 1
      Quando envio "<metodo>" para "<rota>"
      Então o status HTTP deve ser <status>
      E quando <status> for 403 o corpo deve conter "code = <code_erro>"

      Exemplos:
        | tenant_status   | metodo | rota                           | status | code_erro        |
        | READ_ONLY       | GET    | /api/v1/clinic/profile         | 200    |                  |
        | READ_ONLY       | PUT    | /api/v1/clinic/profile         | 403    | TENANT_READ_ONLY |
        | READ_ONLY       | POST   | /api/v1/clinic/logo/upload-url | 403    | TENANT_READ_ONLY |
        | READ_ONLY       | POST   | /api/v1/clinic/logo/confirm    | 403    | TENANT_READ_ONLY |
        | SUSPENDED       | GET    | /api/v1/clinic/profile         | 403    | TENANT_SUSPENDED |
        | PENDING_PAYMENT | GET    | /api/v1/clinic/profile         | 403    | TENANT_SUSPENDED |

    @http-contract @integration-db @security
    Esquema do Cenário: CA-17 — Isolamento multi-tenant impede acesso cruzado a unidade, staging ou responsável técnico do Tenant B
      Dado dois tenants distintos "Tenant A" e "Tenant B" no PostgreSQL real sob RLS com unidades, uploads em staging e dentistas próprios
      Quando um Administrador autenticado do "Tenant A" tenta executar "<ataque_cruzado>"
      Então a API deve rejeitar com status HTTP <status> sem expor metadados nem alterar dados do "Tenant B"

      Exemplos:
        | ataque_cruzado                                                           | status |
        | GET /api/v1/clinic/profile com X-Unit-Id pertencente ao Tenant B         | 403    |
        | POST /api/v1/clinic/logo/confirm com upload_id em staging do Tenant B    | 404    |
        | PUT /api/v1/clinic/profile com technical_director_user_id do Tenant B    | 422    |

    @http-contract
    Esquema do Cenário: CA-18 — Concorrência otimista em POST /api/v1/clinic/logo/confirm rejeita If-Match divergente ou ausente
      Dado um tenant ativo com perfil na versão 3 e um upload válido concluído em staging
      Quando um Administrador envia POST para "/api/v1/clinic/logo/confirm" com cabeçalho If-Match "<if_match>"
      Então o status HTTP deve ser 412 com Content-Type "application/problem+json"
      E o corpo deve conter "code = CONCURRENT_MODIFICATION" sem alterar "logo_gcs_path" nem "storage_used_bytes"

      Exemplos:
        | if_match |
        | "v2"     |
        |          |

  Regra: Tela Flutter Configurações → Dados da Clínica e Identidade Visual (apps/manager)

    @widget @modular
    Esquema do Cenário: CA-19 — Formulário adapta campos, rótulos e máscaras por ClientLocalizationMetadata (MOD-LOC-BR vs. GENERIC e INDIVIDUAL vs. ORGANIZATION)
      Dado o app Flutter inicializado com "sessionBootstrapProvider" contendo "<pack>" e permissão "core:clinic:edit", e "GET /api/v1/clinic/profile" retornando "entity_type = <entidade>"
      Quando abro a tela "Configurações → Dados da Clínica e Identidade Visual"
      Então o campo de documento fiscal deve exibir o rótulo "<rotulo_doc>"
      E os campos específicos "<campos_visiveis>" devem estar presentes na árvore de widgets
      E os rótulos incompatíveis "<campos_ocultos>" não devem aparecer na árvore de widgets

      Exemplos:
        | pack       | entidade     | rotulo_doc        | campos_visiveis                 | campos_ocultos          |
        | MOD-LOC-BR | ORGANIZATION | CNPJ              | CEP, CNES, CRO-CL / EPAO        | Tax ID genérico         |
        | MOD-LOC-BR | INDIVIDUAL   | CPF               | CEP, Regime Tributário          | CNPJ                    |
        | GENERIC    | ORGANIZATION | Identificador Fiscal | Código Postal                | CNPJ, CPF, CEP, CNES    |

    @widget
    Cenário: CA-20 — Upload em 2 fases de logomarca via file_selector (XFile) valida tipo/tamanho na UI, envia If-Match e atualiza a pré-visualização
      Dado a tela "Dados da Clínica e Identidade Visual" carregada na versão 1 com cliente API, cliente Dio limpo de upload e adaptador "file_selector" mockados
      Quando o Administrador seleciona uma imagem PNG ou JPEG válida (<= 2 MiB) via "XFile" para a logomarca principal e confirma o envio
      Então o cliente deve chamar sequencialmente "upload-url", enviar os bytes/stream do "XFile" via PUT na Signed URL usando o cliente Dio limpo (sem "Authorization" nem "X-Session-Id", enviando apenas "required_headers") e chamar "confirm" com "variant = PRIMARY" e cabeçalho If-Match "\"v1\""
      E a pré-visualização da logomarca deve ser atualizada com a nova Signed URL retornada
      E ao tentar selecionar arquivo inválido (tipo não permitido ou > 2 MiB) a UI deve exibir aviso localizado sem disparar chamadas à API

    @widget
    Esquema do Cenário: CA-21 — Tela de perfil exibe feedback amigável para erros RFC 9457 de cota e concorrência otimista
      Dado a tela "Dados da Clínica e Identidade Visual" carregada na versão 1 com cliente API mockado retornando "<status_erro>" com "<code_erro>"
      Quando o Administrador executa "<acao_ui>"
      Então a interface deve exibir a mensagem traduzida correspondente a "<code_erro>" sem fechar a tela nem descartar silenciosamente o contexto

      Exemplos:
        | acao_ui                            | status_erro | code_erro               |
        | enviar logomarca principal         | 403         | PLAN_LIMIT_EXCEEDED     |
        | salvar alterações do perfil        | 412         | CONCURRENT_MODIFICATION |

    @widget @security
    Esquema do Cenário: CA-22 — Controles de edição e upload respeitam RBAC e modo READ_ONLY na interface Flutter
      Dado a tela "Dados da Clínica e Identidade Visual" aberta sob a condição "<condicao>"
      Quando a árvore de widgets é renderizada
      Então os dados institucionais devem ser exibidos em modo somente leitura
      E os botões "Salvar alterações" e "Enviar logomarca" devem estar desabilitados ou ocultos
      E o indicador de aviso "<aviso_esperado>" deve corresponder ao estado da sessão

      Exemplos:
        | condicao                                      | aviso_esperado              |
        | usuario_com_apenas_core_clinic_view           | nenhum_banner_read_only     |
        | administrador_com_tenant_em_status_READ_ONLY  | banner_modo_somente_leitura |
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-23` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip`/`skip: true` nem enfraquecimento de asserções).
- [ ] Expansão de `internal/platform/storage.Client` + `storage/local` (`/dev/storage/download` fora do OpenAPI com `X-Content-Type-Options: nosniff`) e endpoints `GET /api/v1/clinic/profile` (incluindo `eligible_technical_directors`), `PUT /api/v1/clinic/profile`, `POST /api/v1/clinic/logo/upload-url` e `POST /api/v1/clinic/logo/confirm` implementados no módulo `core` (zero novas migrations — reutilizando `logo_size_bytes`/`logo_mono_size_bytes` da `00002_core_multi_tenant_foundation.sql`) com `WithTenantTx`, `If-Match`/`ETag`, `CountryPack` (`MOD-LOC-BR` e `GENERIC`), validação `PNG`/`JPEG` via stdlib Go (`DecodeConfig <= 4096×4096`, zero nova dependência em `services/api/go.mod`), cota `max_storage_bytes` e auditoria *append-only*.
- [ ] `services/api/`: `sqlc generate && sqlc vet`, `golangci-lint run` (confirmando `depguard` sem imports de `internal/modules/loc/...` em `core`), `go test -race ./...` (incluindo `testcontainers-go` sob RLS) e `go run ./cmd/openapi-gen --check` (confirmando ausência de `/dev/storage/*` em `docs/api/openapi.yaml`) passam com saída `0`.
- [ ] `apps/manager/`: apenas `file_selector` adicionado ao `pubspec.yaml` (justificado pela seleção portável `XFile`, sem `flutter_svg` e sem `dart:io` `File(path)` em `lib/core/`/`lib/features/`), cliente Dart regenerado em `lib/generated/` a partir de `docs/api/openapi.yaml`, tela *Configurações → Dados da Clínica e Identidade Visual* implementada sem literais de país hardcoded, com pickers nativos do Material e 100% dos textos em `.arb`; `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos` e `flutter test` passam com saída `0`.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de contrato (`docs/api/openapi.yaml` e queries `sqlc`, confirmando zero novas migrations).
- [ ] Tabela `CA-01..CA-23` → arquivo e nome exato do teste automatizado (confirmando *Red* antes da implementação e *Green* ao final).
- [ ] Log resumido de todos os comandos do DoD (`services/api/`, `apps/manager/` e `validar_especificacao.py --strict`) com saída `0`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md) (ordem de leitura, mapa de segurança/RLS/concorrência, explicação de trechos idiomáticos de Go com paralelos em Java/C# e separação de código gerado vs. manual).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Conferir que nenhum arquivo fora do recorte **Entra nesta fatia** foi criado ou alterado (sem suporte a `SVG`, sem novas dependências em `services/api/go.mod`, sem `flutter_svg`, sem `PostalLookupProvider`/lookup de CEP, sem recorte/redimensionamento de logomarca `US-02-01b`, sem `MetadataSchemaValidator`, sem `US-02-02`, sem CRUD de usuários `US-02-03` e sem gerador de PDF).
- [ ] Revisar o diff de `docs/api/openapi.yaml` confirmando schemas tipados de `GET/PUT /api/v1/clinic/profile` (incluindo `eligible_technical_directors`), `POST /api/v1/clinic/logo/upload-url` e `POST /api/v1/clinic/logo/confirm` + header `ETag`/`If-Match` e ausência de `/dev/storage/*`.
- [ ] Com o ambiente local ativo (`make up && make api-run` + `cd apps/manager && flutter run -d chrome` + `make dev-seed`), abrir *Configurações → Dados da Clínica e Identidade Visual* no navegador:
  - Testar alternância entre `INDIVIDUAL` (CPF) e `ORGANIZATION` (CNPJ), salvar dados e enviar uma logomarca `PNG` ou `JPEG` (<= `2 MiB`) via `file_selector` verificando a pré-visualização, a rejeição de `SVG`/arquivo inválido e a atualização de `logo_size_bytes` e `storage_used_bytes`.
  - Alternar a localização da clínica para `GENERIC` (via fatia `07-US-01-06b`), recarregar a tela e confirmar que rótulos brasileiros (`CNPJ`, `CEP`, `CNES`) desaparecem sem erro e que ainda é possível editar o rodapé institucional sem bloqueio pelo documento antigo (`RN-LOC-004`).
- [ ] Conferir na tabela do PR que todos os `CA-01..CA-23` (incluindo os 6 itens da matriz de segurança HTTP `ADR-0007`) possuem testes verdes sem asserções relaxadas.
