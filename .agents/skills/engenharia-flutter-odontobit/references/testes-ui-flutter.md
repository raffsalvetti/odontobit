# Testes de UI e Comportamento em Flutter (`apps/*`)

Guia alinhado à `ADR-0007` para testar telas, widgets, responsividade e estado em qualquer app Flutter sob `apps/*` com alto valor e baixa fragilidade.

---

## 1. O Que Testar (Comportamento > Cosmética)

Priorize testes que protejam **regras de negócio, contratos, acessibilidade e responsividade real**, em vez de engessar pixels cosméticos:

1. **Testes unitários (`test/` com `ProviderContainer` + `mocktail`):**
   - Notifiers/controllers, formatação regional agnóstica de país (`intl` + `CountryPack`), cálculos em *minor units* (`int`), interceptors HTTP (RFC 9457: `401`, `403`, `412`, `429`), limpeza de rascunhos no logout e guards de rota.
2. **Widget Tests comportamentais (`testWidgets`):**
   - **Degradação modular e RBAC (`apps/manager`):** comprovar que menus/botões de módulos opcionais (`MOD-FIN`, `MOD-SERV`, etc.) desaparecem quando desativados e que `READ_ONLY` bloqueia escrita mantendo leitura/exportação.
   - **Alternância regional / i18n (`ADR-0008`):** validar renderização de rótulos/moedas/máscaras diferentes sem hardcode de Brasil (ex.: `BR`/`BRL` vs. outro país ou fallback `GENERIC`).
   - **Fluxos de formulário e estados de UI:** carregamento, vazio, erro com retry, validação de campos obrigatórios e confirmação de alertas regulatórios (CID-10 desmarcado por padrão, alerta de alergia).
   - **Onboarding comercial (`apps/landing-page`):** pré-seleção por idioma, troca manual de país, validação de pré-cadastro e resumo de plano/módulos.

---

## 2. Testes Multi-Viewport (Responsividade Web/Desktop/Mobile)

Valide telas principais e shells adaptativos ao menos em **2 viewports** para detectar `RenderFlex overflow` e troca correta de navegação (`Drawer` vs. `NavigationRail`, 1 coluna vs. múltiplas colunas):

```dart
Future<void> pumpWithViewport(
  WidgetTester tester, {
  required Widget child,
  required Size size,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(child);
  await tester.pumpAndSettle();
}
```

- **Mobile compacto:** `Size(360, 800)` (piso exigido por `RNF-USA-001`).
- **Desktop/Web:** `Size(1440, 900)` (verifica `NavigationRail`, largura máxima e ausência de esticamento excessivo).
- **Falha automática de overflow:** o `WidgetTester` já falha automaticamente em erros de layout (`RenderFlex overflowed`); nunca silencie `FlutterError.onError` para esconder overflow.

---

## 3. Checagem de Acessibilidade em Widget Tests

Para componentes reutilizáveis e telas-chave, inclua verificação das diretrizes nativas do Flutter:

```dart
final handle = tester.ensureSemantics();
await expectLater(tester, meetsGuideline(textContrastGuideline));
await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
handle.dispose();
```

*(Aplique também `androidTapTargetGuideline` em telas/componentes que precisam garantir alvo mínimo de toque `48x48dp` para portabilidade Mobile.)*

---

## 4. Higiene, Rastreabilidade e Regra Anti-Regressão (`ADR-0007`)

- **Nomenclatura em fatias de Sprint:** preserve o prefixo `CA-NN` no nome do teste (`testWidgets('CA-01 ...', ...)` / `test('CA-02 ...', ...)`), mantendo rastreabilidade 1-para-1 com o Gherkin da fatia.
- **Proibido mascarar testes:** nunca adicione `skip: true`, comentários em asserções ou `pump()` cegos que escondam falhas reais.
- **Injeção limpa de dependências:** use `ProviderScope(overrides: [...])` e `InMemorySessionStorage` / mocks `mocktail` em `test/support/`, mantendo os testes 100% determinísticos e independentes de rede ou relógio do sistema.
- **Isolamento de timers:** prefira `tester.pump(duration)` controlado e encerre timers pendentes no `dispose()` para evitar erro de *"A Timer is still pending"* ao fim do teste.
