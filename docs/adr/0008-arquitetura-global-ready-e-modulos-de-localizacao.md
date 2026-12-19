# ADR-0008 — Arquitetura Global-Ready (Multi-País) e Interface Plugável de Localização (`MOD-LOC-<ISO>`)

- **Status:** Aceito
- **Data:** 2026-12-04
- **Requisitos Relacionados:** `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RF-LOC-004`, `RF-LOC-005`, `RN-LOC-001`, `RN-LOC-002`, `RN-LOC-003`, `RN-LOC-004`, `RN-LOC-005`, `RN-LOC-006`, `RF-MOD-001`, `RF-MOD-002`, `RNF-USA-003`, `RNF-ARQ-001`, `RNF-LEG-001`, `RNF-LEG-002`, `MOD-CORE`, `MOD-LOC-BR`, `EP-01`, `US-01-06`

---

## Contexto

O **OdontoBit** terá validação piloto, go-live comercial e meios de pagamento iniciais focados no **Brasil** (`MOD-LOC-BR`, idioma `pt-BR`), mas precisa nascer **pré-disposto para expansão internacional** (com foco futuro nas **Américas — Norte, Central e Sul**, como Bolívia, Canadá, EUA, etc.) sem referências fixas (*hardcoded*) a um país específico no núcleo do sistema. Um usuário de qualquer país deve conseguir cadastrar sua clínica, seus profissionais e seus pacientes e operar normalmente todos os módulos universais (`MOD-CORE`, `MOD-PAC`, `MOD-AGE`, `MOD-CLIN`, `MOD-SERV`, `MOD-FIN`, `MOD-EST`, `MOD-CRM`, `MOD-PER`, `MOD-REL`, `MOD-MULTI`).

Ao mesmo tempo, odontologia é um domínio altamente regulado por jurisdição: cada país possui regras próprias para validação de documentos civis/fiscais (ex.: CPF/CNPJ no Brasil, NIT/CI na Bolívia, BN/províncias no Canadá), licenças profissionais (CRO/UF, Matrícula Profesional, RCDSO/ODQ), formatos de endereço/código postal, meios de pagamento locais, tamanhos de papel (A4/A5 vs. Letter/Half-Letter), guarda legal de prontuários e obrigações fiscais/convênios (Carnê-Leão, DMED, NFS-e, TISS/TUSS no Brasil).

Hardcodar regras brasileiras diretamente no schema, nos handlers Go ou nas telas Flutter inviabilizaria a expansão internacional e impediria o cadastro de clínicas de outros países.

## Decisão

1. **Núcleo 100% Agnóstico de País + Fallback Global `GENERIC` no `MOD-CORE`:**
   - Toda tabela, rota, caso de uso e componente de UI do núcleo utiliza **conceitos e padrões internacionais**:
     - País: `ISO 3166-1 alpha-2` (`BR`, `BO`, `CA`, ...);
     - Idioma/Locale: `BCP 47` (`pt-BR`, `es-BO`, `en-CA`, `fr-CA`, ...);
     - Moeda: `ISO 4217` (`BRL`, `BOB`, `CAD`, `USD`, ...);
     - Fuso horário: `IANA Time Zone` (`America/Sao_Paulo`, `America/La_Paz`, `America/Toronto`, ...);
     - Telefones: **formato livre** (sem obrigatoriedade de padrão `E.164`, preservando o texto informado pelo usuário; eventual normalização para integrações externas de mensageria/WhatsApp em `MOD-CRM` ocorre na camada do integrador);
     - Identificadores genéricos de domínio no banco e APIs: `entity_type` (`INDIVIDUAL`/`ORGANIZATION`), `tax_id`/`tax_id_type`, `national_id`/`national_id_type`, `license_authority`/`license_region`/`license_number`, `address_json` postal genérico e `country_metadata_json` (`JSONB`) para atributos exclusivos de cada jurisdição.
   - O `MOD-CORE` embute o pacote **`GENERIC`**, acionado automaticamente sempre que o `country_code` efetivo da unidade/tenant (`coalesce(unit.CountryCode, tenant.CountryCode)`) não possuir um módulo `MOD-LOC-<ISO>` instalado ou selecionado (`RN-LOC-001`, `RN-LOC-005`). No modo `GENERIC`, documentos e licenças passam por validação estrutural neutra (alfanumérico, comprimento seguro, normalização e unicidade por `(tenant_id, national_id_type, national_id_normalized)`), sem exigir algoritmos específicos de um país.

