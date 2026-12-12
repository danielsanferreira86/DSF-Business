# DSF-Business — Contexto de continuidade

**Versão:** 1.0.0 — minuta para aceite de Daniel  
**Checkpoint:** 11/12/2026  
**Responsável:** Daniel Santos Ferreira  
**Natureza:** documento vivo local; não constitui autorização de implementação, produção ou commit.

## 1. Finalidade e precedência

Permitir a retomada do projeto entre sessões, preservando decisões, evidências, pendências e próximos passos. AGENTS.md, arquitetura DSF-0001, modelos DSF-0003/0004, manifesto e documentos oficiais continuam sendo as referências normativas. Divergências devem ser submetidas ao responsável, não resolvidas silenciosamente por este documento.

## 2. Direcionamento estratégico

DSF-Business é uma fundação ERP/DMS destinada a utilização real. O primeiro MVP comercial atenderá os negócios familiares Brasa na Garagem VG e Vadão Massas e Salgados, com a esposa e o enteado de Daniel como primeiros usuários. Priorizar compras de insumos, vendas, recebimentos, despesas e visão consolidada dos resultados. O objetivo imediato é apresentar uma interface funcional, avançando depois para operação real protegida.

Daniel solicitou interromper a expansão excessiva de testes hipotéticos e infraestrutura antecipada. Trabalhar por entregas funcionais completas, com testes proporcionais ao risco, segurança e integridade preservadas. Registrar melhorias não bloqueantes no backlog; não cancelar requisitos ou reduzir critérios oficiais sem aceite. Sempre que aplicável, entregar interface junto à funcionalidade. Não confundir demonstração visual com funcionalidade integrada ou autorização de produção.

## 3. Governança e metodologia

- Daniel: autoridade final sobre requisitos, decisões, execução, homologação e versionamento.
- ChatGPT: análise, planejamento, soluções e revisão das evidências.
- Codex: implementação, revisão, documentação e validação local conforme ordem autorizada e AGENTS.md.
- Agrupar atividades coerentes; evitar microaprovações e testes repetitivos sem justificativa.
- Diferenciar proposto, implementado, compilado, homologado, versionado e não verificado.
- Não declarar testes executados ou aceites sem evidência; regressões históricas não certificam alterações posteriores.
- Preservar migrations publicadas, compatibilidade multibanco e guardas de ambiente. Não executar comandos destrutivos, elevar permissões ou acessar produção sem autorização específica.
- Antes de alterar fontes, conferir versão atual; preferir arquivos completos ou pacotes com caminhos preservados. Não exportar segredos, credenciais ou identidades persistentes.

## 4. Arquitetura e referências

Monólito modular, .NET 10 / ASP.NET Core Web API, Dapper, SQL Server e PostgreSQL com paridade funcional; Core para contratos e infraestrutura, Business para cadastros compartilhados e Modules para extensões ERP/DMS. React/TypeScript para web; React Native/Expo previsto para mobile operacional. Frontend demonstrativo atual em frontend/; apps/web e apps/mobile são reservas, localização canônica ainda a deliberar. Azure adiado.

Preservar ADRs DSF-0001: identificação parametrizável, perfis de implantação, segregação de responsabilidades, hierarquia de parâmetros, acesso granular, cadastro unificado de pessoas, multiempresa/multifilial, compartilhamento parametrizável, identidade pessoal versus acesso, limites privilegiados, mobile operacional, central do desenvolvedor, provedores, auditoria híbrida, exclusão, concorrência e migrações. Consultar os textos oficiais para detalhes.

## 5. Ambientes e instalação real

A instalação limpa tem finalidade operacional: disponibilizar uma versão estável para a família enquanto Daniel continua desenvolvendo. DEV, TEST e futura produção devem permanecer independentes; HI09 é homologação descartável, nunca produção. Instalação inicial cria estrutura, catálogos, identidade e primeiro Implantador; atualizações posteriores devem preservar dados, usuários e configurações. Antes de dados reais, validar instalação/atualização, backup e recuperação, segurança, isolamento e critérios oficiais de liberação. Hospedagem, provedor inicial e procedimento de publicação ainda não definidos. Não há autorização de produção.

