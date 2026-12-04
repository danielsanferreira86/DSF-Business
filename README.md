# DSF Business Starter Kit

## Objetivo

Plataforma modular para desenvolvimento de sistemas
empresariais, ERP, DMS e aplicacoes operacionais.

## Arquitetura

- Backend: C# / ASP.NET Core / .NET 10
- Frontend: React / TypeScript / Vite
- Mobile: React Native / Expo
- Persistencia: Dapper
- Bancos: SQL Server e PostgreSQL
- Arquitetura: Monolito modular

## Caracteristicas fundamentais

- Multiempresa e multifilial
- Suporte multibanco
- Seguranca granular
- Auditoria contextual e transacional
- Parametrizacao hierarquica
- Modularidade
- Identidade visual personalizavel
- Documentacao tecnica integrada

## Documentacao

- [Arquitetura e requisitos](docs/arquitetura/DSF-0001-Arquitetura-e-Requisitos.md)
- [Padroes de desenvolvimento](docs/desenvolvimento/DSF-0002-Padroes-de-Desenvolvimento.md)
- [Modelo conceitual](docs/banco-de-dados/DSF-0003-Modelo-Conceitual.md)
- [Modelo logico](docs/banco-de-dados/DSF-0004-Modelo-Logico.md)

- [Provisionamento e segurança](docs/banco-de-dados/DSF-0005-Provisionamento-e-Seguranca.md)

- [Versionamento do banco](docs/banco-de-dados/DSF-0006-Versionamento-do-Banco.md)

- [Homologação estrutural](docs/banco-de-dados/DSF-0007-Homologacao-Estrutural.md)

## Estrutura

| Diretorio | Responsabilidade |
|---|---|
| backend | API, Core, Business e modulos |
| apps | Aplicacoes web e mobile |
| packages | Bibliotecas compartilhadas |
| database | Scripts e migrations |
| docs | Documentacao versionada |
| scripts | Automacoes |
| tools | Ferramentas independentes .NET |
| tests | Testes automatizados |
| _local | Arquivos auxiliares locais, ignorados pelo Git |

## Situacao

Em desenvolvimento — provisionamento local DEV/TEST homologado; estrutura MI00010 homologada em TEST nos dois provedores (63 tabelas e 24/24 testes semânticos reportados); fechamento Git pendente.

## Validação

Windows PowerShell 5.1, a partir da raiz:

```powershell
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode Full
```

Modos adicionais: Guard, SqlServer, PostgreSql e Quick (com -Suite). Regressão Full homologada: 260/260; oito cenários negativos adicionais homologados separadamente. Consulte DSF-0005 para pré-requisitos e limitações. Credenciais fora do repositório.

## Migrator

```powershell
dotnet test .\DSF-Business.slnx --tl:off
.\scripts\database\Invoke-DsfDatabaseMigrator.ps1 -Provider SqlServer -Environment Test -Mode Plan
```

Para PostgreSQL, usar `-Provider PostgreSql`. Apply modifica o banco TEST; somente após revisão do Plan. Validate não conecta. Executor de homologação v1.1.0 requer adaptação à MI00010 antes de nova regressão. Consulte DSF-0006.

## Auditoria estrutural

Consulte DSF-0007 para os comandos, evidências e limites da baseline MI00010. DEV ainda não recebeu as migrations.

## Propriedade intelectual

Projeto privado.
Distribuicao e utilizacao sujeitas a autorizacao do titular.
