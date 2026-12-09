# DSF-TH-MT0113 — Termo de consolidação técnica da modernização

Data: 09/12/2026. Branch develop, HEAD ea8bbf9. Parecer favorável à revisão humana, com as ressalvas registradas abaixo. A identificação da ocorrência histórica DSF-OC-00015 foi preservada.

| Etapa | Resultado e evidência |
|---|---|
| MT.01.08 | Nove arquivos técnicos revisados. As 19 alterações para xUnit1051 propagam o token do teste. Preservados xunit.v3.mtp-off 4.0.4 e runner 4.0.2 nos quatro projetos. PT.008 encerrada. Reutilizada a evidência de 17:06, sem uma execução exclusiva de encerramento. |
| MT.01.09 | Matriz de 244 ocorrências, 63 IDs e 65 combinações ID/versão nos 12 projetos. Consulta NuGet.org direta e transitiva: zero versões vulneráveis ou preteridas informadas. Sem incompatibilidade de TFM no build da solução. A licença Microsoft do SNI requer verificação contratual antes da distribuição. |
| MT.01.10 | Restore e build Debug consolidados aprovados, zero avisos/erros no build. Regressão 281/281 com VSTest e quatro coberturas Cobertura distintas. Os 24 hashes de assemblies conferidos com a baseline técnica anterior coincidem. |
| MT.01.11 | Suite Full 29/29 (Api 17/17 e Executor 12/12). DatabaseMigrator com RepeatBaseline em TEST: 15/15 verificações no SQL Server e 15/15 no PostgreSQL. Histórico e ausência da tabela de prova verificados nos dois bancos. |
| MT.01.12 | **Adiada** até existir uma interface visual apresentável. Sem deploy, provisionamento, banco em nuvem, pipeline ou alteração no Azure. SDK 10.0.404, net10.0 e intenção de publicação framework-dependent preservados. |
| MT.01.13 | Matriz final, termos, backlog e evidências consolidados para homologação humana. Commit e push reservados ao responsável. |

## Comparação com a baseline MT.01.07

| Projeto | Aprovados | Linhas | Ramificações |
|---|---:|---:|---:|
| DSF.API.Tests | 17/17 | 346/802 | 65/148 |
| DSF.Core.Domain.Tests | 82/82 | 99/103 | 13/14 |
| DSF.Core.Infrastructure.Tests | 176/176 | 591/723 | 125/144 |
| DSF.DatabaseMigrator.Tests | 6/6 | 49/325 | 35/232 |

Numeradores e denominadores coincidem com os registrados na MT.01.07. As quatro cópias adicionais de cobertura associadas aos TRX são anexos; não aumentam o número de instrumentos distintos. Sem média global. A suíte funcional se sobrepõe à regressão. O executor do Migrator inclui internamente build e seis testes unitários ao selecionar a matriz ampliada; não foram somados novamente.

## Regressão complementar e limites

Os 15 registros por provedor cobrem identidade divergente, TM01, TM02 e TM03 (rejeição de argumentos de ambiente antes da conexão), TM04 sem credencial, TM05–TM07, TM08 em Plan, TM09 rollback provocado, TM10 comparação de histórico, TM12 depois da falha, TM11 contenção do lock, TM12 liberação e conferência final. O catálogo sintético foi exclusivo da execução. O executor conferiu os hashes do manifesto e dos scripts oficiais. Ambos os históricos finais coincidiram com a fotografia anterior.

TM08 com aplicação **bem-sucedida** continua reservado a uma instância TEST descartável independente. O executor oficial opera sobre os TEST persistentes e a execução de sucesso alteraria o histórico. TM04 com senha incorreta foi avaliado e não executado, por seu efeito possível na política de bloqueio da conta; o caso sem credencial passou. PT.010, integração real da API, TLS e comportamento de pool sob carga não são comprovados pelo teste do Migrator. Antes de distribuir, verificar os avisos e componentes nativos do artefato real e as condições contratuais do SNI. Não houve publicação. A retomada da MT.01.12 depende da interface visual e de autorização específica.

## Controle e aceite

Revisão 0.1. Decisão de Daniel Santos Ferreira: pendente de homologação final. Evidências locais identificadas pelo lote MT0108-13-20261209-171941. Termos anteriores e ressalvas históricas permanecem preservados.
