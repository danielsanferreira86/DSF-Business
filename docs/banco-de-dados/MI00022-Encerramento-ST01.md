# Contratos de persistência da MI00022

A MI00022 é a baseline de trabalho após a homologação técnica condicionada da ST.01 pelo responsável. O [backlog técnico](../desenvolvimento/DSF-Backlog-Tecnico.md) registra as pendências para a retomada. As evidências de execução da Ordem 05.02 permanecem em `_local/reports/DSF-Encerramento-ST01.md`.

A MI00022 sucede a MI00021 e preserva as cinco cargas nativas. A migration valida novamente as definições, limites, atribuições e preferências presentes no destino. Um valor incompatível impede a confirmação da transação. A aplicação deverá enviar o valor textual canônico e tratar rejeições sem arredondamento implícito.

| Tipo | Valor persistido | Contrato do backend |
|---|---|---|
| Inteiro | BIGINT assinado, sinal negativo apenas quando necessário, sem sinal positivo ou zeros à esquerda | Usar Int64. Representar como string quando houver transporte por JavaScript com risco de perda de precisão. |
| Decimal | DECIMAL(18,6), até 12 dígitos inteiros e seis fracionários, ponto ASCII, sem notação exponencial | Validar precisão antes do envio. Valores anteriores com quatro casas continuam válidos dentro da nova faixa. Preservar o valor explícito do usuário. |
| Horário | HH:mm:ss, opcionalmente seguido de ponto e um a seis dígitos fracionários | Enviar horário civil de 00:00:00 a 23:59:59.999999. Preservar microssegundos, sem offset. |
| JSON | Documento JSON cujo elemento raiz é objeto ou array | Validar o esquema do módulo e limitar conteúdo sensível. Escalares no nível raiz são rejeitados. |

A comparação de limites usa precisão intermediária suficiente para toda a faixa de BIGINT. Nenhum valor anterior é reformatado automaticamente. No SQL Server o CHECK dependente da função é removido e recriado com validação dentro da mesma transação.

## Cobertura de auditoria

| Caminho | Responsabilidade atual | Responsabilidade de integração |
|---|---|---|
| Escrita do contexto | A MI00020 valida sessão física, transação e principal técnico. Registro confirmado tem proteção contra alteração e exclusão. | O backend abre o contexto após iniciar cada transação e vincula o ator autenticado. |
| Evento e detalhe | Triggers exigem contexto correspondente. O indicador de proteção exige valores anterior e novo nulos. | Usar lista de campos permitidos e marcar dados sensíveis antes da escrita. O banco não infere sensibilidade por conteúdo arbitrário. |
| Migrações e seeds | Migrador registra execução no histórico. SE00004 e SE00005 associam evento à mesma transação da atualização. | Instituir tipos de evento e política de retenção para novas operações. |
| Escritas diretas em tabelas de negócio | A fundação impõe integridade e autorização estrutural. A existência do contexto de auditoria por si só não cria eventos para todo DML. | Delimitar os comandos autorizados, emitir eventos nas operações previstas e testar cobertura por caso de uso. |
| Reutilização de conexão | AuditPool devolve a conexão ao pool e exige a mesma identidade física no checkout seguinte. Verifica rejeição de detalhe sensível, rollback e rejeição de correlação antiga. | Evitar dados de ator em estado de sessão reutilizável. Revalidar a fronteira ao integrar o pool da aplicação. |

## Concorrência e recuperação

O catálogo de módulos, capacidades e parâmetros compartilha uma linha de controle. TS104 mantém uma alteração no grafo aberta enquanto outra sessão tenta atualizar parâmetros e inserir a aresta inversa. A espera mostra o custo da serialização entre domínios. A proteção permanece até que ensaios representativos justifiquem particionar o bloqueio.

Instalação limpa e restauração exigem instâncias TEST descartáveis explicitamente autorizadas, isoladas dos dois TEST históricos, com identidade vinculada por referência independente. O responsável deve definir destino, credencial técnica restrita, local autorizado para backup e estratégia de verificação após restauração. A aceitação requer partir de banco vazio, conferir todo o manifesto, reaplicar seeds, restaurar em destino separado e repetir verificações de histórico, identidade e resíduos.
