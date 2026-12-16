# `US-01-06a` — Motor Núcleo de Localização (`CountryPack`, `GENERIC`, `MOD-LOC-BR` Base e Descoberta Pública)

- **Fatia:** `US-01-06a` (História-mãe: `US-01-06` | Épico: `EP-01` | Sprint 1 — Ordem `02/09`)
- **Branch sugerida:** `feat/us-01-06a-country-pack-nucleo`
- **Commit base:** `feat(localization): add CountryPack core, GENERIC, MOD-LOC-BR base and public discovery (US-01-06)`
- **Módulos:** `MOD-CORE`, `MOD-LOC-BR`
- **Rastreabilidade:** `RF-LOC-001`, `RF-LOC-002`, `RF-LOC-003`, `RF-LOC-004`, `RN-LOC-001`, `RN-LOC-003`, `RN-LOC-005`, `RN-LOC-006`, `RNF-USA-003`, `RNF-ARQ-001`, `ADR-0004`, `ADR-0007`, `ADR-0008`, `ADR-0009`
- **Documentos de referência:**
  - [Padrão Global de Execução por Fatias](../README.md)
  - [ADR-0008 — Arquitetura Global-Ready e Módulos de Localização](../../adr/0008-arquitetura-global-ready-e-modulos-de-localizacao.md)
  - [Guia e Template de Módulos de Localização](../../arquitetura/guia-modulos-localizacao.md)
  - [Contratos de API REST (MVP)](../../arquitetura/contratos-api-mvp.md)
  - [AGENTS.md — Backend Go](../../../services/api/AGENTS.md)

### Recorte Exato do PR (Entrega Faseada ISP)
- **Entra nesta fatia (Sprint 1):**
  - Pacote `services/api/internal/platform/localization/`:
    - Interface pura núcleo `CountryPack` (sem I/O), tipos de valor (`NormalizedDocument`, `NormalizedLicense`, `Address`, `CompliancePolicy`, `PaperSize`, `ToothNotation`, `PaymentMethodSpec`, `ClientLocalizationMetadata`).
    - Erros estruturados traduzíveis `*localization.ValidationError` + `ReasonCode` e mapeador para RFC 9457 (`422 INVALID_COUNTRY_DOCUMENT`), estendendo `platformhttp.ProblemDetail` em `services/api/internal/platform/http/server.go` (e em `docs/api/openapi.yaml`) com os campos opcionais `field`, `reason_code` e `params` (`omitempty`) para preservar tipagem forte sob `additionalProperties: false`.
    - `Registry` com registro explícito em `cmd/api` (proibido `init()` / *blank imports*) e resolução `Resolve(effectiveCountryCode, enabledModules)` com fallback automático para `GENERIC`.
    - Wrapper central `Service` interceptando `PASSPORT` e `FOREIGN_ID` com normalização `<ISO>:<NUM>` (`RF-LOC-004`, `RN-LOC-006`).
    - Pacote `GENERIC` embutido na plataforma.
    - Lookup padrão `ISO 4217` (`internal/platform/currency.MinorUnits(code)`) na plataforma (fora de `CompliancePolicy`).
    - Suíte reutilizável de contrato `RunCountryPackContractTests(t, pack, fixtures)` (`RN-LOC-003`) em pacote/arquivo importável (ex.: `internal/platform/localization/loctest/` ou `contract.go`, não em `*_test.go`, para permitir importação por `internal/modules/loc/br/pack_test.go`).
  - Pacote `services/api/internal/modules/loc/br/` (`MOD-LOC-BR` base):
    - Implementação completa do `CountryPack` núcleo: validação módulo 11 e formatação canônica de `CPF` e `CNPJ`, licença `CRO` + 27 `UF`s oficiais, validação de formato de `CEP` e endereço BR, `ValidateClinicMetadata` (`cnes`, `cro_cl`, `municipal_reg`, `state_reg`, `tax_regime`, `ibge_city_code`, com `extra_clinic_fields` em `ClientLocalizationMetadata` declarando aplicabilidade por `entity_type` para renderização sem hardcode na UI), `SupportedPaymentMethods` (`CASH`, `PIX`, `BOLETO`, etc.), `CompliancePolicy` (20 anos, maioridade 18, `LGPD`), `SupportedPaperSizes` (`A4`, `A5`, `LETTERHEAD`), `ToothNotation` (`FDI`) e `ClientMetadata("pt-BR")`.
  - Adaptador concreto *burst shield* em memória em `services/api/internal/platform/ratelimit/` implementando `ratelimit.Limiter` usando exclusivamente a biblioteca padrão Go (janela fixa/deslizante + relógio injetável para testes determinísticos, **zero novas dependências em `services/api/go.mod`**).
  - Endpoint público Huma v2 `GET /public/v1/localization/countries` (sem login, resolvendo países apenas via `localization.Registry` em memória — registrado incondicionalmente em `platformhttp.NewServer` com fallback seguro para `localization.NewRegistry()` quando `cmd/openapi-gen` invoca `ServerOptions{}` — protegido nesta fatia pelo *burst shield* local em memória de `internal/platform/ratelimit` e exportado em `docs/api/openapi.yaml`), incluindo `Retry-After` em `Access-Control-Expose-Headers` (`ETag, X-Request-Id, Retry-After`) em `services/api/internal/platform/http/server.go` para leitura cross-origin em respostas `429` no browser (`contratos-api-mvp.md` §2.2).
  - Endurecimento definitivo das regras **`depguard`** em `services/api/.golangci.yml` proibindo imports de `internal/modules/loc/...` tanto em `internal/modules/**` quanto em `internal/platform/**` (permitindo apenas `cmd/api/**` e arquivos de teste).
