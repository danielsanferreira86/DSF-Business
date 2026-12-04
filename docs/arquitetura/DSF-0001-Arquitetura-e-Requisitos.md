---
id: DSF-0001
title: "Arquitetura e requisitos"
version: "0.4.0"
status: em-conferencia-documental
category: arquitetura
created: 2026-12-03
reviewed: 2026-12-04
---

# DSF Business Starter Kit — Arquitetura e requisitos iniciais

| Metadado | Valor |
|---|---|
| Documento | DSF-0001 |
| Versão documental | 0.4.0 |
| Data | 04/12/2026 |
| Estado | Baseline arquitetural e conceitual aprovada; homologação técnica pendente |
| Próxima etapa | ST.01.05.12 — Conferência documental |

## 1. Objetivo e escopo

Construir uma fundação comercializável e reutilizável para ERP, DMS e outras aplicações empresariais, com interfaces web e mobile, regras centralizadas e suporte a múltiplos bancos. O projeto terá repositório e versionamento próprios; AutoCore-DMS e o projeto FontData serão preservados. Reutilizar código próprio somente após revisão de dependências, qualidade e licenças.

O Starter Kit entrega infraestrutura, cadastros fundamentais, segurança, componentes visuais, parametrização, modularização, testes e documentação. Estoque, vendas, compras, financeiro, fiscal e módulos automotivos completos são extensões futuras. O núcleo não deve depender de regras específicas desses segmentos.

## 2. Arquitetura de referência

Proposta tecnológica a homologar: monólito modular, ASP.NET Core Web API (.NET 10), React/TypeScript/Vite no web, React Native/Expo no mobile, Dapper para persistência, SQL Server e PostgreSQL como primeiros provedores, xUnit e Vitest para testes, OpenAPI, GitHub Actions e Docker. SignalR é candidato para notificações. SQLite e sincronização offline ficam para evolução posterior.

- Core: autenticação, autorização, sessões, configuração, auditoria, persistência, módulos e infraestrutura.
- Business: organização, empresas, estabelecimentos, geografia, pessoas e cadastros comuns.
- Modules: funcionalidades específicas, dependentes do núcleo, nunca o inverso.
- Web: gestão e operação; mobile: exclusivamente operação e consulta.
- API: autoridade final de autorização, validação e regras de negócio.
- Identidade visual substituível: nome, logotipo, cores, fontes e temas, sem alterar regras de negócio.
- Módulos ativáveis com dependências, permissões, menus, endpoints e migrações controlados; ocultar menus não constitui segurança.

Estrutura preliminar do monorepo:

```text
backend/
  Core/
  Business/
  Modules/
  API/
apps/
  web/
  mobile/
packages/
  api-client/
  contracts/
  validations/
  permissions/
  design-tokens/
database/
tests/
docs/
scripts/
.github/
```

Compartilhar contratos, cliente API e tokens visuais quando aplicável, sem obrigar compartilhamento de componentes de interface web/mobile.

## 3. Registro de decisões arquiteturais (ADRs)

Os estados abaixo distinguem regras acordadas de propostas técnicas ainda sujeitas a homologação.

### ADR-001 — Identificação parametrizável
**Estado:** diretriz acordada; implementação pendente.

- BIGINT como chave primária interna e referência relacional.
- UUID v7 adicional para entidades operacionais conforme estratégia de implantação; não é obrigatório em todos os cenários.
- Código comercial independente de ambos os identificadores.
- Mesmo modelo físico em todos os perfis; UUID anulável quando a estratégia permitir, único quando preenchido.
- Estratégia tipada (Local/Hybrid), nunca um parâmetro isolado `UsaUUID`.
- Geração centralizada por serviço de identidade; UUID atribuído não deve ser alterado, reutilizado ou removido.
- Evolução de implantação mediante backup, preenchimento dos UUIDs faltantes, validação, migração e homologação.
- Dados de referência estáveis podem dispensar UUID, conforme classificação de entidades.
- Validar índices, ordenação UUID v7 por provedor, concorrência, desempenho e geração distribuída. BIGINT exposto a JavaScript deve ser representado sem perda de precisão, por exemplo como string.