2. **Família de Módulos de Localização por País (`MOD-LOC-<ISO>`), Contrato Enxuto (`CountryPack`) e Capacidades Opcionais (ISP):**
   - Todos os módulos `MOD-LOC-<ISO>` disponíveis (iniciando no MVP pelo **`MOD-LOC-BR`**; futuros países seguem o mesmo padrão, como `BO`, `CA`, `PT`, etc.) são **inclusos automaticamente em todos os planos** (`RN-LOC-004`).
   - **Seleção Inicial + Alternância Estilo Configurações Regionais (`RF-LOC-005`):**
     - No pré-cadastro em `apps/landing-page/`, o país/idioma/moeda/fuso são pré-selecionados a partir do idioma/região detectado no navegador, com permissão de modificação manual (consumindo `GET /public/v1/localization/countries` para pré-validação consistente antes do checkout).
     - Após o provisionamento no `apps/manager/`, o Administrador da Clínica pode alternar a localização regional (`country_code` / pacote `MOD-LOC-<ISO>` ou `GENERIC`, `locale`, `currency_code`, `timezone`) via `PUT /api/v1/clinic/localization`, de forma análoga às configurações regionais de um sistema operacional (ex.: Windows) — separada da preferência pessoal de idioma da UI (`users.preferred_locale`) e com confirmação explícita de que a mudança é prospectiva (não migra `data_region` nem reduz retenção WORM de documentos já emitidos). A alternância preserva integralmente registros históricos, documentos emitidos (`RN-CLI-001`) e metadados anteriores (`RN-LOC-004`, `RN-LOC-005`), não bloqueia edições de outros campos em cadastros antigos cujo documento não foi alterado e audita a operação em `audit_logs`.
   - Todos os pacotes de localização (incluindo o `GENERIC`) **devem implementar a interface canônica Go `localization.CountryPack`** (100% pura, sem I/O) em `services/api/internal/platform/localization/` e ser registrados por **injeção explícita na raiz de composição (`cmd/api`)** — **nunca** via `init()` com *blank import* (compatível com `revive: blank-imports` em `services/api/.golangci.yml`):

   ```go
   package localization

   // CountryPack define o contrato núcleo (puro e stateless) que TODO módulo
   // MOD-LOC-<ISO> (e o fallback GENERIC) deve implementar no backend Go.
   // Capacidades opcionais com I/O ou escopo fiscal/regulatório avançado vivem
   // em interfaces segregadas (ver guia-modulos-localizacao.md).
   type CountryPack interface {
       // Identificação e padrões regionais
       ModuleCode() string               // ex.: "MOD-LOC-BR" (ou "" para GENERIC)
       CountryCode() string              // ISO 3166-1 alpha-2 (ex.: "BR", "GENERIC")
       DefaultLocale() string            // BCP 47 (ex.: "pt-BR", "en-CA")
       SupportedLocales() []string       // ex.: ["pt-BR"] ou ["en-CA", "fr-CA"]
       DefaultCurrency() string          // ISO 4217 (ex.: "BRL", "CAD")
       DefaultTimezone() string          // IANA (ex.: "America/Sao_Paulo", "UTC")
       SupportedPaperSizes() []PaperSize // ex.: [A4, A5, LETTERHEAD] ou [LETTER, HALF_LETTER, LETTERHEAD]
       ToothNotation() ToothNotation     // ex.: "FDI" (BR/LATAM/CA) ou "UNIVERSAL" (EUA) — banco armazena sempre FDI canônico

       // Validação, normalização e formatação canônica (retornam ValidationError estruturado)
       ValidatePersonDocument(docType, raw string) (NormalizedDocument, error)
       ValidateClinicTaxID(entityType, docType, raw string) (NormalizedDocument, error)
       ValidateProfessionalLicense(lic ProfessionalLicense) (NormalizedLicense, error)
       ValidateAddress(addr Address) (Address, error)
       ValidateClinicMetadata(meta map[string]any) (normalized map[string]any, err error)
       FormatDocument(docType, normalized string) string // usado pelo renderizador server-side de PDFs

       // Capacidades locais e políticas de conformidade
       SupportedPaymentMethods() []PaymentMethodSpec
       CompliancePolicy() CompliancePolicy // RetentionYears, AgeOfMajority, PrivacyFramework, RequiresLicenseOnClinicalDocs
       ClientMetadata(locale string) ClientLocalizationMetadata // metadados tipados e localizados para a UI
   }
   ```

   - **Interfaces de Capacidade Opcionais (Segregação de Interfaces — ISP) com implementação faseada por Sprint:** para não inflar `CountryPack` nem sobrecarregar a Sprint 1 sem consumidores reais, extensões especializadas vivem em contratos opcionais em `internal/platform/localization/` e são implementadas *just-in-time* no épico que as consome (detalhados no [Guia de Módulos de Localização](../arquitetura/guia-modulos-localizacao.md)):
     - **Sprint 1 (`US-01-06`, `US-02-01a`):** apenas `CountryPack` núcleo (puro/sem I/O, incluindo `ValidateClinicMetadata` para `clinic_profiles.country_metadata_json`), `GENERIC`, `MOD-LOC-BR` base (documentos, licença, endereço, `ClientMetadata`), `PASSPORT`/`FOREIGN_ID` centralizado e lookup padrão `ISO 4217` (`currency.MinorUnits`) na plataforma;
     - **Sprint 2 (`US-02-01b`, `US-02-03`):** `PostalLookupProvider` (`US-02-01b`, com `context.Context` exposto via `GET /api/v1/localization/postal-lookup` — ex.: busca de CEP/IBGE no `MOD-LOC-BR`, com adaptador stub determinístico em `APP_ENV=local`) e `MetadataSchemaValidator` (`US-02-03`, validação/normalização de `dentist_profiles.country_metadata_json`, estendido depois a `service_items.fiscal_metadata_json` em `EP-05` e `chart_of_accounts.tax_metadata_json` em `EP-08`);
     - **Sprint 7 (`EP-07`):** `ControlledPrescriptionProvider` (regras e layouts de prescrição controlada — ex.: 2 vias ANVISA no `MOD-LOC-BR`);
     - **Sprint 7 (`EP-08`):** `AmountSpeller` (valor por extenso por idioma/moeda em recibos `RF-FIN-007`);
     - **Release 2 (`EP-12` — `US-12-04`):** `TaxExportProvider` (validação e geração de exportações regulatórias genéricas via tabela `tax_exports` e rotas `/api/v1/financial/tax-exports/{exportType}/validate|export` — ex.: `br-carne-leao`, `br-dmed`).
   - **Erros estruturados traduzíveis:** todas as validações retornam `*localization.ValidationError{Field, ReasonCode, Params}` (ex.: `INVALID_CHECK_DIGIT`, `INVALID_LENGTH`, `UNSUPPORTED_DOC_TYPE`, `INVALID_POSTAL_CODE`), mapeados para RFC 9457 (`422 INVALID_COUNTRY_DOCUMENT`) sem hardcodar mensagens em português dentro do pacote Go.
   - **Resolução determinística por unidade/tenant (`RN-LOC-005`):** um helper central `Registry.Resolve(effectiveCountryCode string, enabledModules map[string]bool) CountryPack` usa `coalesce(unit.CountryCode, tenant.CountryCode)` e verifica se `MOD-LOC-<ISO>` está registrado **e** ativo; caso contrário, retorna o pack `GENERIC` de forma transparente.
   - **Pacientes estrangeiros centralizados na plataforma (`RF-LOC-004`, `RN-LOC-006`):** o serviço central `localization.Service` intercepta `docType = "PASSPORT"` e `"FOREIGN_ID"` antes de delegar ao `CountryPack` (evitando duplicação entre módulos de país), exigindo ou prefixando o país emissor na chave normalizada (`<ISO>:<NUM>`, ex.: `AR:AA123456`) para evitar falsas colisões entre nacionalidades distintas.
   - **Testes de contrato obrigatórios (`RN-LOC-003`):** `internal/platform/localization/contract_test.go` fornece uma suíte reutilizável `RunCountryPackContractTests(t, pack)` que todo novo módulo `MOD-LOC-<ISO>` deve executar, validando casos positivos/negativos, erros `ValidationError`, `FormatDocument`, normalização de `ValidateClinicMetadata`, consistência de `ClientMetadata(locale)` em todos os `SupportedLocales()` e conformidade.
   - **Isolamento estático (`depguard`):** nenhum módulo em `internal/modules/{core,patients,agenda,services,clinical,financial,reports}` pode importar `internal/modules/loc/...` (`ADR-0004`, `services/api/.golangci.yml`).