## 6. Convenções locais

Raiz: `C:\Users\danie\source\repos\DSF-Business`.

| Diretório | Finalidade |
|---|---|
| `_local/exports` | ZIPs e pacotes de comunicação |
| `_local/reports` | Relatórios e evidências |
| `_local/temp` | Scripts e cópias temporárias |
| `_local/logs` | Logs |
| `_local/identity` | Identidades protegidas; não exportar |
| `_local/backups` | Backups; não exportar indiscriminadamente |

Credenciais HI09 protegidas por DPAPI em `_local/temp/HI09/credentials`; nunca compartilhar. Este documento deve permanecer sem senhas, hashes de senha ou UUIDs de ambientes.

## 7. Checkpoint técnico e Git

- develop e referência local origin/develop: `837072a` (feat(database): enforce catalog and migration history contracts), conforme inventário de 11/12. Não equivale a consulta remota atual.
- 12 caminhos rastreados modificados, 11 com diferenças de conteúdo, 45 arquivos não rastreados; índice vazio. Não presumir que HEAD reproduz o estado local.
- Revisão MI00025; 25 migrations e seis seeds por provedor no estado local; 62/62 SHA-256 conferidos. MI00026 candidata histórica fora do manifesto, não aplicar.
- Regressão histórica 345/345 anterior ao conjunto atual; compilação histórica de 12 projetos e complementos HI09 aprovada conforme conversa, não nova execução.
- SecurityManager, Argon2id, repositório Implantador, auditoria transacional, enumeradores e SE00006 presentes localmente. Login frontend demonstrativo, sem autenticação real.
- SDK local 10.0.405 versus HEAD 10.0.404; reconciliar aceite e CPM. README/CHANGELOG e documentos apresentam marcos de épocas diferentes.
- Nenhum commit/push autorizado nesta consolidação. Revisar grupos do relatório 05 antes de versionar; separar alterações independentes e preservar main.

## 8. Homologação SecurityManager

| Etapa | Escopo | Estado histórico |
|---|---|---|
| HI01 | Configuração inválida | Concluída |
| HI02 | Ambientes não autorizados | Concluída |
| HI03 | Ausência de credencial | Concluída |
| HI04 | Identidade divergente | Concluída |
| HI05 | Cancelamento automático | Concluída |
| HI06 | Criação multibanco | Concluída no escopo histórico; aceite abrangente atual não verificado |
| HI07 | Duplicidade sequencial | Concluída |
| HI08 | Integridade dos registros | Concluída |
| HI09 | Auditoria da criação | Em andamento |

Indicador histórico: 8/9 etapas principais (88,89%), não percentual do MVP. Duplicidade concorrente e cancelamento interativo Create ainda pendentes; revogação de permissões temporárias deve ser conferida ao encerrar/interromper testes.

## 9. HI09 — planejamento recuperado

| Etapa | Escopo | Estado |
|---|---|---|
| HI09.01–04 | Estrutura, eventos, localização e diagnóstico | Concluídas; ausência de auditoria original confirmada |
| HI09.05.01 | Catálogo SE00006 | Aplicado e conferido nos TEST conforme aceite histórico |
| HI09.05.02 | Componente transacional e enumeradores | Implementado, compilação aprovada |
| HI09.05.03 | Cobertura integral | Implementada, compilação aprovada; funcional pendente |
| HI09.06.01 | Preparação isolada | Homologada |
| HI09.06.02 | Provisionamento físico | Homologada |
| HI09.06.03.01 | Bancos inicialmente vazios | Homologada |
| HI09.06.03.02 | Instalação limpa | Executada com sucesso |
| HI09.06.03.03 | Homologação definitiva da instalação | Homologada tecnicamente; R01–R03 encerradas |
| Próxima subetapa | Criação auditada do Implantador | Pendente; identificador ainda não formalizado |