- **Não entra nesta fatia (entrega faseada `ADR-0008`):**
  - `MetadataSchemaValidator` (entra na Sprint 2 — `US-02-03` para `dentist_profiles.country_metadata_json`, estendido depois a `EP-05`/`EP-08`; a validação de `clinic_profiles` já entra nesta fatia via `CountryPack.ValidateClinicMetadata`) e `PostalLookupProvider` (entra na Sprint 3 — `US-02-01b`, via `GET /api/v1/localization/postal-lookup`).
  - `DentalNotationProvider` e `ControlledPrescriptionProvider` (entram na Sprint 6 — `EP-06`/`EP-07`).
  - `AmountSpeller` (entra na Sprint 7 — `EP-08`) e `TaxExportProvider` (entra na Release 2 — `EP-12`).
  - Camada distribuída `UNLOGGED TABLE rate_limit_buckets` do `ratelimit.Limiter` (entra com as migrations de banco na `03-US-01-01a`).
  - Endpoint autenticado `GET/PUT /api/v1/clinic/localization` e UI Flutter (entram na `07-US-01-06b`).

---

## 1. Objetivo

Entregar o motor agnóstico de localização do backend Go (`CountryPack` + `GENERIC` + `MOD-LOC-BR` base + `ISO 4217` + tratamento central de estrangeiros), blindado pela suíte de contrato obrigatória e por `depguard`, e expor o endpoint público `GET /public/v1/localization/countries` no contrato OpenAPI 3.1.

---

## 2. Regras de Negócio e Invariantes

