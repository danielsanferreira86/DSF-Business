# Backlog técnico da fundação de dados

Baseline de trabalho: MI00022. A ST.01 recebeu homologação técnica condicionada. Os itens abaixo permanecem abertos na pausa da Ordem 05.03.

| Pendência | Critério para encerramento |
|---|---|
| Instalação limpa | Em destinos TEST descartáveis previamente autorizados para ambos os provedores, partir de bancos vazios, aplicar o manifesto e os seeds e verificar identidade, estrutura, histórico e ausência de resíduos. Ensaiar também a atualização em cópia descartável. |
| Backup e recuperação | Gerar backup autorizado, restaurar em destino descartável separado, reconciliar a identidade e conferir dados, histórico e regressão, preservando os TEST existentes. |
| Equivalência semântica condicionada | Decidir a política de caixa, acentos, Unicode e caracteres de controle aplicável às 12 comparações condicionadas entre as 35 classificadas. Validar os limites nos dois provedores e registrar a decisão por objeto. |
| Auditoria direta das entidades | A partir do inventário das 68 tabelas, definir as alterações diretas monitoradas, o produtor de cada evento, a atribuição do ator e os campos protegidos. Verificar cobertura, rollback e ausência de eventos duplicados. |
| Desempenho com dados representativos | Medir latência, vazão, planos e esperas com cardinalidade, distribuição e concorrência representativas, incluindo a contenção entre módulos, capacidades e parâmetros. |
| Auditoria física final | Na retomada autorizada, confrontar o estado a versionar com o manifesto, os inventários e os pacotes preservados. Registrar as diferenças desde a coleta da Ordem 05.02 e submeter o resultado ao responsável. |

Os [contratos da MI00022](../banco-de-dados/MI00022-Encerramento-ST01.md) descrevem as responsabilidades do banco e do futuro backend. O relatório local `_local/reports/DSF-Encerramento-ST01.md` reúne as evidências da última regressão.

### Conferência semântica das enumerações de auditoria

- **Origem:** ST.02.03.03.
- **Componente:** DSF.Core.Domain.
- **Situação:** Pendente.
- **Descrição:** Os códigos numéricos de OrigemAuditoria foram conferidos quanto aos valores aceitos pelas constraints dos dois provedores. A associação nominal dos códigos ainda necessita de confirmação.
- **Ação necessária:** Conferir as migrations, documentação arquitetural e mecanismos de contexto transacional de auditoria, incluindo a MI00020.
- **Critério de aceite:** Correspondência nominal e numérica confirmada entre C#, SQL Server e PostgreSQL, com testes específicos.
- **Restrição:** Não utilizar a enumeração OrigemAuditoria na persistência de eventos antes da homologação semântica.

## Dependências preteridas identificadas na ST.02.04.07

**Data:** 07/12/2026  
**Situação:** Pendente de tratamento

### Migração para xUnit v3

- Prioridade: Baixa.
- Versão atual: xUnit 2.9.3.
- Motivo: Pacotes classificados como Legacy pelo NuGet.
- Ação: Planejar a migração dos projetos de testes para xUnit v3 e executar regressão consolidada. A baseline original da ST.02.04.07 contemplava três projetos de testes. Após a ST.02.05.08, o escopo passa a contemplar quatro projetos, incluindo DSF.API.Tests.

### Revisão das dependências do DatabaseMigrator

- Prioridade: Alta.
- Dependência direta: Microsoft.Data.SqlClient 6.1.3.
- Dependência transitiva: Azure.Identity 1.14.2 — Other.
- Dependência transitiva: Microsoft.Identity.Client 4.73.1 — CriticalBugs.
- Ação: Investigar versões substitutas, compatibilidade e impactos sobre o DatabaseMigrator.
- Critério de encerramento: Revisão das dependências, auditoria de segurança e homologação dos componentes afetados.

### Evidência da auditoria

A consulta NuGet de vulnerabilidades, incluindo dependências transitivas, não identificou pacotes vulneráveis nos onze projetos da solução, considerando as fontes disponíveis na data da execução.

As dependências atuais foram temporariamente preservadas para evitar alterações não planejadas nos componentes anteriormente homologados.

## ST.02.05.08 — Homologação funcional da inicialização da API

**Data:** 07/12/2026  
**Grupo:** 05.B  
**Situação:** Homologada definitivamente em 07/12/2026, dentro do escopo funcional da ST.02.05.08 — Grupo 05.B.

### Entregas consolidadas

- Projeto DSF.API.Tests integrado à solução.
- Homologação funcional da inicialização da API com dependências simuladas.
- ExecutorProbe independente da solução principal.
- Isolamento dos processos auxiliares mediante Windows Job Object.
- Suítes Api, Executor e Full.
- Preservação dos validadores obrigatórios e da proteção Fail Closed.
- Documentação DSF-0008 consolidada na revisão 1.0.

### Baseline de homologação

| Indicador | Resultado |
|---|---:|
| Projetos da solução | 12 |
| Testes automatizados .NET | 279/279 |
| Suíte Api | 17/17 |
| Suíte Executor | 12/12 |
| Repetibilidade Executor | 12/12 |
| Suíte Full | 29/29 |

Os resultados das suítes não devem ser somados indiscriminadamente à regressão .NET, pois existem cenários executados em mais de uma modalidade.

### Integração real da inicialização da API

- **Situação:** Pendente de autorização específica.
- **Escopo:** Validação da inicialização da API com conexões reais aos provedores SQL Server e PostgreSQL.
- **Restrição:** Utilização exclusiva de ambientes TEST previamente autorizados.
- **Critério de aceite:** Comprovar a inicialização, a identidade do ambiente, a abertura efetiva da conexão e o comportamento de rejeição diante de falhas reais de conectividade.
- **Observação:** A homologação funcional isolada da ST.02.05.08 não substitui a homologação de integração real.

### Evidências e documentação

- Documento: [DSF-0008 — Validação de Inicialização da API](DSF-0008-Validacao-de-Inicializacao-da-API.md).
- Pacote local: `_local/exports/ST020508-H12-Consolidado-20261207-215557.zip`.

### Encerramento

- Etapas H.01 a H.15 integralmente homologadas.
- Parecer técnico definitivo aprovado.
- Documentação técnica e documentos de acompanhamento homologados.
- Aceite definitivo formalizado em 07/12/2026.
- [Termo de Homologação DSF-TH-ST020508-05B](../homologacao/DSF-TH-ST020508-05B.md).
- Integração real da inicialização da API pendente de autorização específica.
- Fechamento Git homologado em 07/12/2026, com commit 6f4e0fb e sincronização remota confirmada.