### ADR-002 — Perfis de implantação
**Estado:** conceito acordado; nomes e matriz detalhada propostos.

| Perfil | Cenário | Identificação |
|---|---|---|
| Standalone | Um banco, uma empresa, um estabelecimento, operação centralizada | BIGINT; UUID opcional |
| Corporate | Multiempresa, multifilial ou mobile online | BIGINT + UUID obrigatório nas entidades definidas |
| Distributed | Bancos operacionais independentes ou offline | BIGINT local + UUID obrigatório nas entidades sincronizáveis |

A obrigatoriedade no Corporate é política preventiva do DSF, não necessidade técnica inerente ao mobile online ou a múltiplas filiais em banco único. A implantação define capacidades, não esquemas físicos alternativos. Alterações estruturais não são parâmetros operacionais comuns. Offline não integra a primeira entrega.

### ADR-003 — Segregação de responsabilidades
**Estado:** acordada.

Implantador: perfil nativo protegido, criado no bootstrap, exclusivo da administração técnica DSF; único autorizado a configurar implantação, topologia, estratégias, capacidades e migrações estruturais.

Administrador: administra regras do contratante, usuários, perfis e parâmetros operacionais dentro dos limites da implantação. Gerentes e demais perfis recebem permissões delegadas e escopos específicos.

Definições de perfis reservados podem residir no código; credenciais nunca devem ser fixadas no fonte. Usar credenciais individuais por instalação, armazenamento seguro e acesso DSF transparente e autorizado pelo contratante. Não conceder acesso comercial irrestrito ao Implantador por padrão.

### ADR-004 — Hierarquia de parametrização
**Estado:** conceito acordado; persistência pendente.

Níveis: Implantação → Organização → Empresa → Estabelecimento → Usuário.

Separar configuração estrutural, parâmetros de negócio, preferências pessoais e licenciamento. Sobrescritas somente quando expressamente permitidas pela definição do parâmetro; níveis inferiores não podem ultrapassar limites superiores de segurança. Definir tipos, escopos, valores padrão, validação, auditoria e resolução de precedência. Tabelas próprias versus mecanismo genérico tipado ainda serão avaliados.

### ADR-005 — Controle granular de acesso
**Estado:** conceito acordado.

RBAC com permissões por ação (ex.: `PESSOA.CONSULTAR`, `PESSOA.INCLUIR`, `IMPLANTACAO.CONFIGURAR`), escopo organizacional, empresarial, estabelecimento e canal. Perfis nativos protegidos; perfis operacionais personalizáveis. Não permitir delegação de permissões reservadas ou escalada de privilégios por combinação de perfis. Backend valida toda operação, independentemente da interface. Uma conta pode atuar em diferentes empresas/estabelecimentos com perfis distintos.

### ADR-006 — Cadastro unificado de pessoas
**Estado:** conceito acordado; campos e restrições a homologar.

Uma pessoa possui identidade única e múltiplos papéis comerciais (cliente, fornecedor, funcionário, vendedor, transportador etc.). Papéis comerciais não concedem acesso ao sistema. Dados pessoais compartilhados no limite da organização; condições comerciais específicas ficam vinculadas à empresa e ao módulo.

Modelo candidato:

| Entidade | Campos e responsabilidades principais |
|---|---|
| Pessoa | Id, UUID conforme estratégia, OrganizaçãoId, código, tipo PF/PJ, nome de exibição, situação, observações, auditoria, versão |
| PessoaFisica | PessoaId PK/FK, nome completo/social, CPF textual, nascimento, nacionalidade opcional |
| PessoaJuridica | PessoaId PK/FK, CNPJ textual preparado para formato alfanumérico, razão social, fantasia, abertura, natureza jurídica, CNAE |
| PessoaEndereco | PessoaId, tipo, país, cidade, CEP textual, logradouro, número textual, complemento, bairro, referência, coordenadas opcionais, principal, ativo |
| PessoaContato | PessoaId, tipo, descrição, valor, principal, verificação, ativo |
| PessoaDocumento | PessoaId, tipo, número, emissor, país/estado emissor, emissão, validade, ativo |
| PessoaRelacionamento | Vínculos entre pessoas, representantes e contatos |
| PapelPessoa | Catálogo de papéis comerciais |
| PessoaPapel | PessoaId, PapelId, EmpresaId, situação e vigência |

