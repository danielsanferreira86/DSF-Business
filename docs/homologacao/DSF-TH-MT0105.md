# DSF-TH-MT0105 — Termo de Homologação Técnica do SqlClient e Cryptography

| Campo | Registro |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | MT.01.05 |
| Revisão | 1.0 |
| Data | 09/12/2026 |
| Responsável pelo aceite | Daniel Santos Ferreira |
| Situação | Encerrada definitivamente |

## 1. Objetivo e baseline

Modernizar as dependências mantendo .NET 10 e publicação framework-dependent pretendida. Baseline develop: `62f413ae369e150b5278672a9296226de84b2bc3`.

## 2. Alterações e resultados

SqlClient e SNI.runtime uniformizados em 8.0.0 e Cryptography.Pkcs em 10.0.15 nos dois projetos consumidores analisados. Removida a exceção SqlClient 6.1.3 do Migrator. Dapper 2.1.100, Npgsql (backend 10.0.4 e Migrator 10.0.0), SDK 10.0.404 e net10.0 preservados. Somente Directory.Packages.props foi alterado na implementação; migrations e fontes preservados.

Restore e build com ExitCode 0 e zero avisos técnicos detectados; auditoria NuGet em 12 projetos com zero vulnerabilidades reportadas; regressão 281/281, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico em cada provedor). Não somar suítes sobrepostas como testes distintos.

Azure.Identity, Azure.Core, Microsoft.Identity.Client, Microsoft.Identity.Client.Extensions.Msal, Microsoft.IdentityModel.JsonWebTokens, Microsoft.IdentityModel.Protocols.OpenIdConnect e Microsoft.IdentityModel.Tokens estão ausentes nos dois grafos analisados. PT009 encerrada formalmente no escopo homologado em 09/12/2026.

## 3. Evidências locais

- `_local/reports/MT0105-Baseline-20261209-110849.txt`
- `_local/reports/MT0105-Impactos-20261209-111103.txt`
- `_local/reports/MT0105-Validacao-20261209-111637.txt`
- `_local/reports/MT0105-Funcional-20261209-111937.txt`
- Inventários, TRX e auditoria JSON na pasta `MT0105-Validacao-20261209-111637` sob `_local/reports`; logs associados em `_local/logs`.

SHA256 da CPM preservado: `83DC7D40CC509B9C4058C158778228904033859A97ABBCB78C71D8D9E07B331C`. Escopo Git preservado, diff check aprovado, porta 5100 livre e variáveis sensíveis herdadas ausentes no controle final.

## 4. Limitações e pendências

A comparação integral dos grafos anterior e atual não foi realizada. A ausência dos sete pacotes não foi verificada em todos os projetos. A auditoria NuGet não substitui a auditoria de licenças e descontinuação da MT.01.09. A Suite Full é isolada e não comprova conectividade real da API, certificados, comportamento de timeouts ou pool em produção. O Migrator utiliza TrustServerCertificate=true, diferentemente do backend. TM08 (migration adicional bem-sucedida) permanece pendente em instância isolada; RepeatBaseline e TM04 (senha incorreta) não solicitados. Aplicação adicional e rollback reservados à MT.01.11. Azure e RT01–RT08 permanecem conforme seus registros. O relatório funcional contém codificação mista, mas os identificadores e resultados são legíveis; não houve repetição por esse motivo. Evidências individuais TRX/JSON não foram inspecionadas independentemente nesta revisão.

## 5. Parecer e aceite

Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria pré-publicação aprovada, commit `474734fae881fd08839aff11fb2559968b82fdf0`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. PT009 encerrada no escopo homologado. Evidência local: relatório local de encerramento MT0105. Próxima etapa prevista: MT.01.06 — Npgsql e Microsoft.Extensions.

## 6. Histórico

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 09/12/2026 | Emissão para revisão e aceite consolidado. |
| 1.0 | 09/12/2026 | Registro do aceite definitivo e encerramento Git. |
