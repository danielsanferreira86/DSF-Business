# Changelog - DSF Business

Todas as alteracoes relevantes do projeto serao
documentadas neste arquivo.

## [Unreleased]

### Planned

- Restrições e índices (ST.01.06.07), auditoria, seeds e integridade.
- Adaptar executor de homologação à revisão MI00010 e evoluir Migrator.
- Integração dos oito testes negativos ao Validation Manager.
- Identificação persistente dos ambientes e controles de produção.

## [baseline-structure-v0.1.0] - 2026-12-04 (fechamento Git pendente)

### Added

- MI00003–MI00010 nos dois provedores; 63 tabelas por banco TEST.
- Auditor estrutural, testes semânticos v0.1.3 e DSF-0007.

### Fixed

- DSF-OC-00012 a DSF-OC-00017, detalhadas no DSF-0007.

### Validation

- Inventário MI00010 conforme; 575 comparações semânticas, 40 com revisão manual.
- 24/24 testes complementares, históricos preservados e ExitCode 0, conforme confirmação local. Sem aplicação em DEV.

## [baseline-migrator-v0.1.0] - 2026-12-04

### Added

- Manifesto SHA256, MI00001 e MI00002 para ambos os provedores, Migrator .NET 10 e solução SLNX.
- Executor de homologação v1.1.0 e documentação DSF-0006.

### Fixed

- DSF-OC-00009 a 00011, conforme DSF-0006.

### Validation

- 6 testes unitários, 22 + 8 verificações integradas, matriz 24/24 incluindo MI00002 real em TEST, conforme homologação local. Tag prevista para fechamento.

## [baseline-database-v0.1.0] - 2026-12-04

### Added

- Provisionamento DEV/TEST SQL Server e PostgreSQL (PV00001–PV00005 por provedor).
- Credenciais DPAPI, roles segregadas, isolamento e snapshots de segurança.
- Environment Guard v1.0.0 e Validation Manager v1.0.0.
- DSF-0005: provisionamento, segurança e evidências reportadas.

### Changed

- DSF-0002 v0.3.0: entregas agrupadas, regressão por marco e pasta _local ignorada.
- README com comandos de validação e estado do projeto.
- Executores integrados ao Guard: conexões v1.2.0; permissões e isolamento de ambos os provedores v1.1.0.

### Fixed

- Oito ocorrências DSF-OC-00001 a DSF-OC-00008, detalhadas no DSF-0005.

### Validation

- Full 260/260, ExitCode 0, nove credenciais preservadas; oito testes negativos adicionais homologados separadamente (268 distintos). Resultados reportados pelo responsável local.

## [Fundação arquitetural] - 2026-12-04

### Added

- Arquitetura inicial do DSF Business Starter Kit.
- Definicao dos 17 ADRs iniciais.
- Modelagem conceitual e logica de 63 entidades.
- Documentacao tecnica DSF-0001 a DSF-0004.
- Suporte arquitetural ao SQL Server e PostgreSQL.
- Estrutura inicial do monorepo.
- Padronizacao das ferramentas de desenvolvimento.

### Planned

- Implementacao fisica das entidades dos bancos de dados.
- Infraestrutura de migrations e seeds.
- Seguranca e auditoria.
- Backend, frontend e aplicacao mobile.
- Automacao de builds, testes e releases.