Normalizar documentos e validar unicidade no escopo autorizado quando informados. Permitir múltiplos endereços e contatos com principal por tipo/contexto. Não duplicar CPF/CNPJ nas tabelas de documentos. Inscrições fiscais e condições comerciais pertencem aos módulos apropriados. Preservar referências históricas; evitar alteração arbitrária PF/PJ. Aplicar minimização de dados e LGPD. Integrações candidatas: CEP, IBGE, validação CPF/CNPJ e consulta CNPJ, com adaptadores, cache e fallback. Merge de duplicidades fica para evolução.

### ADR-007 — Multiempresa e multifilial nativos
**Estado:** conceito acordado.

Hierarquia Organização → Empresa → Estabelecimento. Empresa representa a entidade jurídica; estabelecimento representa matriz ou filial. Mesmo uma implantação simples utiliza a hierarquia, sem expor complexidade desnecessária na interface.

Usuários, clientes e fornecedores compartilham identidade dentro da organização, com autorização por contexto. Empresas distintas preservam titularidade jurídica, financeira, fiscal e patrimonial. Organizações independentes devem permanecer isoladas. Relatórios podem consolidar dados autorizados sem eliminar sua origem.

### ADR-008 — Compartilhamento operacional parametrizável
**Estado:** conceito acordado; grupos e estratégias detalhadas propostos.

Separar escopo cadastral, escopo de gerenciamento e titularidade. Estratégias candidatas: Global (referências), Organizacional, Empresarial, Estabelecimento e Grupo. Cada domínio define quais estratégias admite. Administrador configura políticas permitidas dentro dos limites estruturais. Alterações com dados existentes exigem análise e eventual migração.

| Domínio | Diretriz |
|---|---|
| Usuários, pessoas, clientes, fornecedores | Identidade compartilhada na organização |
| Produtos, preços, condições comerciais | Escopo parametrizável |
| Estoque | Consulta e operação parametrizáveis; preservar titularidade e localização |
| Contas a pagar/receber | Gestão e execução parametrizáveis; preservar titularidade e origem |
| Vendas | Origem preservada |
| Caixa | Movimento vinculado ao estabelecimento executor |
| Fiscal | Responsabilidade do estabelecimento emitente |

Exemplo financeiro acordado: venda na filial A; filiais A/B/C/D podem receber parcelas conforme política. O título continua pertencendo à empresa e estabelecimento de origem; a baixa registra estabelecimento recebedor, operador, caixa, forma de pagamento, valores e data. Estratégias candidatas: Origem, Empresarial, Grupo e Centralizado. Pagamentos e recebimentos podem ter políticas distintas. Garantir baixa transacional, concorrência, idempotência e histórico. Recebimento entre pessoas jurídicas distintas exige análise intercompanhias; não liberar indiscriminadamente. Baixas offline ficam fora da primeira versão.

Estoque: distinguir consulta compartilhada, transferência, atendimento por outra filial e estoque centralizado; preservar propriedade, localização física e regras fiscais. Produto pode ter identidade comum e custos/preços/configurações por empresa ou estabelecimento.

Princípio: registros operacionais devem preservar titularidade, origem e execução quando aplicáveis. O Starter Kit entrega a infraestrutura de políticas; as tabelas financeiras e de estoque completas pertencem aos módulos futuros.

### ADR-009 — Identidade pessoal e identidade de acesso
**Estado:** aprovado explicitamente.

