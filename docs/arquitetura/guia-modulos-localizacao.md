# Guia e Template de Contribuição — Módulos de Localização (`MOD-LOC-<ISO>`)

Este guia orienta a manutenção da camada de localização do **OdontoBit** e estabelece o passo a passo padronizado para implementar novos pacotes de país da família **`MOD-LOC-<ISO>`** sem acoplar regras regionais ao núcleo do sistema, em conformidade com [ADR-0008](../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md), [ADR-0004](../adr/0004-monolito-modular-go-huma-types-first-e-sqlc.md), [ADR-0006](../adr/0006-frontend-flutter-web-modular-riverpod-gorouter.md) e [ADR-0007](../adr/0007-estrategia-testes-tdd-e-isolamento.md).

---

## 1. Princípios Inegociáveis da Camada de Localização

1. **Núcleo 100% agnóstico de país (`RF-LOC-001`):** módulos de domínio (`core`, `patients`, `agenda`, `services`, `clinical`, `financial`, `reports`) **nunca** importam `internal/modules/loc/...` nem contêm `if country == "BR"`. Toda interação passa pelas interfaces em `services/api/internal/platform/localization/`.
2. **Inclusão automática + alternância estilo sistema operacional (`RF-LOC-005`, `RN-LOC-004`):**
   - Todos os `MOD-LOC-<ISO>` instalados são inclusos automaticamente em todos os planos.
   - Na `apps/landing-page/`, o país/idioma/moeda/fuso são pré-selecionados pelo idioma do navegador (consumindo `GET /public/v1/localization/countries`), com escolha manual liberada antes do checkout.
   - Após o provisionamento, o Administrador da Clínica pode alternar a localização via `PUT /api/v1/clinic/localization`, preservando integralmente dados históricos, documentos emitidos (`RN-CLI-001`), metadados anteriores (`RF-MOD-005`) e moedas originais de contas/lançamentos (`RN-LOC-005`).
3. **Resolução efetiva por unidade/tenant (`RN-LOC-005`):**
   - A resolução utiliza sempre `effectiveCountry = coalesce(unit.CountryCode, tenant.CountryCode)`, `effectiveLocale = coalesce(user.PreferredLocale, unit.Locale, tenant.DefaultLocale)` e `effectiveCurrency = coalesce(unit.CurrencyCode, tenant.CurrencyCode)`.
   - Quando não existir `MOD-LOC-<ISO>` registrado para o país efetivo, o `Registry` retorna automaticamente **`GENERIC`** (`RN-LOC-001`).
4. **Injeção explícita na composição (`ADR-0004`):**
   - **Proibido** registrar pacotes via `init()` com *blank imports* (`_ ".../loc/br"`), pois conflita com `revive: blank-imports` em `services/api/.golangci.yml` e oculta o grafo de dependências.
   - Todo pacote é instanciado e registrado explicitamente em `services/api/cmd/api/` (`registry.Register(locbr.NewPack(...))`).
5. **Tratamento centralizado de estrangeiros (`RF-LOC-004`, `RN-LOC-006`):**
   - Nenhum `MOD-LOC-<ISO>` precisa reimplementar validação de `PASSPORT` ou `FOREIGN_ID`: o wrapper `localization.Service` intercepta esses tipos na camada de plataforma e normaliza a chave com o país emissor (`<ISO>:<NUM>`, ex.: `AR:AA123456`) para evitar falsas colisões de unicidade.

---

## 2. Contratos Go da Plataforma (`internal/platform/localization/`)

### 2.1. Contrato Núcleo Obrigatório (`CountryPack`)

O contrato `CountryPack` é **100% puro, determinístico e sem I/O** — garantindo testes ultrarrápidos e implementação enxuta para qualquer novo país:

```go
package localization

// CountryPack é implementado pelo fallback GENERIC e por todo módulo MOD-LOC-<ISO>.
type CountryPack interface {
    // Identificação e padrões regionais
    ModuleCode() string               // ex.: "MOD-LOC-BR", "MOD-LOC-CA" (ou "" para GENERIC)
    CountryCode() string              // ISO 3166-1 alpha-2 (ex.: "BR", "CA", "GENERIC")
    DefaultLocale() string            // BCP 47 (ex.: "pt-BR", "en-CA")
    SupportedLocales() []string       // ex.: ["pt-BR"] ou ["en-CA", "fr-CA"]
    DefaultCurrency() string          // ISO 4217 (ex.: "BRL", "CAD")
    DefaultTimezone() string          // IANA (ex.: "America/Sao_Paulo", "America/Toronto")
    SupportedPaperSizes() []PaperSize // ex.: [A4, A5, LETTERHEAD] ou [LETTER, HALF_LETTER, LETTERHEAD]
    ToothNotation() ToothNotation     // ex.: "FDI" (BR/LATAM/CA) ou "UNIVERSAL" (EUA) — banco armazena sempre FDI canônico

    // Validação, normalização e formatação canônica
    ValidatePersonDocument(docType, raw string) (NormalizedDocument, error)
    ValidateClinicTaxID(entityType, docType, raw string) (NormalizedDocument, error)
    ValidateProfessionalLicense(lic ProfessionalLicense) (NormalizedLicense, error)
    ValidateAddress(addr Address) (Address, error)
    ValidateClinicMetadata(meta map[string]any) (normalized map[string]any, err error)
    FormatDocument(docType, normalized string) string

    // Políticas e metadados declarativos localizados para a UI
    SupportedPaymentMethods() []PaymentMethodSpec
    CompliancePolicy() CompliancePolicy
    ClientMetadata(locale string) ClientLocalizationMetadata
}

type NormalizedDocument struct {
    Type       string // ex.: "CPF", "CNPJ", "PASSPORT"
    Normalized string // ex.: "12345678901" ou "AR:AA123456"
    Formatted  string // ex.: "123.456.789-01" (usado em PDFs server-side)
}

type NormalizedLicense struct {
    Authority  string // ex.: "CRO", "RCDSO"
    Region     string // ex.: "SP", "ON" (opcional conforme país)
    Number     string // normalizado
    Formatted  string // ex.: "CRO-SP 12345"
}

type CompliancePolicy struct {
    RetentionYears                int    // usado no Object-Level Retention Lock WORM (ADR-0005)
    AgeOfMajority                 int    // ex.: 18 (BR/BO), 18 ou 19 (CA conforme província)
    PrivacyFramework              string // ex.: "LGPD", "PIPEDA", "HIPAA", "GENERIC"
    RequiresLicenseOnClinicalDocs bool
}
```

> **Casas decimais de moeda (`ISO 4217`):** `currency_minor_units` (ex.: `2` para `BRL`/`USD`/`CAD`/`BOB`, `0` para `CLP`/`PYG`) é resolvido na camada de plataforma via lookup padrão `ISO 4217` (`currency.MinorUnits(currencyCode)`), e **não** dentro de `CompliancePolicy` — pois uma clínica pode operar contas em mais de uma moeda (`RN-LOC-005`).

### 2.2. Erros Estruturados Traduzíveis (`ValidationError`)

Pacotes de país **não** devem retornar mensagens de erro *hardcoded* em um único idioma. Toda falha de validação deve retornar `*localization.ValidationError`, que o handler Huma v2 traduz para RFC 9457 (`422 INVALID_COUNTRY_DOCUMENT`):

```go
type ReasonCode string

const (
    ReasonUnsupportedDocType  ReasonCode = "UNSUPPORTED_DOC_TYPE"
    ReasonInvalidFormat       ReasonCode = "INVALID_FORMAT"
    ReasonInvalidLength       ReasonCode = "INVALID_LENGTH"
    ReasonInvalidCheckDigit   ReasonCode = "INVALID_CHECK_DIGIT"
    ReasonInvalidRegion       ReasonCode = "INVALID_REGION"
    ReasonInvalidPostalCode   ReasonCode = "INVALID_POSTAL_CODE"
    ReasonRequiredMetadata    ReasonCode = "REQUIRED_METADATA"
    ReasonUnknownMetadataKey  ReasonCode = "UNKNOWN_METADATA_KEY"
)

type ValidationError struct {
    Field      string            // ex.: "national_id", "license.region", "address.postal_code"
    ReasonCode ReasonCode        // traduzido via .arb no Flutter
    Params     map[string]string // ex.: {"doc_type": "CPF", "expected_length": "11"}
}
```

### 2.3. Interfaces de Capacidade Opcionais (Segregação de Interfaces — ISP) e Entrega Faseada

Recursos avançados ou com I/O ficam em interfaces opcionais separadas. No MVP, cada interface é implementada **de forma faseada na Sprint que a consome** (evitando inflar a Sprint 1 sem consumidores reais), e qualquer país novo pode entrar em produção implementando apenas `CountryPack` e adicionando extensões incrementalmente:

- **Sprint 1 (`US-01-06`, `US-02-01a`):** `CountryPack` núcleo (puro/sem I/O, incluindo `ValidateClinicMetadata`) + `GENERIC` + `MOD-LOC-BR` base + `PASSPORT`/`FOREIGN_ID` + lookup `ISO 4217`.
- **Sprint 2 (`US-02-01b`, `US-02-03`):** `PostalLookupProvider` (`US-02-01b`, exposto em `GET /api/v1/localization/postal-lookup`) + `MetadataSchemaValidator` (`US-02-03` para `dentist_profiles`, estendido depois para `service_items` em `EP-05` e `chart_of_accounts` em `EP-08`).
- **Sprint 6 (`EP-06`, `EP-07`):** `DentalNotationProvider` (conversão determinística do FDI canônico para Universal/ADA e Palmer no odontograma genérico) + `ControlledPrescriptionProvider` (2 vias ANVISA com bloqueio digital/PNG sem ICP-Brasil).
- **Sprint 7 (`EP-08`):** `AmountSpeller` (valor por extenso em recibos/comprovantes + aviso Receita Saúde PF no `MOD-LOC-BR`).
- **Release 2 (`EP-12` — `US-12-04`):** `TaxExportProvider` (`br-carne-leao` despesas dedutíveis + painel de conciliação Receita Saúde e `br-dmed`).

```go
// 1. Consulta externa/local de código postal (ex.: CEP/IBGE no Brasil)
type PostalLookupProvider interface {
    LookupPostalCode(ctx context.Context, postalCode string) (Address, error)
}

// 2. Exportações fiscais genéricas (tabela tax_exports + /api/v1/financial/tax-exports/{exportType}/*)
type TaxExportProvider interface {
    SupportedTaxExports() []TaxExportSpec // ex.: [{Code: "br-carne-leao", Scope: "INDIVIDUAL", Period: "MONTHLY"}]
    ValidateTaxExport(ctx context.Context, req TaxExportRequest) (TaxExportValidationResult, error)
    GenerateTaxExport(ctx context.Context, req TaxExportRequest) (TaxExportArtifact, error)
}

// 3. Regras de prescrição controlada (ex.: 2 vias ANVISA no MOD-LOC-BR)
type ControlledPrescriptionProvider interface {
    ControlledPrescriptionSpec() ControlledPrescriptionSpec
    ValidateControlledPrescription(req ControlledPrescriptionInput) error
}

// 4. Valor por extenso em recibos (RF-FIN-007)
type AmountSpeller interface {
    SpellAmount(minorUnits int64, currencyCode, locale string) (string, error)
}

// 5. Validação/normalização para metadados adicionais em JSONB
type MetadataSchemaValidator interface {
    ValidateDentistMetadata(meta map[string]any) (map[string]any, error)
    ValidateServiceFiscalMetadata(meta map[string]any) (map[string]any, error)
    ValidateChartTaxMetadata(meta map[string]any) (map[string]any, error)
}
```

---

## 3. Contrato Tipado de `ClientLocalizationMetadata` (OpenAPI 3.1 → Flutter)

Para manter tipagem forte de ponta a ponta no `swagger_parser` + `Freezed` (`ADR-0006`) — sem depender de `Map<String, dynamic>` genérico nas telas —, o objeto `localization` retornado em `POST /api/v1/auth/sessions`, `GET /api/v1/auth/me` e `GET /public/v1/localization/countries` segue esta estrutura declarativa:

```json
{
  "country_code": "BR",
  "module_code": "MOD-LOC-BR",
  "is_generic_fallback": false,
  "locale": "pt-BR",
  "supported_locales": ["pt-BR"],
  "currency_code": "BRL",
  "currency_minor_units": 2,
  "default_timezone": "America/Sao_Paulo",
  "paper_sizes": ["A4", "A5", "LETTERHEAD"],
  "tooth_notation": "FDI",
  "person_document_types": [
    {
      "code": "CPF",
      "label_key": "loc.br.doc.cpf",
      "fallback_label": "CPF",
      "mask": "###.###.###-##",
      "pattern": "^\\d{11}$",
      "is_default": true
    },
    {
      "code": "PASSPORT",
      "label_key": "loc.common.doc.passport",
      "fallback_label": "Passaporte",
      "requires_issuing_country": true,
      "is_default": false
    }
  ],
  "clinic_tax_id_types": [
    { "code": "CPF", "entity_type": "INDIVIDUAL", "label_key": "loc.br.doc.cpf", "fallback_label": "CPF", "mask": "###.###.###-##" },
    { "code": "CNPJ", "entity_type": "ORGANIZATION", "label_key": "loc.br.doc.cnpj", "fallback_label": "CNPJ", "mask": "##.###.###/####-##" }
  ],
  "license_schema": {
    "authority_default": "CRO",
    "authority_label_key": "loc.br.license.authority",
    "fallback_authority_label": "Conselho (CRO)",
    "region_required": true,
    "region_label_key": "loc.br.license.region",
    "fallback_region_label": "UF",
    "allowed_regions": ["AC", "AL", "AM", "AP", "BA", "CE", "DF", "ES", "GO", "MA", "MG", "MS", "MT", "PA", "PB", "PE", "PI", "PR", "RJ", "RN", "RO", "RR", "RS", "SC", "SE", "SP", "TO"]
  },
  "address_schema": {
    "postal_code_label_key": "loc.br.address.cep",
    "fallback_postal_code_label": "CEP",
    "postal_code_mask": "#####-###",
    "supports_postal_lookup": true,
    "state_label_key": "loc.br.address.state",
    "fallback_state_label": "Estado (UF)",
    "district_visible": true
  },
  "extra_clinic_fields": [
    { "key": "cnes", "type": "string", "label_key": "loc.br.clinic.cnes", "fallback_label": "CNES", "mask": "#######", "pattern": "^\\d{7}$", "max_length": 7, "required": false },
    { "key": "cro_cl", "type": "string", "label_key": "loc.br.clinic.cro_cl", "fallback_label": "CRO-CL / EPAO", "max_length": 32, "required": false },
    {
      "key": "tax_regime",
      "type": "enum",
      "label_key": "loc.br.clinic.tax_regime",
      "fallback_label": "Regime Tributário",
      "options": [
        { "value": "SIMPLES_NACIONAL", "label_key": "loc.br.tax_regime.simples_nacional", "fallback_label": "Simples Nacional" },
        { "value": "LUCRO_PRESUMIDO", "label_key": "loc.br.tax_regime.lucro_presumido", "fallback_label": "Lucro Presumido" },
        { "value": "LUCRO_REAL", "label_key": "loc.br.tax_regime.lucro_real", "fallback_label": "Lucro Real" },
        { "value": "AUTONOMO_PF", "label_key": "loc.br.tax_regime.autonomo_pf", "fallback_label": "Autônomo (PF)" }
      ],
      "required": false
    }
  ],
  "payment_methods": [
    { "code": "CASH", "label_key": "fin.payment.cash", "fallback_label": "Dinheiro" },
    { "code": "PIX", "label_key": "loc.br.payment.pix", "fallback_label": "PIX" },
    { "code": "BOLETO", "label_key": "loc.br.payment.boleto", "fallback_label": "Boleto" }
  ],
  "compliance": {
    "retention_years": 20,
    "age_of_majority": 18,
    "privacy_framework": "LGPD",
    "requires_license_on_clinical_docs": true
  },
  "capabilities": {
    "postal_lookup": true,
    "controlled_prescription": true,
    "reference_catalog_systems": ["TUSS"],
    "tax_exports": ["br-carne-leao"]
  }
}
```

> **Convenção de tradução no Flutter:** o frontend resolve `label_key` no `.arb` do idioma efetivo do usuário e usa `fallback_label` caso o `.arb` ainda não contenha aquela chave — garantindo degradação limpa ao introduzir um novo país antes de traduzir todos os idiomas.

---

## 4. Passo a Passo para Criar um Novo Módulo `MOD-LOC-<ISO>`

Use este roteiro sempre que adicionar suporte dedicado a um novo país (por exemplo, Bolívia `BO`, Canadá `CA` ou Portugal `PT`):

### Passo 1 — Especificação e Catálogo (`docs/`)
1. Cadastre o novo código no catálogo oficial em [01-visao-geral-e-arquitetura-modular.md](../especificacao-funcional/01-visao-geral-e-arquitetura-modular.md) e na matriz de dependências (dependência obrigatória de `MOD-CORE`).
2. Se o país possuir requisitos regulatórios próprios extensos (faturamento eletrônico, convênios locais, exportações fiscais), documente-os em um arquivo dedicado sob `docs/localizacao/` (ou seção dedicada) sem poluir os requisitos universais em `01..08`, e atualize `docs/README.md`.
3. Execute `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict`.

### Passo 2 — Estrutura do Pacote Go (`services/api/internal/modules/loc/<iso>/`)

```text
services/api/internal/modules/loc/ca/   # Exemplo ilustrativo para Canadá ("CA")
├── pack.go                             # Implementa localization.CountryPack
├── documents.go                        # Validação/normalização/formatação de documentos e licenças provinciais
├── address.go                          # Validação de código postal (A1A 1A1) e províncias
├── metadata.go                         # ClientMetadata(locale) suportando "en-CA" e "fr-CA"
├── tax_export.go                       # (Opcional) Implementa localization.TaxExportProvider
└── pack_test.go                        # Executa localization.RunCountryPackContractTests(t, NewPack())
```

