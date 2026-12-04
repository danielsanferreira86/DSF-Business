# DSF-0006 — Versionamento do banco de dados

Versão: 0.3.0 | Etapa: ST.01.06.06.05 | Estado: MI00010 homologada em TEST; fechamento Git pendente.

## Referências
ADR-017 (DSF-0001), DSF-0002 e DSF-0004, seção `core.historico_script`.

## Manifesto
`database/manifest.json` usa caminhos relativos a `database/`, códigos únicos por categoria, dependências explícitas e SHA-256 hexadecimal minúsculo dos bytes exatos de cada SQL (UTF-8 sem BOM, LF). Revisão indica a última MI distribuída, não a revisão aplicada. PV permanece administrativo e fora do catálogo automático. MI uma vez; SE idempotente; MT manual autorizado; VD somente leitura. O catálogo atual contém MI00001 a MI00010. Rejeitar caminhos absolutos, escapes, links para fora da raiz, códigos duplicados, dependências ausentes/cíclicas e hashes divergentes. Scripts publicados são imutáveis. O manifesto não é assinatura digital; distribuição confiável é requisito.

## Bootstrap
MI00001 cria cinco schemas e `core.historico_script` com os 17 campos do modelo lógico. UUID obrigatório fornecido pelo C# (v7); correlação obrigatória. Categoria 1 MI, 2 SE, 3 MT, 4 VD; resultado 1 executando, 2 sucesso, 3 falha, 4 cancelado, 5 interrompido. Índice único filtrado/parcial garante um sucesso MI por provedor/código. FKs usuario_id e historico_atualizacao_id foram previstas para migrations posteriores ao bootstrap. Nenhuma permissão operacional é concedida. Schemas pertencem ao principal estrutural executor; não usar administrador. Restrições adicionais de código, hash, duração e finalização são propostas físicas desta entrega.

## Contrato arquitetural do migrator C# .NET 10
Validar destino e identidade real, manifesto e hashes antes de DDL; usar bytes já verificados para execução. Na implementação atual somente TEST, credencial migrator correspondente, sem fallback administrativo. Adquirir bloqueio exclusivo de sessão no mesmo banco/conexão (sp_getapplock com retorno >=0; pg_try_advisory_lock com chave fixa documentada e timeout limitado). Manter conexão aberta e liberar em finally. Não executar manualmente MI00001. Abrir transação explícita, executar SQL e inserir sucesso MI00001 parametrizado na tabela recém-criada antes do commit; rollback de ambos em falha. SQL Server usar XACT_ABORT ON e verificar estado da transação. PostgreSQL executar na transação do cliente. Não incluir GO, comandos psql ou commits internos. O script PostgreSQL depende do contrato do executor para a transação.

Se tabela ausente e qualquer schema DSF já existente, bloquear para diagnóstico; se tabela presente sem sucesso MI00001, bloquear, não adotar automaticamente. Se sucesso existente, validar hash, provedor, estrutura e dependências; não reaplicar. Falha de bootstrap sem tabela deve ser registrada em relatório local sanitizado em `_local/reports`, nunca em uma tabela inexistente. Falhas posteriores: rollback, registro separado quando possível, sem segredos. Resultado de commit incerto exige reconexão e verificação do histórico antes de qualquer retomada. Nenhuma execução concorrente ou retomada automática sem diagnóstico. Backups recuperáveis, manutenção, drenagem e compatibilidade são requisitos antes de uso em produção.

## Implementação e operação homologadas

Projeto `tools/DSF.DatabaseMigrator`, .NET 10, SqlClient 6.1.3, Npgsql 10.0.0, Dapper 2.1.66 e Pkcs 10.0.13. O código permanece concentrado em Program.cs. O histórico grava a versão 0.1.0; a versão corretiva 0.1.1 é proposta para uma entrega posterior com atualização explícita do código. Não alterar registros históricos.

O wrapper `scripts/database/Invoke-DsfDatabaseMigrator.ps1` aceita SqlServer/PostgreSql, somente Test, modos Validate (sem conexão), Plan e Apply. Recupera DPAPI local, compila, passa a senha por variável de processo e gera relatório local. SQL Server local SQLEXPRESS, PostgreSQL localhost:5432, banco dsf_business_test, login dsf_test_migrator. Pooling desativado. Guard SQL Server com 21 verificações; PostgreSQL verifica identidade, endpoint e privilégios selecionados. Bloqueio SQL Server DSF.DatabaseMigrator.v1 com espera de 5000 ms; PostgreSQL chave 447710001, tentativa imediata. Plan também adquire bloqueio. A conexão é descartada ao final. O guard não substitui isolamento nem identidade persistente.

MI00002 cria implantacao, configuracao_implantacao, capacidade e implantacao_capacidade. Cinco tabelas Core no total em TEST; FKs dependentes de usuários ficam para migrations posteriores. DEV não recebeu estas migrations nesta homologação.

## Evidências reportadas em 04/12/2026

- Seis testes unitários aprovados; primeira bateria integrada 22/22; complementar 8/8. Contagens não equivalem a cenários únicos.
- TM01–TM12 por provedor: matriz 24/24 concluída pelo responsável local, incluindo TM08 pela MI00002 real, sem histórico fictício. Plan final sem pendências e dois registros de sucesso por banco reportados.
- Auditoria NuGet sem vulnerabilidades reportadas após referência explícita Pkcs 10.0.13.
- DSF-OC-00009: dependência transitiva Pkcs 9.0.4 vulnerável, corrigida por referência explícita. DSF-OC-00010: guard SQL Server rejeitava conexão; conversão explícita e diagnóstico individual resolveram funcionalmente, causa isolada não comprovada. DSF-OC-00011: opções sqlcmd -h e -y 0 incompatíveis, removido -h e melhorado diagnóstico.

## Limitações e próximos passos

O executor de homologação v1.1.0 foi construído para MI00001; não executar regressão integrada sem adaptar à revisão MI00010. Os relatórios históricos não foram exportados; resultados acima são confirmações locais, não reexecução independente. Falhas são reportadas localmente; registro persistente de falhas ainda não implementado. A validação de estrutura atual verifica schemas e histórico, não todas as colunas/constraints. Identidade persistente, DEV/HML/PROD, SE/MT/VD, permissões operacionais, recuperação de commit incerto, refatoração e controles de produção permanecem pendentes. Não utilizar em produção. A versão atual usa certificado SQL Server confiado localmente; revisar TLS antes de produção. A tag proposta baseline-migrator-v0.1.0 representa a baseline homologada, não uma release de produção.

## Baseline estrutural MI00010

MI00003–MI00009 completam as 63 tabelas; MI00010 corrige a constraint de provedor no SQL Server e valida a existente no PostgreSQL. Dez registros de migrations por banco TEST. Auditor estrutural e executor semântico v0.1.3 adequados à revisão. Consulte [DSF-0007](DSF-0007-Homologacao-Estrutural.md) para evidências, ocorrências e limites. A homologação anterior MI00002 permanece como registro histórico.
