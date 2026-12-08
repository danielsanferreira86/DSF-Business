# Fundação de dados na MI00021

O caminho de atualização em TEST parte da MI00017. O manifesto ordena quatro migrations transacionais e cinco seeds por provedor. A execução física e as ressalvas de homologação estão registradas no relatório local da Ordem 05.01.

| Revisão | Contrato no banco | Evidência funcional |
|---|---|---|
| MI00018 | Tipo e escopo de parâmetro, forma do contexto, referências compostas e unicidade por nível. Detalhes sensíveis exigem valores nulos. | TS101 |
| MI00019 | Dependências acíclicas, capacidade autorizada e ativação coerente por empresa. Uma linha de controle serializa alterações do catálogo. | TS102, TS104 e TS106 |
| MI00020 | Identidade persistente do ambiente e contexto de auditoria vinculado à transação, sessão e principal técnico. | Guardas dos executores e TS103 |
| MI00021 | Validação de valores e limites, opções e preferências. Matriz explícita de capacidades por perfil. | TS105 |

### Decisões sujeitas à revisão

- **R01 — declarativa.** Chaves compostas vinculam a atribuição ao escopo autorizado. Índices únicos por escopo evitam depender de semânticas distintas de NULL.
- **R02 — transacional.** A serialização global protege a validação do grafo contra alterações simultâneas. A duração do bloqueio cresce com o catálogo. Uma mudança de granularidade exige medição e reprodução da corrida TS104.
- **R03 — híbrida.** O executor compara a identidade externa do TEST à identidade persistida. A reposição do identificador exige reconciliação independente do destino. O banco vincula o contexto à transação. A aplicação futura deverá fornecer o ator autenticado e limitar os campos auditados.
- **R04 — aplicacional.** A resolução dos valores efetivos, a autorização por endpoint, a apresentação e o ciclo de vida de segredos pertencem ao backend. As capacidades nativas começam desativadas e a matriz de concessões começa vazia.

Os seeds preservam valores empresariais explícitos. A reaplicação de SE00004 e SE00005 tem trilha de operação própria. A implantação de novos privilégios requer política aprovada. Após aplicação, mudanças de contrato exigem nova migration. Recuperação física depende de ensaio em destino isolado.