HI09.06: checklist de preparação/instalação/validação funcional/regressão com 9/11 atividades concluídas (81,82%). Não misturar com 8/9 da homologação geral.

## 10. Decisões DA-HI09 aprovadas

- DA-HI09.01: evento `DSF_CRIACAO_USUARIO`, módulo DSF_CORE, obrigatório e ativo, nível integral 3, criticidade 3, origem Implantacao 8, entidade seguranca.usuario, INSERT, registro ID criado, responsável aplicativo NULL, identidade técnica obtida do banco; correlação UUID v7. SE00006 depende de MI00025 e SE00005. Não fabricar eventos retroativos.
- DA-HI09.02: TipoDadoAuditoria independente: Booleano 1, Inteiro 2, Decimal 3, Texto 4, Data 5, Hora 6, Opção 7, JSON 8.
- DA-HI09.03: CanalAcesso: Técnico 1, Web 2, Mobile 3, Desktop 4, API 5. ResultadoAuditoria: Sucesso 1, Falha 2, Bloqueado 3, Cancelado 4.
- DA-HI09.04: oito campos permitidos, recuperados dos valores persistidos: categoria_usuario, posicao_administrativa, login, nome_exibicao, situacao, exigir_troca_senha, perfil_id, versao. Nunca recuperar ou registrar senha/hash na auditoria. Usuário criado não é autor da própria criação.
- DA-HI09.05: bancos descartáveis independentes. Auditoria, usuário e vínculo na mesma conexão/transação, sem commit independente; falha implica rollback integral. PT004 abrangente continua aberta.

## 11. Evidências e proteções HI09

Ambos os provedores: `dsf_business_test_hi09`; identidades técnicas `dsf_hi09_migrator` e `dsf_hi09_app`. UUIDs distintos, persistentes e diferentes dos TEST principais. Cópia isolada em `_local/temp/HI09`; executores oficiais e bancos TEST principais preservados. Não usar migrador como identidade operacional. Validar destino, identidade, credenciais e permissões antes de qualquer escrita.

Por provedor: 68 tabelas, 25 migrations, 6 seeds, 31 registros de histórico e 31 checksums, zero usuários no último snapshot. Reexecução Apply 25 APPLIED; Seed 6 RECHECK/SUCCESS; histórico e fingerprints preservados. Contextos/eventos de auditoria 2→4; detalhes 0→0. Idempotência do histórico não significa ausência de novos eventos de auditoria. Inventário de tabelas não equivale à auditoria integral de colunas, índices e constraints.

R01: contagem separada scripts/seeds; R02: relatórios em `_local/reports/HI09`; R03: snapshots anteriores persistidos antes da reexecução. Encerradas no escopo HI09.06.03.03.

## 12. Próximo aceite funcional

| Cenário | SQL Server | PostgreSQL |
|---|---|---|
| HA01 — Criação auditada do Implantador | Pendente | Pendente |
| HA02 — Oito detalhes | Pendente | Pendente |
| HA03 — Identidade técnica e correlação | Pendente | Pendente |
| HA04 — Rollback por falha na auditoria | Pendente | Pendente |
| HA05 — Ausência de dados secretos | Pendente | Pendente |
| HA06 — Preservação dos eventos anteriores | Pendente | Pendente |

Antes de executar: fixar cópia candidata, revisar guardas e permissões mínimas, confirmar estado atual e autorização de Daniel; preparar evidências pré/pós e estratégia segura de rollback. Não excluir Implantadores dos TEST principais nem fabricar auditoria. Após aceite, tratar duplicidade concorrente, cancelamento interativo, revogação de permissões, regressão consolidada, documentação e versionamento. Manter API desligada enquanto permissões temporárias incompatíveis estiverem vigentes.

## 13. MVP.01 — planejamento oficial

Referências: `docs/casos-de-uso/DSF-CU-0001-Gestao-Comercial-Simplificada.md`, `DSF-CU-0001-Matriz-de-Aderencia.md` e `DSF-CU-0001-Plano-de-Entregas.md`. MVP.01 agrupa entregas, não substitui STs. Correspondência definitiva com STs e prazo ainda pendentes.