- **Núcleo agnóstico e isolamento estático (`RF-LOC-001`, `ADR-0004`, `ADR-0008`):** nenhum pacote em `internal/modules/{core,patients,agenda,services,clinical,financial,reports}` pode importar `internal/modules/loc/...` (enforçado pelo `depguard` no `golangci-lint`).
- **Registro explícito sem `init()` (`guia-modulos-localizacao.md` §1.4):** pacotes de país são registrados exclusivamente na raiz de composição (`cmd/api`) via `registry.Register(...)`.
- **Fallback automático `GENERIC` (`RN-LOC-001`, `RN-LOC-005`):** se o `country_code` efetivo (`coalesce(unit, tenant)`) não tiver pacote registrado **ou** se o respectivo `MOD-LOC-<ISO>` não estiver habilitado no mapa `enabledModules`, `Registry.Resolve` retorna `GENERIC` (`is_generic_fallback = true`) sem erro.
- **Pacientes estrangeiros centralizados (`RF-LOC-004`, `RN-LOC-006`):** `localization.Service` trata `PASSPORT` e `FOREIGN_ID` antes de delegar ao `CountryPack`, exigindo país emissor (`ISO 3166-1 alpha-2`) e normalizando como `<ISO>:<NUM>` (maiúsculo, sem espaços/símbolos) para impedir falsas colisões entre nacionalidades distintas.
- **Erros traduzíveis sem hardcode de idioma (`guia-modulos-localizacao.md` §2.2):** toda falha de validação retorna `*localization.ValidationError{Field, ReasonCode, Params}`, nunca texto livre hardcoded em um único idioma; na API mapeia para RFC 9457 `422 INVALID_COUNTRY_DOCUMENT`.
- **Casas decimais de moeda na plataforma (`ADR-0008`):** `currency.MinorUnits(code)` resolve `ISO 4217` independentemente do `CountryPack` (ex.: `BRL`/`USD`/`CAD`/`BOB` → `2`, `CLP`/`PYG` → `0`).
- **Capacidades derivadas dinamicamente por *type assertion* (`ADR-0008`, `guia-modulos-localizacao.md` §2.3):** o bloco `capabilities` (e `address_schema.supports_postal_lookup`) de `ClientLocalizationMetadata` **nunca** deve ser hardcoded para capacidades ISP; `postal_lookup`, `controlled_prescription` e `tax_exports` são preenchidos inspecionando as interfaces ISP efetivamente implementadas pelo pack (`_, ok := pack.(PostalLookupProvider)` etc.), resultando em `postal_lookup: false`, `address_schema.supports_postal_lookup: false`, `controlled_prescription: false` e `tax_exports: []` nesta fatia da Sprint 1, enquanto `reference_catalog_systems` é declarativo do pack (`["TUSS"]` no `MOD-LOC-BR` e `[]` no `GENERIC`).
- **Descoberta pública em memória + *burst shield* (`ADR-0008`, `ADR-0009`):** `GET /public/v1/localization/countries` resolve países exclusivamente a partir do `localization.Registry` em memória (sem consulta ao PostgreSQL), passando pela interface `ratelimit.Limiter` (nesta fatia com o *burst shield* em memória; a camada distribuída `UNLOGGED` será plugada na `03-US-01-01a`).
- **Suíte de contrato obrigatória (`RN-LOC-003`):** tanto `GENERIC` quanto `MOD-LOC-BR` devem passar em `RunCountryPackContractTests`.

---

## 3. Casos de Borda Obrigatórios

1. **CPF e CNPJ com todos os dígitos repetidos:** `000.000.000-00`..`999.999.999-99` e `00.000.000/0000-00`..`99.999.999/9999-99` rejeitados com `ReasonInvalidCheckDigit` → `CA-02`, `CA-03`.
2. **Entrada com pontuação vs. apenas dígitos:** `529.982.247-25` e `52998224725` normalizam para `52998224725` e formatam para `529.982.247-25` → `CA-02`.
3. **Incompatibilidade `entity_type` × `tax_id_type` no `MOD-LOC-BR`:** `CNPJ` para `INDIVIDUAL` ou `CPF` para `ORGANIZATION` retornam `ReasonUnsupportedDocType` → `CA-03`.
4. **Licença `CRO` inválida:** UF fora das 27 unidades federativas oficiais (ex.: `XX`) → `ReasonInvalidRegion`; número vazio ou não numérico → `ReasonInvalidFormat` → `CA-04`.
5. **Endereço e `CEP` no `MOD-LOC-BR`:** `CEP` válido com ou sem hífen normaliza para 8 dígitos; `CEP` fora de formato retorna `ReasonInvalidPostalCode`; UF inválida retorna `ReasonInvalidRegion` → `CA-05`.
6. **Chaves desconhecidas em `ValidateClinicMetadata`:** campo não declarado (ex.: `{"campo_invalido": "bar"}`) falha com `ReasonUnknownMetadataKey` → `CA-06`.
7. **Estrangeiros (`PASSPORT` e `FOREIGN_ID`):** mesmo número em países distintos (`AR` vs. `UY`) produz chaves distintas (`AR:AA123456` vs. `UY:AA123456`); ausência de país emissor ou código ISO inválido (`"99"`) retorna `ValidationError` em `issuing_country` → `CA-07`, `CA-08`.
8. **Fallback `GENERIC` quando módulo BR desabilitado ou país sem pacote:** `BR` com `MOD-LOC-BR: false` e `BO` sem pacote retornam `GENERIC` (`is_generic_fallback = true`) → `CA-01`.
9. **Lookup `ISO 4217`:** moedas com `0` casas (`CLP`, `PYG`, `JPY`), `2` casas (`BRL`, `USD`, `CAD`, `BOB`) e código inexistente (`ZZZ`) → `CA-09`.
10. **`ClientMetadata(locale)` com locale não suportado:** `ClientMetadata("fr-CA")` no `MOD-LOC-BR` degrada para `"pt-BR"` sem panic nem campos obrigatórios vazios → `CA-11`.
11. **Mapeamento HTTP RFC 9457 e *burst shield* na rota pública:** `*localization.ValidationError` vira `422 INVALID_COUNTRY_DOCUMENT` (`CA-12`); rajada em `/public/v1/localization/countries` retorna `429 RATE_LIMIT_EXCEEDED` com `Retry-After` (`CA-14`).
12. **Isolamento de pacote (`depguard` — check estático no DoD):** `golangci-lint run` falha se qualquer módulo em `internal/modules/` importar `internal/modules/loc/...` → verificado no DoD (Seção 5).