3. **Desacoplamento de Obrigações Regulatórias e Fiscais por País (`RN-LOC-002`):**
   - `MOD-FIN` (contas multi-moeda, livro caixa, contas a pagar/receber, recibos na moeda da unidade/conta, repasses e engine genérica `tax_exports`) e `MOD-SERV` (catálogo de procedimentos e tabelas de preços) são **100% universais**. No MVP, `treatment_plans` e `financial_entries` operam em modelo *tax-inclusive* (preço final na tabela); regras de impostos por linha/serviço exigidas em outros mercados das Américas (como GST/PST/HST no Canadá ou IVA destacado) entrarão futuramente via extensão de `MOD-FISC` + `CountryPack`.
   - Extensões estritamente brasileiras — **Carnê-Leão/DMED** (registrados como `TaxExportProvider` em `MOD-LOC-BR`), **NFS-e/NF-e** (`MOD-FISC`), **TISS/TUSS** (`MOD-CONV`), **receituário controlado ANVISA** (`ControlledPrescriptionProvider`) e **assinatura ICP-Brasil** — ficam condicionadas à presença de **`MOD-LOC-BR`**.
   - Catálogos oficiais de procedimentos usam tabela genérica `procedure_reference_catalog` (`catalog_system` = `TUSS`, `CDT`, `USC_LS`, etc.) em vez de schema exclusivo para TUSS.
   - O odontograma armazena sempre dentes em notação canônica **FDI** (`11..85`) no banco de dados, delegando a notação de exibição/impressão (`ToothNotation`: `FDI` vs. `UNIVERSAL` para EUA) ao `CountryPack`.