| Entrega | Escopo |
|---|---|
| MVP.01.01 | Fundação operacional: login, sessões, autorização, contexto e interface |
| MVP.01.02 | Empresa, estabelecimento e unidade gerencial |
| MVP.01.03 | Pessoas, fornecedores, medidas, produtos, insumos e apresentações |
| MVP.01.04 | Compras, itens e pagamentos |
| MVP.01.05 | Vendas, canais, descontos, taxas e recebimentos |
| MVP.01.06 | Despesas, retiradas e regime de caixa |
| MVP.01.07 | Dashboard e relatório consolidado |
| MVP.01.08 | Homologação comercial e implantação |

Próximo marco após SecurityManager: autenticação real frontend/Argon2id → primeiro acesso/troca obrigatória de senha → MFA → sessão → painel Implantador → cadastro organização. DL.11 auditoria, DL.12 interface responsiva, DL.13 implantação/backup/recuperação são transversais. Preservar DL.01–13, DA.01–09 comerciais e critérios de liberação oficiais. Não assumir prazo nem autorização de produção.

## 14. Backlog e limites

Prioridades oficiais do plano MVP: P0 impeditiva, P1 essencial, P2 evolutiva, P3 expansão. Não substituir pela classificação informal discutida posteriormente sem aceite.

| PT | Situação / prioridade oficial |
|---|---|
| PT001 | Instalação limpa: evidências HI09 positivas; encerramento formal pendente; P0 |
| PT002 | Backup/recuperação: aberta; P0 |
| PT003 | Equivalência semântica: parcial, condicionante de unicidade por caixa; P0 |
| PT004 | Auditoria direta: parcial; P0 no escopo MVP, postergação global exige aceite |
| PT005 | Desempenho: P2 para homologação ampliada; testes básicos/concorrência obrigatórios |
| PT006 | Auditoria física final: aberta; P0 |
| PT007 | OrigemAuditoria: contrato nominal 1–8 encerrado; não estender aceite a produtores futuros |
| PT008 | xUnit v3: encerrada no escopo histórico |
| PT009 | DatabaseMigrator: encerrada no escopo histórico |
| PT010 | Integração real API: aberta; P0 e autorização TEST específica |
| PT011 | TLS: implementação presente; aceite abrangente não verificado |

Preservar limites de OC-00018/19, MT0113, TM08 e demais termos oficiais. Não reabrir indiscriminadamente verificações já homologadas. Revisar divergências documentais e localização frontend antes de integração definitiva.

## 15. Retomada e manutenção deste documento

Na próxima sessão, ler este arquivo e AGENTS.md; recuperar somente documentos/fontes/evidências necessários à atividade. Confirmar aceite desta minuta, revisar checkpoint Git e plano de versionamento sem mutação automática. Regularizar documentação/versionamento mediante autorização, sem confundir alterações ainda pendentes com release homologada. Em seguida preparar a homologação funcional HA01–HA06 nos dois bancos HI09, com autorização própria.

**Comando de retomada sugerido:**

> Retomar DSF-Business pelo CONTEXTO_CONTINUIDADE.md. HI09.06.03.03 homologada tecnicamente, R01–R03 encerradas. Preservar bancos TEST principais e fontes oficiais durante homologação isolada. Revisar versionamento pendente e preparar a criação auditada do Implantador nos dois provedores, conforme HA01–HA06, sem ampliar o escopo nem executar testes sem autorização. Priorizar o MVP funcional e a futura implantação independente para uso real.

Atualizar após cada marco relevante: data, versão, etapa, evidências, decisões aprovadas, pendências, estado Git e próximo passo. Não substituir histórico por suposições. Manter alterações locais deste arquivo fora de commits até decisão explícita de Daniel.

## 16. Fontes da consolidação