---

## 4. Critérios de Aceite (Gherkin)

```gherkin
# language: pt
Funcionalidade: Motor núcleo de localização (CountryPack, GENERIC, MOD-LOC-BR base) e descoberta pública
  Como plataforma global-ready do OdontoBit
  Quero isolar regras regionais atrás do contrato CountryPack com fallback automático GENERIC e descoberta pública
  Para suportar clínicas brasileiras via MOD-LOC-BR sem acoplar o núcleo nem travar outros países

  Regra: Resolução determinística no Registry e fallback automático para GENERIC

    @unit @modular
    Esquema do Cenário: CA-01 — Registry.Resolve seleciona o pacote do país ou degrada para GENERIC
      Dado um Registry com "GENERIC" embutido e "MOD-LOC-BR" registrado explicitamente
      Quando resolvo o país efetivo "<pais>" com "MOD-LOC-BR" em estado "<estado_br>"
      Então o pacote retornado deve ter CountryCode "<esperado_pais>" e ModuleCode "<esperado_modulo>"
      E o campo "is_generic_fallback" dos metadados deve ser <fallback>

      Exemplos:
        | pais | estado_br    | esperado_pais | esperado_modulo | fallback |
        | BR   | habilitado   | BR            | MOD-LOC-BR      | false    |
        | BR   | desabilitado | GENERIC       |                 | true     |
        | BO   | habilitado   | GENERIC       |                 | true     |

  Regra: Validação, normalização e formatação canônica no MOD-LOC-BR

    @unit
    Esquema do Cenário: CA-02 — Validação e formatação de documento pessoal no MOD-LOC-BR
      Dado o pacote "MOD-LOC-BR" ativo
      Quando valido o documento pessoal do tipo "<tipo>" com valor "<entrada>"
      Então o resultado deve ser "<status>"
      E quando válido a chave normalizada deve ser "<normalizado>" e a formatada "<formatado>"
      E quando inválido deve retornar ValidationError com ReasonCode "<reason>"

      Exemplos:
        | tipo | entrada        | status   | normalizado | formatado      | reason               |
        | CPF  | 529.982.247-25 | valido   | 52998224725 | 529.982.247-25 |                      |
        | CPF  | 52998224725    | valido   | 52998224725 | 529.982.247-25 |                      |
        | CPF  | 111.111.111-11 | invalido |             |                | INVALID_CHECK_DIGIT  |
        | CPF  | 12345          | invalido |             |                | INVALID_LENGTH       |
        | SSN  | 123-45-6789    | invalido |             |                | UNSUPPORTED_DOC_TYPE |

    @unit
    Esquema do Cenário: CA-03 — Validação de documento fiscal da clínica (entity_type x tax_id_type) no MOD-LOC-BR
      Dado o pacote "MOD-LOC-BR" ativo
      Quando valido o tax_id do tipo "<tipo>" com valor "<entrada>" para entidade "<entidade>"
      Então o resultado deve ser "<status>"
      E quando válido a chave normalizada deve ser "<normalizado>" e a formatada "<formatado>"
      E quando inválido deve retornar ValidationError com ReasonCode "<reason>"

      Exemplos:
        | entidade     | tipo | entrada            | status   | normalizado    | formatado          | reason               |
        | ORGANIZATION | CNPJ | 11.222.333/0001-81 | valido   | 11222333000181 | 11.222.333/0001-81 |                      |
        | ORGANIZATION | CNPJ | 11.111.111/1111-11 | invalido |                |                    | INVALID_CHECK_DIGIT  |
        | INDIVIDUAL   | CPF  | 529.982.247-25     | valido   | 52998224725    | 529.982.247-25     |                      |
        | INDIVIDUAL   | CNPJ | 11.222.333/0001-81 | invalido |                |                    | UNSUPPORTED_DOC_TYPE |
        | ORGANIZATION | CPF  | 529.982.247-25     | invalido |                |                    | UNSUPPORTED_DOC_TYPE |

    @unit
    Esquema do Cenário: CA-04 — Validação e formatação de licença profissional CRO no MOD-LOC-BR
      Dado o pacote "MOD-LOC-BR" ativo
      Quando valido a licença profissional com autoridade "CRO", região "<uf>" e número "<numero>"
      Então o resultado deve ser "<status>"
      E quando válida a licença formatada deve ser "<formatada>"
      E quando inválida deve retornar ValidationError com ReasonCode "<reason>"

      Exemplos:
        | uf | numero | status   | formatada    | reason         |
        | SP | 12345  | valido   | CRO-SP 12345 |                |
        | XX | 12345  | invalido |              | INVALID_REGION |
        | SP | ABC    | invalido |              | INVALID_FORMAT |
        | SP |        | invalido |              | INVALID_FORMAT |

    @unit
    Esquema do Cenário: CA-05 — Validação e normalização de endereço e CEP no MOD-LOC-BR
      Dado o pacote "MOD-LOC-BR" ativo
      Quando valido um endereço brasileiro com CEP "<cep>" e UF "<uf>"
      Então o resultado deve ser "<status>"
      E quando válido o CEP normalizado deve ser "<cep_normalizado>"
      E quando inválido deve retornar ValidationError com ReasonCode "<reason>"

      Exemplos:
        | cep       | uf | status   | cep_normalizado | reason              |
        | 01310-100 | SP | valido   | 01310100        |                     |
        | 01310100  | SP | valido   | 01310100        |                     |
        | 1234      | SP | invalido |                 | INVALID_POSTAL_CODE |
        | 01310-100 | XX | invalido |                 | INVALID_REGION      |

    @unit
    Esquema do Cenário: CA-06 — ValidateClinicMetadata aceita chaves oficiais e rejeita chaves desconhecidas
      Dado o pacote "MOD-LOC-BR" ativo
      Quando valido metadados de clínica no cenário "<cenario>"
      Então o resultado deve ser "<status>"
      E quando válido os valores das 6 chaves oficiais ("cnes", "cro_cl", "municipal_reg", "state_reg", "tax_regime", "ibge_city_code") devem ser normalizados
      E quando inválido deve retornar ValidationError com ReasonCode "<reason>"

      Exemplos:
        | cenario                             | status   | reason               |
        | seis_chaves_oficiais_validas        | valido   |                      |
        | chave_desconhecida_campo_invalido   | invalido | UNKNOWN_METADATA_KEY |

  Regra: Tratamento centralizado de documentos estrangeiros (PASSPORT e FOREIGN_ID)

    @unit
    Esquema do Cenário: CA-07 — localization.Service normaliza PASSPORT e FOREIGN_ID com prefixo ISO sem colisão
      Dado o serviço central "localization.Service" operando sobre "<pacote>"
      Quando valido o documento estrangeiro do tipo "<tipo>" número "<numero>" com país emissor "<emissor>"
      Então a chave normalizada deve ser "<esperado>"

      Exemplos:
        | pacote     | tipo       | numero     | emissor | esperado    |
        | MOD-LOC-BR | PASSPORT   | aa-123 456 | AR      | AR:AA123456 |
        | MOD-LOC-BR | PASSPORT   | aa-123 456 | UY      | UY:AA123456 |
        | GENERIC    | FOREIGN_ID | id-98.765  | BO      | BO:ID98765  |

    @unit
    Esquema do Cenário: CA-08 — Documentos estrangeiros sem país emissor ou com ISO inválido são rejeitados
      Dado o serviço central "localization.Service" operando sobre "MOD-LOC-BR"
      Quando valido o documento estrangeiro do tipo "<tipo>" número "AA123456" com país emissor "<emissor>"
      Então deve retornar ValidationError com campo "issuing_country" e ReasonCode "INVALID_FORMAT"

      Exemplos:
        | tipo       | emissor |
        | PASSPORT   |         |
        | PASSPORT   | 99      |
        | FOREIGN_ID |         |

  Regra: Lookup ISO 4217 na plataforma e suíte obrigatória de contrato CountryPack

    @unit
    Esquema do Cenário: CA-09 — Lookup ISO 4217 resolve casas decimais independente do CountryPack
      Dado a tabela padrão "ISO 4217" da plataforma
      Quando consulto "currency.MinorUnits" para o código "<moeda>"
      Então o resultado deve ser "<status>" com <casas> casas decimais quando válido

      Exemplos:
        | moeda | status   | casas |
        | BRL   | valido   | 2     |
        | USD   | valido   | 2     |
        | CAD   | valido   | 2     |
        | BOB   | valido   | 2     |
        | CLP   | valido   | 0     |
        | PYG   | valido   | 0     |
        | JPY   | valido   | 0     |
        | ZZZ   | invalido | 0     |

    @unit
    Cenário: CA-10 — Suíte RunCountryPackContractTests aprovada por GENERIC e MOD-LOC-BR com capabilities dinâmicas
      Dado a suíte reutilizável "RunCountryPackContractTests"
      Quando executo a suíte para "GENERIC" e para "MOD-LOC-BR"
      Então todos os contratos de documentos, licenças, endereços, FormatDocument, ValidateClinicMetadata e ClientMetadata devem passar
      E "MOD-LOC-BR" deve declarar CompliancePolicy com RetentionYears = 20, AgeOfMajority = 18 e PrivacyFramework = "LGPD"
      E "MOD-LOC-BR" deve declarar ToothNotation = "FDI" e SupportedPaperSizes contendo "A4", "A5" e "LETTERHEAD"
      E o bloco "capabilities" de "MOD-LOC-BR" deve derivar por type assertion retornando postal_lookup = false, controlled_prescription = false, tax_exports vazio e reference_catalog_systems = ["TUSS"] na Sprint 1 (e [] no "GENERIC")

    @unit
    Cenário: CA-11 — ClientMetadata degrada deterministicamente para DefaultLocale em locale não suportado
      Dado o pacote "MOD-LOC-BR" com DefaultLocale "pt-BR"
      Quando solicito "ClientMetadata" para o locale não suportado "fr-CA"
      Então deve retornar metadados completos no locale "pt-BR" sem panic e sem campos obrigatórios vazios

  Regra: Mapeamento RFC 9457 e endpoint público de descoberta de países

    @http-contract
    Cenário: CA-12 — Mapeador HTTP converte ValidationError em RFC 9457 422 INVALID_COUNTRY_DOCUMENT
      Dado um erro "*localization.ValidationError" com campo "national_id", ReasonCode "INVALID_CHECK_DIGIT" e Params {"doc_type": "CPF"}
      Quando o mapeador HTTP do Huma v2 converte o erro em resposta
      Então o status HTTP deve ser 422 com Content-Type "application/problem+json"
      E o corpo deve conter "code = INVALID_COUNTRY_DOCUMENT", "field = national_id", "reason_code = INVALID_CHECK_DIGIT" e "params.doc_type = CPF"

    @http-contract
    Cenário: CA-13 — GET /public/v1/localization/countries retorna pacotes tipados em memória sem exigir login
      Dado o servidor API com "GENERIC" e "MOD-LOC-BR" registrados em memória e sem dependência de consulta ao PostgreSQL
      Quando uma requisição GET sem token é enviada para "/public/v1/localization/countries"
      Então o status HTTP deve ser 200
      E a resposta deve listar os pacotes disponíveis incluindo "BR" ("MOD-LOC-BR") e "GENERIC"
      E o item "BR" deve conter "currency_code = BRL", "currency_minor_units = 2", "default_timezone", "locale", "supported_locales", "paper_sizes", "tooth_notation = FDI", "person_document_types" (incluindo "CPF" e "PASSPORT"), "clinic_tax_id_types", "extra_clinic_fields" (declarando aplicabilidade por "entity_type"), "license_schema", "address_schema", "payment_methods", "compliance" e "capabilities"

    @http-contract @security
    Cenário: CA-14 — Burst shield local limita rajadas abusivas em GET /public/v1/localization/countries
      Dado o burst shield local em memória configurado com limite baixo de teste para "/public/v1/localization/countries"
      Quando um mesmo IP envia requisições consecutivas excedendo o limite configurado
      Então a requisição excedente deve receber status HTTP 429 em "application/problem+json"
      E o corpo deve conter "code = RATE_LIMIT_EXCEEDED" e a resposta deve incluir o cabeçalho "Retry-After"
      E uma requisição preflight CORS autorizada deve expor "ETag", "X-Request-Id" e "Retry-After" em "Access-Control-Expose-Headers"
```