4. **Frontend Flutter Orientado a Metadados Tipados + i18n Estrutural (`apps/manager/`):**
   - Os endpoints `POST /api/v1/auth/sessions` e `GET /api/v1/auth/me` entregam `country_code`, `locale`, `currency_code`, `timezone` (efetivos da unidade ativa) e `localization` (`ClientLocalizationMetadata`, com schema OpenAPI 3.1 estritamente tipado para geração de DTOs `Freezed` via `swagger_parser` — ver [Guia de Módulos de Localização](../arquitetura/guia-modulos-localizacao.md)).
   - No **MVP (Release 1)**, o frontend entrega inicialmente a tradução `.arb` em **`pt_BR`**, mas com **100% das strings externalizadas** e **zero hardcode** de moeda (`R$`/`BRL`), formato de data (`dd/MM/yyyy`), CPF, CRO ou CEP — toda formatação usa `intl` com o `locale` e `currency_code` efetivos, permitindo adicionar `es`, `en`, `fr` etc. apenas incluindo novos arquivos `.arb` e novos pacotes `MOD-LOC-<ISO>` no backend.

5. **Residência de Dados, Escopo MVP Brasil e Expansão Geográfica nas Américas (`ADR-0001`):**
   - O MVP será validado e lançado comercialmente no **Brasil** (pagamentos via gateway brasileiro, idioma `pt-BR` e `MOD-LOC-BR`), com infraestrutura inicial em `southamerica-east1`.
   - O campo `tenants.data_region` registra desde o MVP a região de armazenamento do tenant. Quando a expansão comercial avançar para outros países das **Américas** (América do Sul, Central e do Norte), o cadastro fora do Brasil exibirá aviso/DPA explícito de residência de dados até que *cells* regionais dedicadas (ex.: `northamerica-northeast1` / `us-east1`, incluindo requisitos de BAA/HIPAA ou PHIPA/PIPEDA) sejam ativadas roteadas por `data_region`, sem alterar o domínio.

## Alternativas Consideradas

- **Opção A — Manter colunas e regras brasileiras no núcleo e "adaptar depois":** descartada porque exige migrações destrutivas futuras (`cpf` → `national_id`, `cro_number` → `license_number`, remoção de `NOT NULL` em campos BR), gera `if country == "BR"` espalhado por todo o código e impede qualquer usuário estrangeiro de se cadastrar no MVP.
- **Opção B — Módulo único de localização contendo todas as regras de todos os países acopladas no mesmo pacote:** descartada porque dificulta o controle granular de habilitação por país na engine de entitlements e tende a concentrar dependências fiscais/regulatórias heterogêneas em um único módulo.
- **Opção C — Carregar regras de validação de país puramente via JSON/scripting sem código Go tipado:** descartada porque algoritmos reais de documentos (módulo 11 de CPF/CNPJ, validação de NIT/SIN, regras fiscais/ANVISA) são mais seguros, legíveis e testáveis como implementações Go tipadas atrás da interface `CountryPack`, expondo apenas metadados declarativos de UI (`ClientLocalizationMetadata`) para o cliente.

## Consequências

- **Positivas:** qualquer usuário/clínica do mundo pode se cadastrar e operar o sistema desde o MVP (`GENERIC`); adicionar um novo país (ex.: Bolívia, Canadá) torna-se um processo guiado e previsível (implementar `CountryPack`, passar na suíte de contrato e registrar o módulo `MOD-LOC-<ISO>`); zero migração destrutiva no banco de dados durante a expansão internacional; atendimento nativo a pacientes estrangeiros (`PASSPORT`).
- **Trade-offs / Atenções:** adiciona uma camada leve de abstração (`localization.Registry` + `country_metadata_json`) nas rotas de cadastro da clínica, usuários, dentistas, pacientes e financeiro, e exige disciplina para nunca introduzir literais ou máscaras fixas de país no core Go ou nas telas Flutter (regra reforçada nos `AGENTS.md`).