Pessoa e Usuario são entidades distintas. Todo usuário deve estar vinculado a uma pessoa, exceto Implantador e Administrador, para os quais o vínculo é opcional. Nem toda pessoa precisa de usuário. PessoaId anulável fisicamente, com obrigatoriedade validada pela categoria/perfil e pelo backend. Vínculo deve respeitar organização. Não permitir desvinculação ou remoção de perfil privilegiado que deixe conta operacional irregular.

Pessoa guarda documentos e dados pessoais; Usuario guarda login, nome de exibição, credenciais e estado de acesso. Desligamento revoga acesso e sessões sem apagar pessoa, papéis comerciais restantes ou histórico. Identidades de serviço serão separadas de contas humanas. Conta convencional vinculada exclusivamente a pessoa física, uma conta por pessoa na organização; identidades técnicas separadas.

### ADR-010 — Limites de contas privilegiadas
**Estado:** limites aprovados explicitamente.

| Categoria reservada | Limite ativo |
|---|---:|
| Implantador DSF | 1 |
| Administrador DSF | 1 reservado |
| Administradores do contratante | 4 |
| Total máximo | 6 |

Não distribuir perfis super indiscriminadamente. Limites protegidos no núcleo, não editáveis por parâmetros comuns. Limites por instalação, independentemente de empresas/filiais, conforme aprovação do bloco de segurança. Identificadores candidatos: `DSF_IMPLANTADOR`, `DSF_ADMINISTRADOR`, `CLIENTE_ADMINISTRADOR`.

Controlar promoção, ativação e substituição transacionalmente; preservar registros históricos, revogar sessões e auditar alterações. Impedir contorno por perfis personalizados. MFA obrigatório para contas privilegiadas; reautenticação crítica, recuperação protegida e matriz de delegação administrativa ainda exigem detalhamento. Nenhum perfil personalizado, isolado ou acumulado, pode reproduzir privilégios nativos. Validar categoria no backend, além das permissões delegáveis; impedir elevação de privilégios. A conta DSF reservada não implica acesso remoto oculto nem senha universal.

### ADR-011 — Mobile exclusivamente operacional
**Estado:** aprovado explicitamente.

Nenhum acesso administrativo pelo app, inclusive quando o usuário possui perfil administrativo no web. Regras e parâmetros são configurados exclusivamente no sistema principal por administradores ou gerentes autorizados. Mobile oferece consultas, operações e indicadores autorizados, seleção de contexto permitido e preferências visuais.

Primeiro acesso configura endereço e porta da API, não string ou credenciais do banco. Somente backend acessa o banco. HTTPS obrigatório; provisionamento por QR Code sem senhas é proposta. Tema e preferências visuais são locais; idioma/acessibilidade/notificações são sugestões a revisar.

Backend aplica restrição por canal e credenciais apropriadas, sem confiar em cabeçalho declarado pelo cliente. Mudanças de regras devem valer no servidor imediatamente; sincronização de capacidades atualiza interface sem reinstalação. SignalR é opcional para notificação. Offline futuro requer análise de conflitos, revogação e idempotência.

### ADR-012 — Central do Desenvolvedor e documentação integrada
**Estado:** diretriz acordada; implementação pendente.

Documentação Markdown versionada em `docs/` como fonte única, integrada à Central do Desenvolvedor em DEV. Prever navegação, pesquisa, sumário, links, diagramas Mermaid, destaque de código, versão, carregamento sob demanda e laboratório. Excluir rotas, endpoints e conteúdo técnico do pacote de produção; não basta ocultar menus. Manual do usuário poderá existir em produção, com autorização adequada. Metadados YAML (id, título, versão, estado, categoria, criação e revisão) são proposta de padronização. Definition of Done inclui documentação, ADRs afetadas, testes e versionamento.

### ADR-013 — Provedores de banco de dados
**Estado:** aprovado; homologação técnica pendente.

SQL Server e PostgreSQL são provedores oficiais, com equivalência funcional obrigatória. Referências de desenvolvimento: SQL Server Express e PostgreSQL 18. Versões mínimas suportadas serão determinadas por testes. Firebird e MySQL são possibilidades futuras, não compromissos de suporte. Usar SQL portátil quando possível e adaptadores específicos quando necessário. Homologar conectividade, migrações, integridade, concorrência e regras nos dois provedores.

