---
id: DSF-CU-0001
title: "Gestão Comercial Simplificada para Negócios Familiares"
version: "0.2.0"
status: em-planejamento
category: casos-de-uso
created: 2026-12-09
---

# DSF-CU-0001 — Gestão Comercial Simplificada para Negócios Familiares

| Metadado | Valor |
|---|---|
| Documento | DSF-CU-0001 |
| Versão | 0.2.0 |
| Responsável | Daniel Santos Ferreira |
| Estado | Planejamento aprovado; consolidação documental em revisão |
| Referência técnica | develop / 474734f (inventário informado) |

## 1. Contexto e objetivo
Primeiro MVP comercial real do DSF-Business, destinado a substituir planilhas na gestão cotidiana de dois negócios familiares. Registrar no planejamento sem antecipar implementação ou alterar homologações existentes.

## 2. Negócios e atores
- Brasa na Garagem: espetinhos, hambúrgueres e lanches na brasa.
- Vadão Massas e Salgados: massas, refeições, salgados, quitutes congelados, temperos e condimentos.
- Mesmo CNPJ inicialmente; gestão individualizada e consolidada.
- Produção: esposa de Daniel; administração e finanças: Daniel; sem funcionários inicialmente.

## 3. Requisitos funcionais
| ID | Requisito |
|---|---|
| RF.01 | Identificar unidades de negócio, individualizar movimentos e permitir consultas individuais e consolidadas. |
| RF.02 | Insumos: descrição, unidade de medida, categoria, ativo/inativo e possibilidade de compartilhamento. |
| RF.03 | Produtos: descrição, categoria, unidade comercial, preço, custo estimado, unidade de negócio, ativo/inativo; venda individual, pacotes ou porções. |
| RF.04 | Compras: unidade, data, fornecedor quando informado, insumos, quantidades, valores unitários e totais, forma e data de pagamento, observações. |
| RF.05 | Vendas: unidade, data, produtos, quantidades, valores unitários e totais, descontos, taxas, forma de pagamento, canal, líquido e data de recebimento efetivo. Canais: direta, WhatsApp, iFood, 99Food e outros. |
| RF.06 | Despesas: unidade, categoria, descrição, data, valor e forma de pagamento; energia, água, gás, transporte, higienização e outros gastos. |
| RF.07 | Retiradas pessoais: unidade, responsável, data, valor e observações; classificação separada das despesas operacionais. |
| RF.08 | Dashboard: vendas, recebimentos efetivos, compras, despesas, taxas, retiradas, resultado antes das retiradas e saldo financeiro; filtros por período e unidade, inclusive consolidado. |
| RF.09 | Relatório financeiro simplificado: colunas Brasa, Vadão e Consolidado; recebimentos, compras pagas, despesas pagas, taxas, resultado antes das retiradas, retiradas e saldo do período. |

## 4. Regras financeiras
Regime de caixa pelas datas efetivas de pagamentos e recebimentos. Não deduzir novamente taxas já descontadas de recebimentos líquidos. Separar venda realizada de recebimento e retirada pessoal de despesa operacional. Não caracterizar o relatório como DRE contábil nem o saldo como lucro líquido. Definir posteriormente pagamentos parciais, estornos, rateios e arredondamento.

## 5. Cenário de homologação
Bolinho de carne artesanal congelado: carne moída 1 kg R$ 55,00; temperos e embalagens R$ 20,00; custo direto R$ 75,00; rendimento 20 unidades; custo unitário R$ 3,75; retirada estimada R$ 25,00 por lote; preço individual estimado R$ 8,00; pacote de cinco R$ 35,00. Quatro pacotes: faturamento R$ 140,00; reposição R$ 75,00; retirada R$ 25,00; saldo estimado R$ 40,00. Para testar o regime de caixa com esse saldo, assumir explicitamente recebimento e pagamentos integrais no período, sem taxas adicionais. Valores preliminares, não preços definitivos.

