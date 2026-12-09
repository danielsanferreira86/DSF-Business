# DSF-CU-0001 — Matriz de aderência

Versão 0.1.0 — 09/12/2026 — Responsável: Daniel Santos Ferreira. Planejamento aprovado; revisão documental pendente.

Baseline: develop / 474734fae881fd08839aff11fb2559968b82fdf0, MI00022. Evidências locais: CU001-Referencias-20261209-135329.zip, CU001-Inventario-20261209-140112.txt, CU001-Estrutura-20261209-140314.zip. Inventário de 13 csproj (incluindo ExecutorProbe), 44 migrations e 10 seeds. A API principal apresenta endpoint raiz; Modules contém .gitkeep; não foram identificadas interfaces versionadas no levantamento. Nenhum RF integralmente disponível para operação. Reaproveitamento estrutural não equivale a implementação.

| RF | Base candidata | Lacuna | Entrega | Aceite funcional futuro |
|---|---|---|---|---|
| RF.01 | MI00005/06/15: organização, empresa, estabelecimento e compartilhamento | Dimensão gerencial e acesso | MVP.01.02 | Duas unidades sob um CNPJ, isolamento e consolidação |
| RF.02 | MI00004: unidade de medida; políticas de compartilhamento | Cadastro de insumos, categorias e escopo | MVP.01.03 | Cadastrar, inativar e compartilhar insumo autorizado |
| RF.03 | MI00004: unidade de medida; precisão parametrizada | Produtos, apresentações, preços e custos | MVP.01.03 | Venda individual e pacote de cinco, conversão correta |
| RF.04 | MI00004/05: pessoa, papel e moeda | Compras, itens e pagamentos | MVP.01.04 | Compra com fornecedor opcional e pagamento efetivo |
| RF.05 | Pessoa, moeda e precisão | Vendas, canais, descontos, taxas e recebimentos | MVP.01.05 | Venda direta e delivery; repasse posterior sem duplicar taxas |
| RF.06 | Moeda e escopo organizacional | Despesas, categorias e pagamento | MVP.01.06 | Despesa individual e comum sem duplicidade |
| RF.07 | Pessoas e moeda | Retiradas pessoais | MVP.01.06 | Retirada separada das despesas operacionais |
| RF.08 | Preferências e escopo | Consultas e indicadores | MVP.01.07 | Filtros por período e unidade; valores reconciliados |
| RF.09 | Escopo organizacional | Relatório de caixa | MVP.01.07 | Brasa, Vadão e consolidado; saldo correto, não DRE |

## Controles transversais
MI00007 (segurança), MI00008 (parâmetros), MI00009/20 (auditoria), Core.Domain e Core.Infrastructure são bases candidatas. Serviços, endpoints, interface e testes comerciais ainda necessários. MI00006 vincula grupos a estabelecimentos; não resolve automaticamente compartilhamento gerencial. MI00005 restringe estabelecimento a matriz/filial; não simular filiais para separar negócios. Decisão de modelagem pendente. Preservar precisão configurável e definir arredondamento. A diferença de contagem de CREATE TABLE (68/67) foi atribuída à declaração dinâmica de core.historico_script na MI00001 SQL Server, não a uma nova homologação física.

Análise estática direcionada, sem acesso aos bancos, execução de migrations ou novos testes. Ver [plano](DSF-CU-0001-Plano-de-Entregas.md) e [especificação](DSF-CU-0001-Gestao-Comercial-Simplificada.md).