### ADR-014 — Auditoria híbrida, contextual e transacional
**Estado:** estratégia aprovada; modelo físico e políticas detalhadas a homologar.

Auditoria centralizada no Core C#, complementada por mecanismos de banco para proteção e captura de alterações diretas nas estruturas monitoradas. Abranger aplicação, segurança, banco, integrações, processos automáticos e atualizações. Identificar executor humano ou técnico, contexto organizacional, empresa, estabelecimento, sessão, dispositivo, canal, instante UTC, entidade, registro, operação, resultado, versão da aplicação, correlação e justificativa quando exigida. Registrar valores anteriores e novos permitidos; nunca senhas, tokens ou segredos. Identidade da conexão direta não equivale necessariamente à identidade humana; exigir credenciais individualizadas quando aplicável.

Modelo candidato: `AuditoriaEvento` (contexto) e `AuditoriaDetalhe` (campo, tipo, valores anterior e novo), relação 1:0..N. `HistoricoAtualizacao` relaciona eventos à versão anterior/nova, início/fim, executor, build, commit e resultado. Distinguir mudanças feitas por usuário, sistema, integração, sincronizador, atualizador e SQL direto. Registrar alterações efetivadas na mesma transação; tentativas malsucedidas em mecanismo independente do rollback. Evitar duplicidade entre aplicação e triggers, inclusive em operações em lote. Testar contexto em conexões reutilizadas.

Central de Auditoria disponível em produção no web, com permissões e escopos específicos, filtros por período, executor, organização, empresa, filial, entidade, registro, operação, versão e origem, relatórios e exportações auditadas. Nenhuma categoria da aplicação, inclusive superusuários, pode editar ou excluir eventos. Auditoria crítica não pode ser desabilitada. Níveis aprovados conceitualmente: essencial (contexto), detalhado (diferenças), integral (estado permitido). Mínimos aprovados conceitualmente: integral para implantação, parâmetros, usuários/permissões e atualizações; detalhado para cadastros, estoque e financeiro; essencial para consultas sensíveis. Retenção, arquivamento, anonimização, proteção externa e verificação de integridade serão definidos posteriormente. Controle irrestrito do SGBD pode comprometer registros locais; não prometer inviolabilidade.

### ADR-015 — Política de exclusão
**Estado:** aprovado; implementação pendente.

Cadastros comuns sem movimentações ou vínculos impeditivos podem ser excluídos fisicamente, mediante autorização e auditoria. Com movimentações, preservar identidade e relacionamentos; permitir inativação ou exclusão lógica conforme política da entidade. Movimentações efetivadas não podem ser removidas nem ocultadas por exclusão lógica: corrigir mediante cancelamento, estorno, devolução ou reversão apropriada. Registros nativos protegidos não são excluíveis por operações convencionais. Auditoria somente sujeita a descarte protegido conforme retenção autorizada.

Distinguir ativo, inativo, excluído logicamente e arquivado. Preservar consultas históricas. Não reutilizar identificadores. Validar dependências e movimentações dentro de transação, com constraints complementares e proteção contra concorrência. Campos de situação, data, executor e motivo conforme necessidade da entidade; não acrescentar indiscriminadamente. Respeitar LGPD e obrigações de retenção, eliminação e anonimização. Política estrutural não pode ser contornada por parametrização do contratante.

### ADR-016 — Controle de concorrência híbrido
**Estado:** aprovado; implementação pendente.

Concorrência otimista como padrão cadastral, com `Versao BIGINT` independente de ROWVERSION ou xmin. Atualização condicionada ao identificador, escopo autorizado e versão original, incrementando a versão atomicamente. Ausência de linha afetada exige tratamento seguro de conflito ou indisponibilidade. Preservar edição do usuário, apresentar diferenças permitidas e exigir revisão antes de nova gravação; não sobrescrever automaticamente. Não manter transações abertas durante edição de telas.

