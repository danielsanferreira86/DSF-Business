# DSF-CU-0001 — Plano de entregas MVP.01

Versão 0.1.0 — 09/12/2026 — Responsável: Daniel Santos Ferreira. Planejamento aprovado; consolidação documental em revisão.

## Sequência e dependências
Preservar MT.01 e retomar MT.01.06.05 após fechamento documental. Concluir modernização e saneamento conforme planejamento vigente; qualquer reordenação exige aceite específico. MVP.01 é agrupador comercial, não substitui STs nem autoriza implementação. Correspondência definitiva com STs e prazo ainda pendentes.

| Entrega | Escopo | Dependências |
|---|---|---|
| MVP.01.01 | Fundação operacional: login, sessões, autorização, contexto e interface | DL.01–03; fundação técnica |
| MVP.01.02 | Empresa, estabelecimento e unidade gerencial | .01; DL.04; DA.01 |
| MVP.01.03 | Pessoas, fornecedores, medidas, produtos, insumos e apresentações | .02; DL.05–06; DA.02–04/09 |
| MVP.01.04 | Compras, itens e pagamentos | .03; DL.07; DA.05–07 |
| MVP.01.05 | Vendas, canais, descontos, taxas e recebimentos | .03; DL.08; contratos financeiros definidos antes de .04 |
| MVP.01.06 | Despesas, retiradas e regime de caixa | .04–05; DL.09; DA.08 |
| MVP.01.07 | Dashboard e relatório consolidado | .06; DL.10 |
| MVP.01.08 | Homologação comercial e implantação | .01–07; DL.11–13; critérios de liberação |

DL.11 auditoria, DL.12 interface responsiva e DL.13 implantação/backup/recuperação são transversais; testes e documentação em cada entrega. Implementar fatias completas conforme aplicável, preservando ambos os provedores.

## Prioridades de saneamento
P0 impeditiva; P1 essencial ao MVP; P2 evolutiva; P3 expansão. Identificadores PT são referências de planejamento aos itens existentes, não novas ocorrências.

| PT | Pendência | Prioridade |
|---|---|---|
| PT001 | Instalação limpa | P0 |
| PT002 | Backup e recuperação | P0 |
| PT003 | Equivalência semântica | P0 |
| PT004 | Auditoria direta | P0 no escopo MVP; postergação global exige aceite |
| PT005 | Desempenho representativo | P2 apenas homologação ampliada; testes básicos e concorrência obrigatórios |
| PT006 | Auditoria física final | P0 |
| PT007 | OrigemAuditoria | P0 |
| PT008 | xUnit v3 | MT.01 |
| PT009 | DatabaseMigrator | Encerrada em 09/12/2026 na MT.01.05 |
| PT010 | Integração real API | P0; autorização TEST específica |

Nenhuma pendência cancelada; critérios originais preservados. Todas as DL.01–13 são obrigatórias para o MVP.

## Decisões pendentes (não autorizam alterações arquiteturais)
| ID | Questão | Momento |
|---|---|---|
| DA.01 | Unidade gerencial e permissões | .02 |
| DA.02 | Cadastro unificado de itens | .03 |
| DA.03 | Apresentações e conversões | .03 |
| DA.04 | Compartilhamento entre unidades | .03 |
| DA.05 | Núcleo financeiro simplificado | Antes de .04 |
| DA.06 | Liquidações parciais | Antes de .04 |
| DA.07 | Cancelamentos e estornos | Antes de .04 |
| DA.08 | Rateio de despesas comuns | .06 |
| DA.09 | Arredondamento monetário | .03 |

## Cenários de homologação futura
Brasa: venda direta e delivery, taxas, repasse posterior, compras e despesas. Vadão: bolinhos individuais e pacotes, insumos fracionados, custos estimados e retiradas. Consolidado: isolamento, compartilhamento autorizado e gastos comuns sem duplicidade. Cenário base: quatro pacotes R$ 140, compras R$ 75, retirada R$ 25, saldo R$ 40 se todos liquidados no período sem taxas adicionais. Venda hipotética de R$ 100 com taxa retida R$ 20: recebimento zero antes do repasse e R$ 80 na liquidação, sem nova dedução. Saldo não é lucro líquido.

## Checklist de liberação (todos pendentes de homologação futura)
- [ ] Nove requisitos funcionais homologados
- [ ] Autenticação, autorização e isolamento de dados validados
- [ ] Auditoria das operações comerciais homologada
- [ ] SQL Server e PostgreSQL homologados no escopo MVP
- [ ] Instalação e atualização reproduzíveis
- [ ] Backup e recuperação testados
- [ ] Ambiente de produção protegido
- [ ] Compatibilidade com hospedagem validada
- [ ] Cenários comerciais reais homologados
- [ ] Documentação operacional disponível
- [ ] Aceite definitivo do responsável

Não há autorização de produção, novas migrations ou prazo assumido. Preservar SDK .NET 10 e alvo net10.0.