---

## 5. Definition of Done (DoD) e Evidência do Agente

### Verificação Automatizada
- [ ] Todos os cenários `CA-01..CA-14` implementados 1-para-1 como testes automatizados (ciclo *Contract → Red → Green* sem `t.Skip` nem relaxamento de asserções).
- [ ] `CountryPack` núcleo, `ValidationError`, `Service` (`PASSPORT`/`FOREIGN_ID`), `GENERIC`, `currency.MinorUnits`, `internal/modules/loc/br`, adaptador *burst shield* em memória em `internal/platform/ratelimit` (stdlib, zero nova dependência em `go.mod`), extensão de `platformhttp.ProblemDetail` (`field`/`reason_code`/`params`) e `GET /public/v1/localization/countries` implementados.
- [ ] `RunCountryPackContractTests` executando e passando para `GENERIC` e `MOD-LOC-BR`.
- [ ] Regras `depguard` ativas em `services/api/.golangci.yml` cobrindo `internal/modules/**` e `internal/platform/**` com o `<module-path>` real do `go.mod`, passando limpo em `golangci-lint run` (e validado que um import de `internal/modules/loc/br` fora de `cmd/api` falha no linter).
- [ ] `docs/api/openapi.yaml` atualizado com `/public/v1/localization/countries`, `ClientLocalizationMetadata` tipado e campos opcionais de `ProblemDetail` (`field`/`reason_code`/`params`); `go run ./cmd/openapi-gen --check` e `go test -race ./...` verdes.
- [ ] Zero `init()` / *blank imports* e zero literais de país fora de `internal/modules/loc/br`.
- [ ] `python3 .agents/skills/especificacao-odontobit/scripts/validar_especificacao.py --strict` passa com saída `0`.