Operações críticas (baixas, estoque, caixa, limites privilegiados, sequenciais e migrações) usam transações curtas, atualizações atômicas, constraints, isolamento e bloqueios quando necessários. Idempotência para operações suscetíveis a reenvio, especialmente mobile e integrações; proteger chave e resultado de forma transacional. Homologar conflitos, rollback, deadlocks, duplicidade e isolamento nos dois bancos. Alterações diretas autorizadas devem respeitar o controle de versão.

### ADR-017 — Versionamento e migrações
**Estado:** aprovado; implementação pendente.

Scripts SQL versionados por provedor, com identificadores equivalentes, em `database/sqlserver/` e `database/postgresql/`, separados em migrations, seeds, maintenance e validation. Padrão aprovado `MI00001.sql`, `SE00001.sql`, `MT00001.sql`, `VD00001.sql`. Migrações distribuídas são imutáveis; correções por novas migrações. Cargas nativas idempotentes; manutenção não executada automaticamente em atualização convencional. Versionar web, mobile, API e revisão do banco separadamente, com matriz de compatibilidade.

`HistoricoMigracao` candidato: código, descrição, provedor, checksum, versão, início/fim UTC, duração, executor, vínculo com atualização, situação e erro sanitizado. Registrar sucesso de modo consistente com a migração e falhas de modo recuperável. Atualizador identifica pendências, verifica checksums e dependências, valida ambiente e backup recuperável, ativa manutenção, drena operações incompatíveis, obtém bloqueio exclusivo, executa migrações ordenadas, valida integridade, registra auditoria e libera ambiente somente após sucesso. Em falha, rollback quando suportado; caso contrário, recuperação controlada, restauração ou correção. Não retomar automaticamente sem verificar estado. Não prometer reversão universal.

Preservar configurações existentes e personalizações em atualizações; inserir padrões somente para novos parâmetros ou escopos elegíveis. Alterações obrigatórias exigem migração explícita, justificativa e auditoria. Restauração de padrões somente por operação autorizada. Testar regressão dessas regras nos dois bancos. Proposta futura: DSF Database Manager para instalação, migração, diagnóstico, validação, cargas e relatórios; credenciais estruturais separadas das credenciais operacionais da API.

## 4. Inventário conceitual e decisões complementares

O inventário atualizado, atributos e relacionamentos estão em [DSF-0003](../banco-de-dados/DSF-0003-Modelo-Conceitual.md). As convenções físicas estão em [DSF-0002](../desenvolvimento/DSF-0002-Padroes-de-Desenvolvimento.md).

- DSF disponibiliza módulos; Implantador habilita os contratados; administrador do contratante administra sua utilização por empresa, sem ampliar o contrato. Usuários operam conforme permissões.
- Geografia global, carga inicial de países, UFs e municípios brasileiros; códigos oficiais para intercâmbio, sem UUID operacional obrigatório nessas referências.
- Organização isola dados; empresa e estabelecimento referenciam pessoa; matriz e filial na mesma entidade. Grupos de compartilhamento compostos por estabelecimentos.
- Identidade pessoal única por documento normalizado na organização; papéis por empresa; dados históricos relevantes preservados nas movimentações.
- RBAC aditivo por contexto, sem privilégios nativos em perfis personalizados; Argon2id, MFA privilegiado e revogação imediata no backend.
- Parâmetros: catálogo nativo separado dos valores; herança somente autorizada; validação tipada; justificativa quando exigida; segredos separados.
- Auditoria: UUID e correlação obrigatórios para eventos/operações correlacionáveis; níveis mínimos protegidos, append-only, falha de auditoria obrigatória impede commit; logs técnicos separados.
- Cadastros auxiliares específicos, unidades com precisão limitada, conversões comerciais por produto, referências econômicas normalizadas; módulos transacionais futuros.

## 5. Bootstrap e evolução

