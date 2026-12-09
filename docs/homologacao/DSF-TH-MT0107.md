# DSF-TH-MT0107 — Termo de Homologação Técnica da infraestrutura de testes

| Campo | Registro |
|---|---|
| Projeto | DSF Business Starter Kit |
| Revisão | 1.0 |
| Data | 09/12/2026 |
| Responsável pelo aceite | Daniel Santos Ferreira |
| Situação | Aceite técnico .01–.10 registrado; infraestrutura versionada em ea8bbf9. Consolidação documental nesta entrega. |

## 1. Baseline e escopo

Branch develop, HEAD `2b59132f25aa71472aeb99d74f40dd426d64bb26`. Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1 nos quatro projetos de testes; TestHost, ObjectModel e Microsoft.CodeCoverage 18.13.0 transitivos. SDK 10.0.404, net10.0, VSTest, xUnit 2.9.3 e runners preservados. Restore e build 12/12, regressão 281/281, quatro TRX e quatro Cobertura únicos, integridade pós-instrumentação 24/24, Full 29/29 e Migrator TEST 6/6. RT01 encerrada por não reprodução, sem causa histórica conclusiva; reabrir se recorrente. Auditoria NuGet sem vulnerabilidades reportadas; auditoria ampliada e publicação Azure pendentes.

## 2. Alterações e grafo

Seis arquivos técnicos: CPM, quatro csproj de testes e novo runsettings. Collector direto nos quatro projetos, PrivateAssets=all, IncludeAssets preservando runtime, build, native, contentfiles e analyzers. Grafo: 230 → 228 ocorrências, 337 → 333 arestas, 60 → 59 IDs distintos. Newtonsoft.Json 13.0.3 removido transitivamente dos quatro projetos; compilação e regressão aprovadas. Sem alteração de migrations ou scripts oficiais.

## 3. Homologações

| Etapa | Resultado |
|---|---|
| .01–.05 | Baseline, inventário, compatibilidade, impactos e decisão B aceitos |
| .06 | Atualização controlada, seis arquivos |
| .07 | Restore e auditoria 12 projetos, zero vulnerabilidades reportadas |
| .08 | Build Debug 12/12, zero avisos/erros, 27,97 s |
| .09 | 281/281, quatro TRX, quatro XML únicos, F05 aprovado, 24 hashes de assemblies preservados |
| .10 | Full 29/29, Migrator TEST 6/6, 63/63 conferências de hashes, porta 5100 livre nas três verificações |

## 4. Baseline de cobertura

| Projeto de testes | Linhas | Ramificações |
|---|---:|---:|
| API.Tests | 346/802 (43,14%) | 65/148 (43,92%) |
| Core.Domain.Tests | 99/103 (96,12%) | 13/14 (92,86%) |
| Core.Infrastructure.Tests | 591/723 (81,74%) | 125/144 (86,81%) |
| DatabaseMigrator.Tests | 49/325 (15,08%) | 35/232 (15,09%) |

Sem média global, sem limiar mínimo. Cobertura externa parcial; não equivale à homologação funcional integral.

## 5. Ocorrências e RT01

Restore: executor auxiliar falhou ao acessar propriedade frameworks opcional do JSON sem vulnerabilidades; complemento somente leitura, sem repetir restore. Regressão: oito XML físicos, quatro originais e quatro cópias idênticas anexadas aos TRX; contagem corrigida por revisão de evidências, sem repetir testes. RT01 encerrada por aceite de 09/12/2026: advertência não reproduzida na regressão instrumentada, Full e Migrator; causa histórica não comprovada, reabrir se recorrente.

## 6. Evidências locais

- `MT0107-Restore-20261209-160158-8d4f8d29.zip` — SHA-256 `3A07FA8DBB24359DB48693AA83A1D8E8AA3421433795987C93FB52DC6778F272`
- `MT0107-Regressao-20261209-161244-78318ebc.zip` — SHA-256 `220659A3D515230D07270F3753BC739E21FA2AB6AFA567FCB732182307715047`
- `MT0107-Funcional-20261209-161710-f7d4f828.zip` — SHA-256 `0D0821FE20032CBB83338D26EB6CE3BF5CE414C9C5B6A1E8F6EC21B481391B91`

## 7. Limitações e aceite

Auditoria NuGet não substitui MT.01.09. Integração real da API, TM08, regressão multibanco ampliada, publicação framework-dependent Azure e demais pendências preservadas. Limpeza conforme EX11 e porta, sem inventário independente de descendentes. Logs com codificação visual imperfeita. Não somar cenários sobrepostos. Aceite técnico de Daniel Santos Ferreira em 09/12/2026; encerramento Git depende da auditoria e confirmação explícita.

## Consolidação posterior

A infraestrutura da MT.01.07 foi versionada no commit ea8bbf9. O runner e o framework de testes evoluíram na [MT.01.08](DSF-TH-MT0108.md), mantendo VSTest e o contrato de cobertura.