### Evidência Obrigatória no Resumo do PR
- [ ] Resumo do diff de `docs/api/openapi.yaml` (rota `/public/v1/localization/countries` e schema `ClientLocalizationMetadata`).
- [ ] Tabela `CA-01..CA-14` → arquivo e nome exato do subteste (`Red` confirmado → `Green`).
- [ ] Saída verde de `golangci-lint run`, `go test -race ./...` e `go run ./cmd/openapi-gen --check`.
- [ ] **Guia de Revisão Go (HITL)** conforme Seção 6 de [services/api/AGENTS.md](../../../services/api/AGENTS.md).

---

## 6. Checklist de Validação Humana (HITL — 3 a 5 min)

- [ ] Revisar `ClientLocalizationMetadata` no diff de `docs/api/openapi.yaml` garantindo tipagem forte para `swagger_parser` (sem `additionalProperties` solto nos campos canônicos) e `capabilities` derivadas por *type assertion*.
- [ ] Com a API local rodando (`make api-run`), executar `curl -s http://localhost:8080/public/v1/localization/countries | jq` e conferir os metadados de `BR` e `GENERIC`.
- [ ] Inspecionar [services/api/.golangci.yml](../../../services/api/.golangci.yml) confirmando que `depguard` bloqueia `internal/modules/loc/...` fora de `cmd/api`.
- [ ] Conferir que nenhum arquivo de `internal/modules/` (exceto `loc/br`) contém literais de `CPF`, `CNPJ`, `CRO` ou `BR`.