1. Identificar provedor e executar migrações iniciais versionadas.
2. Carregar perfis, permissões e referências nativas de modo idempotente.
3. Criar Implantador e reservar administração DSF com credenciais seguras.
4. Definir perfil e capacidades de implantação.
5. Criar organização, empresa e estabelecimento inicial.
6. Provisionar administrador do contratante.
7. Homologar integridade, segurança e operação; encerrar modo de implantação.

Retomada após falha sem duplicação de registros. Evoluções estruturais auditadas e controladas. Segredos fora do código e do aplicativo.

## 6. Auditoria e requisitos transversais

Auditoria deve distinguir eventos estruturais, administrativos e operacionais. Registrar responsável, contexto, instante UTC, ação, resultado e alterações relevantes; justificativa para mudanças críticas. Não registrar senhas, tokens ou segredos. Proteger histórico contra alteração arbitrária pela aplicação.

Estratégia híbrida aprovada na ADR-014; granularidade final, retenção e mecanismos específicos de proteção permanecem sujeitos à homologação. Exclusão, concorrência e migrações seguem ADRs 015–017.

Pilares de engenharia: documentação integrada e versionada; segurança por padrão; reutilização responsável; qualidade com testes e homologação; rastreabilidade de decisões e operações; usabilidade orientada ao usuário.

Outros requisitos: integridade referencial, transações, concorrência, isolamento de organizações, autorização server-side, migrações por provedor, testes de equivalência multibanco, documentação para compradores e acessibilidade. Evitar dependência exclusiva de recursos proprietários de um SGBD; usar adaptações quando necessárias para garantias equivalentes.

## 7. Roteiro inicial — estrutura do banco

| Etapa | Entrega |
|---|---|
| ST.01.01 | Revisar requisitos e ADRs deste documento |
| ST.01.02 | Definir nomenclatura |
| ST.01.03 | Padronizar tipos multibanco |
| ST.01.04 | Modelo conceitual |
| ST.01.05 | Modelo lógico, cardinalidades e relacionamentos |
| ST.01.06 | Scripts e migrações estruturais |
| ST.01.07 | Constraints e índices |
| ST.01.08 | Carga inicial nativa |
| ST.01.09 | Testes de integridade, isolamento e concorrência |
| ST.01.10 | Homologação e documentação do banco |

Metodologia: requisitos → regras → implementação → validação estática/técnica → homologação funcional → testes/regressão → documentação → versionamento. Não avançar com etapas parcialmente homologadas.

Após a fundação: persistência e API, autenticação, layout web, cadastros empresariais, usuários/perfis, parâmetros/auditoria, geografia/pessoas, módulos, dashboard, mobile, integração, segurança/regressão, automação, instalação e documentação comercial. Ordem e numeração macro serão revisadas após a etapa estrutural.

Estimativa preliminar discutida: 35–45 dias úteis para primeira versão comercial com mobile online, dedicação integral e reaproveitamento de código próprio. Não constitui compromisso; revisar após modelagem e inspeção de código. Offline e módulos completos não estão incluídos.

## 8. Checklist da revisão de 04/12/2026

- [x] Confirmar ADRs e distinguir regras aprovadas de propostas.
- [ ] Confirmar limites privilegiados por instalação e matriz de delegação/recuperação.
- [x] Definir estratégia de auditoria híbrida.
- [ ] Homologar retenção, granularidade e mecanismos de proteção.
- [x] Confirmar SQL Server e PostgreSQL como provedores iniciais.
- [x] Definir nomenclatura, tipos, UTC, precisão monetária e representação UUID.
- [x] Definir estratégias de concorrência e exclusão.
- [ ] Detalhar anonimização e unicidade.
- [ ] Definir isolamento organizacional, escopos e cardinalidades.
- [x] Aprovar conceitualmente grupos de compartilhamento e herança de parâmetros.
- [ ] Confirmar modelo de contas humanas, identidades de serviço e canais.
- [ ] Revisar inventário de tabelas e dependências de bootstrap.
- [x] Definir estratégia de migrações e exigência de testes multibanco.
- [ ] Homologar execução e recuperação nos dois provedores.
- [ ] Revisar internacionalização, campos customizados e licenciamento futuro.
- [ ] Aprovar modelo antes de executar DDL.