1. Implemente `localization.CountryPack` em `pack.go` (puro/sem I/O) e apenas as interfaces de capacidade opcionais que façam sentido para o país.
2. Registre o novo pack explicitamente na raiz de composição (`services/api/cmd/api/`):
   ```go
   locRegistry.Register(locbr.NewPack())
   locRegistry.Register(locca.NewPack()) // exemplo
   ```
3. Confirme que **nenhum** módulo em `internal/modules/` importa `internal/modules/loc/...` (verificado pelo `depguard` em `services/api/.golangci.yml`).

### Passo 3 — Testes Obrigatórios (`ADR-0007`, `RN-LOC-003`)
1. Em `pack_test.go`, chame a suíte de contrato obrigatória:
   ```go
   func TestCanadaPackContract(t *testing.T) {
       localization.RunCountryPackContractTests(t, NewPack(), localization.ContractFixtures{
           ValidPersonDocs:   []localization.DocSample{/* ... */},
           InvalidPersonDocs: []localization.DocSample{/* ... */},
           ValidClinicTaxIDs: []localization.DocSample{/* ... */},
           ValidLicenses:     []localization.LicenseSample{/* ... */},
           ValidAddresses:    []localization.Address{/* ... */},
       })
   }
   ```
2. Valide explicitamente:
   - Todos os `SupportedLocales()` retornam `ClientMetadata(locale)` válido e completo;
   - `ValidateClinicMetadata` rejeita/remove chaves desconhecidas e normaliza valores;
   - `FormatDocument` produz saída determinística para `internal/platform/pdf`;
   - Se implementar `TaxExportProvider`, inclua testes de `403 MODULE_DISABLED` quando outro país estiver ativo e testes *golden file* do layout exportado.

### Passo 4 — Dados de Referência e Migrações (se aplicável)
- Se o país possuir tabela oficial de procedimentos odontológicos (ex.: `CDT`, `USC_LS`), adicione uma migration `goose` populando `procedure_reference_catalog` com `catalog_system` e `country_code` correspondentes — **sem criar novas tabelas específicas de país no núcleo**.
- Se o país possuir exportações fiscais, utilize a tabela genérica `tax_exports` (`country_code` + `export_type`), sem criar tabelas exclusivas no `MOD-FIN`.

### Passo 5 — Frontend Flutter (`apps/manager/`) e Onboarding (`apps/landing-page/`)
1. Regenere `docs/api/openapi.yaml` (caso novos enums/campos tipados tenham sido adicionados) e o cliente Dart via `swagger_parser` + `build_runner`.
2. Adicione ou complete as chaves `loc.<iso>.*` nos arquivos `.arb` suportados em `apps/manager/lib/l10n/` (e, se for um novo idioma como `es` ou `fr`, adicione o novo arquivo `.arb` correspondente).
3. Garanta nos *Widget Tests* que a alternância de localização via `PUT /api/v1/clinic/localization` atualiza formulários, máscaras, tamanhos de papel e exportações disponíveis sem reiniciar o app.
4. Na `apps/landing-page/`, verifique que o mapeamento de idioma do navegador → país padrão sugere o novo país quando aplicável, consumindo `GET /public/v1/localization/countries`.

---

## 5. Checklist de Pronto (DoD) para Pull Requests de Novos Países

- [ ] Catálogo de módulos e documentação atualizados + `validar_especificacao.py --strict` verde.
- [ ] `CountryPack` implementado em `services/api/internal/modules/loc/<iso>/` com registro explícito em `cmd/api` (zero `init()` / *blank imports*).
- [ ] Zero imports de `internal/modules/loc/...` em módulos de domínio (`golangci-lint run` com `depguard` verde).
- [ ] `RunCountryPackContractTests` + testes de capacidades opcionais passando em `go test -race ./...`.
- [ ] `ClientMetadata(locale)` testado em todos os `SupportedLocales()` e `FormatDocument` validado com `pdf.Renderer`.
- [ ] Zero strings de erro hardcoded em um único idioma (uso exclusivo de `ValidationError` + `ReasonCode`).
- [ ] `.arb` atualizado no Flutter (`dart format`, `flutter analyze`, `flutter test` verdes).
- [ ] Teste de integração validando alternância de região (`PUT /api/v1/clinic/localization`) preservando dados históricos e gravando evento em `audit_logs`.
