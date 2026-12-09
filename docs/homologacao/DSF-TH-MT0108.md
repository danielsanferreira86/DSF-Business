# DSF-TH-MT0108 — Migração para xUnit v3

| Campo | Registro |
|---|---|
| Data | 09/12/2026 |
| Revisão | 0.1 |
| Responsável pela decisão final | Daniel Santos Ferreira |
| Estado | PT.008 encerrada no escopo técnico. Encerramento geral da modernização sujeito à homologação humana. |

## Escopo e decisão

Os quatro projetos de testes adotam xunit.v3.mtp-off 4.0.4 com xunit.runner.visualstudio 4.0.2. O modo mtp-off mantém VSTest e o contrato TRX dos executores. Foram revisados nove arquivos: o CPM, quatro csproj e quatro fontes de testes. As 19 adequações xUnit1051 propagam o token de cancelamento do teste, sem suprimir advertências. Mantidos SDK 10.0.404, net10.0, Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1.

## Evidências reutilizadas

O pacote MT0108-MtpOff-20261209-170651-fcaedc08.zip registra restore e build aprovados, quatro TRX com 17 + 82 + 176 + 6 = 281 aprovações, quatro relatórios Cobertura distintos, Full aprovada e executor do Migrator aprovado em TEST. As cópias anexadas ao TRX não aumentam a contagem de coberturas. Os hashes dos assets antes e depois da execução coincidem. A centralização perdeu a última exceção do runner. O aceite da entrega geral, commit e push cabem ao responsável.
