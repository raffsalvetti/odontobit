# ADR-0005 — Armazenamento em Cloud Storage (Signed URLs) e Geração Server-Side de PDFs Imutáveis

- **Status:** Aceito
- **Data:** 2026-12-03
- **Requisitos Relacionados:** `RF-CLI-003`, `RN-CLI-001`, `RF-PAC-006`, `RF-DOC-001`, `RF-DOC-002`, `RF-DOC-004`, `RF-DOC-005`, `RF-DOC-007`, `RF-DOC-008`, `RF-DOC-009`, `RF-DOC-010`, `RF-FIN-007`, `RNF-SEG-002`, `RNF-LEG-001`, `MOD-CORE`, `MOD-PAC`, `MOD-CLIN`, `MOD-FIN`, `EP-07`, `US-07-05`

---

## Contexto

O OdontoBit manipula arquivos sensíveis de saúde e documentos com valor médico-legal e fiscal: anexos de pacientes, exames externos, logomarcas, assinaturas digitalizadas e PDFs emitidos (receitas simples e de controle especial 2 vias, atestados, solicitações de exames, declarações, orçamentos e recibos odontológicos). Esses artefatos exigem:
- criptografia em repouso (`RNF-SEG-002`) e isolamento estrito por tenant (`RNF-SEG-001`);
- guarda legal mínima de 20 anos e imutabilidade pós-emissão (`RF-DOC-009`, `RN-CLI-001`, `RNF-LEG-001`);
- preparação limpa para assinatura digital qualificada ICP-Brasil (A1/A3) na Release 2 (`RF-DOC-008`).

## Decisão

1. **Google Cloud Storage (GCS) privado como repositório único de arquivos:**
   - Buckets privados em `southamerica-east1` com acesso público bloqueado (*Public Access Prevention enforced*) e criptografia em repouso (AES-256 gerenciado pelo Google, com opção de CMEK via Cloud KMS em planos Enterprise).
   - Organização lógica estrita por tenant:
     - `tenants/{tenant_id}/branding/` (logomarcas e assets da clínica)
     - `tenants/{tenant_id}/patients/{patient_id}/attachments/{attachment_id}` (anexos e exames externos)
     - `tenants/{tenant_id}/documents/{document_id}.pdf` (PDFs clínicos/fiscais imutáveis emitidos)
   - **Acesso exclusivo via Signed URLs V4 de curta duração (ex.: 5 a 15 minutos):** o cliente nunca possui credenciais diretas do GCS. Para fazer upload ou download, o `apps/manager/` solicita ao backend Go, que valida tenant, módulo ativo, permissão RBAC (`sigilo clínico` quando aplicável) e registra auditoria antes de emitir a URL assinada (ou stream seguro).
   - Versionamento de objetos e política de retenção/arquivamento (*Lifecycle* para classes mais econômicas após inatividade longa) configurados para suportar a guarda legal de 20 anos.
2. **Geração Server-Side de PDFs Imutáveis no Backend Go (in-process, baixa latência e mínimo custo):**
   - Todos os documentos clínicos e recibos oficiais (`RF-DOC-001..010`, `RF-FIN-007`) são renderizados diretamente **em memória (*in-process*) no próprio binário Go** usando biblioteca nativa leve (ex.: **`maroto/v2` sobre `gofpdf`/`go-pdf/fpdf`**) encapsulada atrás da interface `internal/platform/pdf.Renderer`, com fontes TrueType licenciadas embarcadas via `go:embed`.
   - Essa abordagem elimina *spawn* de subprocessos ou navegadores *headless*, mantendo geração típica em **1–5 ms por PDF**, baixíssimo consumo de RAM/CPU e **custo monetário mínimo no Cloud Run** (mantendo instâncias com 256–512 MiB sem serviços auxiliares).
   - A renderização combina o snapshot dos dados da clínica, do profissional (nome, CRO/UF, assinatura) e do paciente no instante da emissão (`RN-CLI-001`).
   - Ao emitir um documento:
     1. O backend gera o PDF nos layouts suportados (**A4**, **A5** ou **papel timbrado** sem cabeçalho).
     2. Calcula o **hash SHA-256** do arquivo gerado e embute um **QR Code de verificação de autenticidade** apontando para o endpoint público `GET /public/v1/documents/verify/{verificationCode}` (respaldado pela tabela dedicada `document_verifications`, sem expor dados clínicos sigilosos).
     3. Grava o PDF de forma imutável no GCS (`tenants/{tenant_id}/documents/{document_id}.pdf`), registra metadados + `sha256` + snapshot JSON na tabela imutável (`clinical_documents` ou `financial_receipts`) e grava o espelho mínimo público em `document_verifications`.
     4. Reimpressões posteriores devolvem o PDF original arquivado (ou cópia marcada como *2ª via* quando aplicável), sem jamais recompor o documento com dados alterados posteriormente.

## Alternativas Consideradas

- **Opção A — Geração de PDFs no cliente Flutter (`pdf` package) com upload posterior:** descartada porque permite divergência visual entre navegadores/plataformas, abre brecha para adulteração do PDF antes do upload e impede assinatura digital server-side com certificado A1 na Release 2.
- **Opção B — Firebase Storage com Security Rules no cliente:** descartada porque duplicaria regras complexas de RBAC e sigilo odontológico fora do backend Go e dificultaria auditoria centralizada de leitura/download de prontuários (`RF-AUD-005`).
- **Opção C — Headless Chrome / Puppeteer / Gotenberg no Cloud Run:** descartada por exigir containers pesados (> 500 MB), elevado consumo de RAM/CPU por renderização e maior *cold start*, inflando o custo mensal de Cloud Run.
- **Opção D — Typst CLI embarcado no container Go:** alternativa tecnicamente excelente para tipografia complexa, mas mantida apenas como evolução opcional atrás da interface `pdf.Renderer` caso relatórios futuros exijam diagramação editorial avançada; no MVP, a biblioteca Go nativa *in-process* evita *fork/exec* e reduz ainda mais latência e custo de memória.

## Consequências

- **Positivas:** garantia criptográfica de integridade (SHA-256), fidelidade absoluta aos requisitos médico-legais (`RF-DOC-009`, `RN-CLI-001`), zero credenciais de storage expostas no browser e base pronta para assinatura PAdES/ICP-Brasil na Release 2 e armazenamento DICOM na Release 4 (`MOD-PER`).
- **Trade-offs / Atenções:** o backend assume o custo de CPU/memória para renderização de PDFs (baixo em Go/Cloud Run para documentos clínicos) e precisa incluir as fontes licenciadas necessárias na imagem do container para garantir renderização determinística.