- Documentação oficial: DSF-Documentacao-20261211-175440.zip, especialmente plano MVP.01.
- Inventários DSF-Contexto-20261211-175224.txt e DSF-Inventario-Local-20261211-175742.txt.
- DSF-Continuidade-HI09-20261211-175855.zip e verify-6faf47551c294bb983bce5ab079c53ae.zip.
- DSF-Auditoria-Continuidade-20261211-182125.zip, oito relatórios; SHA-256 9885d16a2656727e2acc5b7b71cfcdb07156e949dbaaed244f254a1fec58b31b conferido nesta consolidação.
- GPT-PT01.txt e GPT-PT02.txt: planejamento histórico, decisões DA-HI09 e aceites.
- Esclarecimentos de Daniel em 11/12/2026: foco funcional, usuários familiares reais e instalação independente durante desenvolvimento.

## 17. Histórico do ambiente de desenvolvimento

### 17.01 — Atualização do Visual Studio — 11/12/2026

- Visual Studio Community 2026 atualizado de 18.12.1 para 18.12.2.
- SDK adicional instalado: 11.0.101.
- SDK ativo do DSF-Business: 10.0.405 (preservado).
- Política de seleção do SDK: latestPatch.
- Nenhuma alteração necessária no global.json.
- Nenhuma atualização de dependências NuGet realizada.
- Estado Git antes/depois: sem diferenças aparentes.
- Verificação preliminar: aprovada.
- Validação de compilação: durante a próxima atividade normal.

Ressalva: a comparação do git status não comprova a
integridade do conteúdo dos arquivos previamente modificados.

### 17.02 — Limpeza do repositório — 11/12/2026

- Removidos nove arquivos .gitkeep redundantes.
- Preservados onze arquivos .gitkeep com finalidade
  arquitetural.
- Branch: develop.
- Commit: 19d592c.
- Descrição: chore(repository): remove redundant gitkeep files.
- Push pendente.
- Nenhuma necessidade de build ou testes para esta manutenção.
- Manutenção concluída.

### 17.03 — Regularização e sincronização do repositório

**Data:** 12/12/2026  
**Branch:** develop  
**Checkpoint:** ce8fd09  
**Situação:** Concluída.

Foram organizadas, revisadas e versionadas as implementações anteriormente pendentes, distribuídas em seis commits independentes.

- G00 — Limpeza dos arquivos .gitkeep redundantes.
- G01 — Atualização do SDK .NET para 10.0.405.
- G02 — Política de segurança TLS para ambientes locais.
- G03 — SecurityManager, Argon2id e auditoria transacional.
- G04 — Frontend demonstrativo.
- G05 — Documento de continuidade.

A inconsistência apresentada pelo Git no documento DSF-0009 foi regularizada mediante comprovação da equivalência dos hashes HEAD, INDEX e LOCAL, sem descarte de conteúdo.

A sincronização da branch develop com o GitHub foi realizada.

**Decisões complementares:**

- O CONTEXTO_CONTINUIDADE.md permanecerá versionado no Git até a disponibilização da primeira versão utilizável do sistema.
- A regularização do repositório não substitui a homologação funcional das implementações.
- Não foram executados novos builds, testes ou operações nos bancos de dados durante esta regularização.
- Durante a resolução de problemas técnicos, priorizar a compreensão das causas e o aprendizado, evitando fornecer apenas soluções prontas.

**Próxima atividade:** retomada da homologação funcional da auditoria de criação do Implantador — HI09.

## 18. Histórico deste documento

| Versão | Data | Alteração | Aceite |
|---|---|---|---|
| 1.0.0 | 11/12/2026 | Consolidação da minuta Codex, planejamento recuperado e estratégia MVP/implantação | Aprovado por Daniel |
| 1.0.1 | 11/12/2026 | Inclusão do histórico do ambiente de desenvolvimento e registro da atualização do Visual Studio | Aguardando Daniel |

Nenhum build, teste, acesso a banco, alteração de fonte
oficial ou operação Git foi realizado para produzir esta
consolidação documental. Estados históricos são limitados
às evidências e aceites disponíveis.
