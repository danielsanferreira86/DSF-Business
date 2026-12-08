# MI00015 — Integridade organizacional

Preserva MI00001–14. Quatro índices exclusivos filtrados/parciais impedem políticas ativas duplicadas no mesmo domínio e escopo. Estratégias 1 e 2 compartilham o escopo organizacional. Escopos distintos podem coexistir; precedência e conflitos entre escopos são responsabilidade transacional do Business.

RI-ORG-001–005 já possuem proteção declarativa. RI-ORG-006 mantém fim >= início; RI-ORG-007 mantém unicidade ativa no mesmo grupo. Sobreposição temporal entre grupos, elegibilidade de domínio global e RI-ORG-009 (matriz obrigatória em empresa operacional) permanecem para serviços transacionais; não são garantidos pela migration.

TS61–72: matriz duplicada, matriz inativa, empresa PF, estabelecimento PF, empresa de outra organização, grupo de outra organização, período invertido, membro ativo duplicado, escopo inválido, política global/organizacional conflitante, política empresarial duplicada, política inativa coexistente.

Execução seletiva: Test-DsfDatabaseSemantics.ps1 -Suite Organization. Regressão integral no fechamento.