## 6. Exclusões
Controle físico de estoque, fichas técnicas, formação automática de preços, ordens de produção, lotes e validade, contas a pagar e receber completas, PDV completo, emissão fiscal, integrações automáticas com delivery, conciliação bancária e DRE contábil.

## 7. Diretrizes arquiteturais
Reutilizar a fundação homologada, arquitetura multibanco, autenticação, autorização, escopo organizacional, isolamento, auditoria e rastreabilidade. Respeitar separação de camadas e padrões; não criar solução paralela nem modificar migrations publicadas. Usar ambientes apropriados para testes. Priorizar simplicidade e usabilidade. Reaproveitar entidades antes de propor novas. Conforme DSF-0001, módulos dependem do núcleo, nunca o inverso. ADR-007 define Organização → Empresa → Estabelecimento (matriz ou filial); ADR-008 distingue escopo cadastral, gerenciamento e titularidade. Unidade de negócio é requisito gerencial, não filial fiscal por definição. Sua representação permanece pendente de decisão arquitetural.

## 8. Referências e aderência preliminar
- DSF-0001: ADR-005, 006, 007, 008, 013–017; módulos comerciais futuros.
- DSF-0002: nomenclatura, precisão decimal, persistência e migrações multibanco.
- DSF-0003 e DSF-0004: pessoas, papéis, unidades de medida, organização, empresa, estabelecimento e políticas de compartilhamento são candidatos ao reaproveitamento; existência documental não comprova funcionalidade disponível.
- MI00015: precedência e conflitos de políticas e outras regras organizacionais dependem de serviços transacionais.
- MI00022, DSF-0007 e backlog técnico: referências para avaliação da fundação e pendências.
- AGENTS.md: preservar ADRs e documentação versionada; atualizar CHANGELOG no fechamento autorizado.

## 9. Entregas candidatas
1. Fundação operacional (RF.01 e dependências de acesso).
2. Cadastros essenciais (RF.02–03).
3. Movimentações comerciais (RF.04–05).
4. Gestão financeira simplificada (RF.06–07 e liquidações).
5. Dashboard e relatório (RF.08–09).

Agrupamento histórico inicial. O agrupamento aprovado MVP.01.01–08 consta no [Plano de Entregas](DSF-CU-0001-Plano-de-Entregas.md); não substitui a numeração das STs.

## 10. Critérios de sucesso
Cadastrar ambos os negócios; registrar compras, vendas, pagamentos e recebimentos efetivos, despesas e retiradas; consultar resultados individuais e consolidados; emitir relatório financeiro simplificado; substituir planilhas na rotina. Homologar segurança, isolamento, usabilidade e aderência comercial antes de implantação real.

## 11. Pendências de definição
Representação da unidade gerencial; compartilhamento de insumos e produtos; unidades e conversões comerciais; pagamentos parciais e estornos; tratamento de gastos comuns; aderência física e funcional das entidades existentes; dependências impeditivas à implantação. Nenhuma tabela, endpoint, migration ou prazo é aprovado por este documento.

## 12. Estratégia de incorporação
CU.001.01 formalização; CU.001.02 inventário; CU.001.03 matriz RF; CU.001.04 dependências e lacunas; CU.001.05 incorporação ao roadmap e backlog. Preservar MT.01.06, retomando a análise de impactos MT.01.06.05 após o planejamento. Não iniciar implementação comercial nesta atividade.

## 13. Histórico
| Data | Versão | Alteração |
|---|---|---|
| 09/12/2026 | 0.1.0 | Proposta inicial baseada no CU.001 e nas referências documentais exportadas. |

| 09/12/2026 | 0.2.0 | Consolidação do planejamento aprovado; publicação documental pendente. |

Referências complementares: [Matriz de aderência](DSF-CU-0001-Matriz-de-Aderencia.md) e [Plano de entregas](DSF-CU-0001-Plano-de-Entregas.md).