## Consolidação ST.01.05 — 04/12/2026

Baseline lógica aprovada por blocos; conferência documental e homologação física pendentes. Inventário: core 16, cadastro 23, organizacional 8, seguranca 12, auditoria 4; total 63. O DSF-0004 é a referência lógica complementar.

- Scripts MI00001.sql, SE00001.sql, MT00001.sql, VD00001.sql: sequências independentes de cinco dígitos, 00000 reservado; equivalência semântica entre provedores, checksum e imutabilidade após publicação. MI estrutural, SE idempotente, MT manual autorizado, VD somente leitura. Manifesto compartilhado com dependências e metadados por provedor quando necessário.
- Renomear historico_migracao para historico_script; acrescentar historico_carga_dados para API, arquivo, SQL e rotina. Cargas seletivas de países, estados e municípios na implantação ou sob demanda; IBGE local primeiro, API quando necessário, persistir seleção e pais necessários, fallback manual pendente de validação. Sem dependência externa para leitura local.
- DsfAutocomplete reutilizável: pesquisa por nome/sigla, três caracteres (UF dois), debounce 300 ms, limite inicial 20, cancelamento de respostas obsoletas; cache de referências públicas, nunca cache integral de pessoas privadas no frontend. Backend autorizado, normalização de acentos e paginação.
- Unidades nativas: UN, KG, G, MG, T, KM, M, CM, MM, M2, HA, M3, L, ML, H, MIN, S. UN inteira; demais até quatro casas conforme unidade e empresa. Outras unidades pelo contratante. API oficial homologada > arquivo oficial > seed > manual autorizado; disponibilidade de API Inmetro ainda não verificada.
- Pessoa física: nome social, identidade de gênero facultativa por catálogo e autodescrição opcional; distinguir ausência de informação de recusa explícita. Minimização e acesso restrito, sem efeitos automáticos sobre permissões ou condições comerciais. Município emissor opcional nos documentos.
- MULTIORGANIZACAO como capacidade; fuso IANA por estabelecimento; membros de grupos com períodos históricos. FKs compostas nos vínculos críticos; conflitos de compartilhamento bloqueiam acesso. Exclusão restritiva por padrão, sem cascata automática; exclusão autorizada explícita e transacional.
- Auditoria: níveis mínimos protegidos, criticidade, ordem de detalhes, evidência explícita de preservação de parâmetros em atualização; logs técnicos separados. Sem segredos. Retenção e proteção externa pendentes.
- Bootstrap: criar tabelas antes de FKs circulares, instalar proteções antes das cargas, registrar primeira MI atomicamente quando possível; autoria técnica sem usuário fictício, bloqueio exclusivo, retomada validada, credenciais estruturais separadas, operação somente após validação final.
- Roadmap pós-Starter Kit: catálogo oficial de tributos nacionais, estaduais e municipais, protegido e versionado; regras do contratante separadas, vigência e fotografia fiscal histórica. Avaliar fontes oficiais e API da Receita Federal; não confirmada API unificada. Nenhuma tabela fiscal nesta baseline.


## 9. Histórico documental

| Versão | Data | Alteração |
|---|---|---|
| 0.1.0 | 03/12/2026 | Consolidação inicial das discussões e ADRs 001–011; preparação da ST.01.01 |
| 0.2.0 | 04/12/2026 | ADRs 012–017, pilares de engenharia, inventário e checklist revisados; consolidação documental da ST.01.01 |

| 0.3.0 | 04/12/2026 | ST.01.02–04 aprovadas; proteção de superusuários, gestão contratual e inventário conceitual consolidados nos documentos 0002 e 0003. |
| 0.4.0 | 04/12/2026 | Consolidação ST.01.05 e adendos; conferência documental pendente |

Este documento registra a baseline conceitual. Não representa banco criado, código implementado ou testes executados. Alterações futuras devem atualizar o histórico e os ADRs afetados.
