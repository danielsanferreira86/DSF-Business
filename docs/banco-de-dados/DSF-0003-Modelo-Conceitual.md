---
id: DSF-0003
title: "Modelo conceitual"
version: "0.2.0"
status: em-conferencia-documental
category: banco-de-dados
created: 2026-12-04
reviewed: 2026-12-04
---

# DSF Business — Modelo conceitual

ST.01.04: oito blocos aprovados em 04/12/2026. Este inventário não é DDL. Tipos físicos, nulabilidade, constraints e ordem de criação serão homologados na ST.01.05. Referências: [Arquitetura](../arquitetura/DSF-0001-Arquitetura-e-Requisitos.md) e [Padrões](../desenvolvimento/DSF-0002-Padroes-de-Desenvolvimento.md).

## Convenções de leitura

`id`: BIGINT; `uuid`: conforme estratégia salvo indicação obrigatória; `versao`: BIGINT. A = campos de auditoria cadastral (criado_em_utc, criado_por_id, alterado_em_utc, alterado_por_id, conforme aplicabilidade); V = versao; U = uuid. Instantes UTC seguem DSF-0002. Os atributos abaixo são candidatos aprovados conceitualmente; complementos necessários serão registrados na modelagem lógica. Identidades e vínculos devem respeitar isolamento organizacional. Exclusão, concorrência e migrações seguem ADRs 015–017.

## ST.01.04.01 — Implantação e infraestrutura

| Entidade | Atributos e finalidade |
|---|---|
| core.implantacao | id, UUID obrigatório, codigo, descricao, situacao, implantado_em_utc, criado_em_utc, alterado_em_utc, V |
| core.configuracao_implantacao | implantacao_id (1:1), perfil_implantacao, estrategia_identificacao, alterado_em_utc, alterado_por_id, V |
| core.capacidade | Catálogo nativo de capacidades |
| core.implantacao_capacidade | Capacidades autorizadas por implantação |
| core.modulo | Catálogo de módulos disponíveis |
| core.modulo_dependencia | Dependências entre módulos |
| core.implantacao_modulo | Módulos contratados e habilitados |
| core.historico_script | Revisões, checksum, provedor, execução e resultado |
| core.historico_atualizacao | Histórico de versões, detalhado no bloco 07 |
| core.historico_carga_dados | Histórico de cargas SQL, API, arquivo e rotina |

Uma identidade de implantação por banco operacional; distinção de nós distribuídos futura. Perfis Standalone, Corporate, Distributed; estratégia Local/Hybrid. Capacidades: MULTIORGANIZACAO, MULTIEMPRESA, MULTIFILIAL, MOBILE_ONLINE, BANCO_DISTRIBUIDO, SINCRONIZACAO, COMPARTILHAMENTO_DOMINIOS. Só habilitar capacidades implementadas e compatíveis. Core protegido. Dependências devem ser satisfeitas; desativação não apaga histórico nem pode comprometer operações pendentes.

DSF desenvolvimento disponibiliza; Implantador autoriza módulos contratados; administrador do contratante gerencia utilização por empresa via empresa_modulo; usuários operam conforme permissões. Não ampliar contratação por configuração administrativa. Auditar toda a cadeia.

## ST.01.04.02 — Geografia

| Entidade | Atributos |
|---|---|
| cadastro.pais | id, nome(150), codigo_iso2(2), codigo_iso3(3), codigo_iso_numerico(3), codigo_bacen(4), codigo_telefonico(10), ativo, timestamps, V |
| cadastro.estado | id, pais_id, nome(150), sigla(10), codigo_oficial(30), ativo, timestamps, V |
| cadastro.cidade | id, pais_id, estado_id condicional, nome(150), codigo_oficial(30), ativo, timestamps, V |

País 1:N estados e cidades; estado 1:N cidades quando aplicável. Estado e cidade devem pertencer ao mesmo país. Brasil exige UF; código IBGE obrigatório para referência validada, admitindo cadastro manual pendente. ISO único; códigos oficiais únicos no contexto correspondente. Referências globais; BIGINT interno e códigos oficiais para intercâmbio, exceção à exigência operacional de UUID. Referências estrangeiras sem código exigem estratégia antes de sincronização. Carga inicial mínima de países; UFs e municípios seletivos ou sob demanda; estrangeiros sob demanda; CEP sob demanda. IBGE/ViaCEP por adaptadores, cache e fallback manual. Preservar referências históricas; seeds oficiais versionados e idempotentes.

## ST.01.04.03 — Organização

| Entidade | Atributos |
|---|---|
| organizacional.organizacao | id, U, implantacao_id, codigo(50), nome(150), descricao(500), ativo, A, V |
| organizacional.empresa | id, U, organizacao_id, pessoa_id, codigo(50), nome_exibicao(150), ativo, A, V |
| organizacional.estabelecimento | id, U, empresa_id, pessoa_id, codigo(50), nome_exibicao(150), tipo_estabelecimento SMALLINT, fuso_horario(100), ativo, A, V |
| organizacional.empresa_modulo | Vínculo empresa/módulo autorizado na implantação |
| organizacional.grupo_compartilhamento | id, U, organizacao_id, codigo(50), nome(150), descricao(500), ativo, A, V |
| organizacional.grupo_compartilhamento_membro | id, grupo_compartilhamento_id, estabelecimento_id, ativo, inicio_em_utc, fim_em_utc, A, V |
| organizacional.dominio_compartilhamento | Catálogo nativo de domínios e estratégias permitidas |
| organizacional.politica_compartilhamento | id, organizacao_id, dominio_compartilhamento_id, estrategia, grupo_compartilhamento_id, empresa_id, estabelecimento_id, ativo, V |

Implantação 1:N organizações; organização 1:N empresas; empresa 1:N estabelecimentos. Mesmo cliente simples tem os três níveis. Uma matriz por empresa operacional válida (tipo 1 matriz, 2 filial). Empresa e matriz podem referenciar a mesma pessoa jurídica; filial com CNPJ próprio tem identidade própria. Não transferir filial indiscriminadamente nem desativar matriz deixando empresa inconsistente. Depósito sem identidade operacional própria será local de estoque futuro.

Estratégias GLOBAL (somente referências autorizadas), ORGANIZACIONAL, EMPRESARIAL, ESTABELECIMENTO, GRUPO. Grupos compostos por estabelecimentos da mesma organização; associação em lote pela UI possível. Domínios candidatos PESSOAS, PRODUTOS, PRECOS, CONTAS_RECEBER, CONTAS_PAGAR, ESTOQUE. Separar consulta, operação e titularidade. Exemplo: recebimento em B de título originado em A mantém origem e registra executor, caixa, operador e valores; liquidação entre pessoas jurídicas exige análise intercompany. Não permitir alteração de política que inviabilize pendências. Precedência e combinações de escopo pendentes.

## ST.01.04.04 — Pessoas

| Entidade cadastro | Atributos |
|---|---|
| pessoa | id, U, organizacao_id, codigo(50), tipo_pessoa SMALLINT, nome_exibicao(200), observacoes TEXT, ativo, A, V |
| pessoa_fisica | pessoa_id PK/FK, nome_completo(200), cpf(11) condicional, nome_social(200), identidade_genero_id opcional, identidade_genero_autodeclarada(100) opcional, data_nascimento DATE, nacionalidade_pais_id |
| pessoa_juridica | pessoa_id PK/FK, razao_social(200), nome_fantasia(200), cnpj(14) condicional, data_abertura DATE, natureza_juridica_id (normalização bloco 08) |
| pessoa_endereco | id, U, pessoa_id, tipo_endereco_id, pais_id, cidade_id, codigo_postal(20), logradouro(200), numero(20), complemento(150), bairro(100), referencia(250), latitude/longitude DECIMAL(10,7), principal, ativo, A, V |
| pessoa_contato | id, U, pessoa_id, tipo_contato_id, descricao(100), valor(250), principal, verificado_em_utc, ativo, A, V |
| pessoa_documento | id, U, pessoa_id, tipo_documento_id, numero(50), orgao_emissor(100), pais_emissor_id, estado_emissor_id, data_emissao, data_validade, ativo, A, V |
| pessoa_relacionamento | id, U, pessoa_origem_id, pessoa_destino_id, tipo_relacionamento_id, data_inicio, data_fim, observacoes, ativo, A, V |
| papel_pessoa | Catálogo de papéis, ver bloco 08 |
| pessoa_papel | id, U, pessoa_id, papel_pessoa_id, empresa_id, data_inicio, data_fim, ativo, A, V |
| pessoa_atividade_economica | Associação de PJ a atividade principal/secundárias (bloco 08) |

Pessoa tem exatamente um complemento PF (1) ou PJ (2), criado atomicamente; concorrência do agregado. CPF/CNPJ normalizados únicos por organização quando presentes; nome repetido alerta, telefone/e-mail repetidos permitidos. CNPJ alfanumérico. Sem documento conforme contexto. Não revelar cadastro existente sem autorização. Endereço principal ativo único por tipo/pessoa; contatos principais por tipo conforme regra a detalhar. Documentos complementares com validação por tipo/país. Relacionamentos não concedem acesso nem substituem procurações. Papéis por empresa: CLIENTE, FORNECEDOR, COLABORADOR, TRANSPORTADORA, VENDEDOR, TECNICO, REPRESENTANTE; módulos podem ampliar. Crédito, condições, comissão, matrícula e especialidades pertencem aos módulos. Inativar papel sem apagar pessoa; preservar dados relevantes na fotografia transacional histórica. CNAE textual e natureza jurídica textual da proposta inicial substituídos por referências normalizadas no bloco 08.

## ST.01.04.05 — Segurança

| Entidade seguranca | Atributos |
|---|---|
| usuario | id, U, organizacao_id condicional, pessoa_id condicional, categoria_usuario, login(100), nome_exibicao(150), email_autenticacao(250), senha_hash(500), situacao, exigir_troca_senha, senha_alterada_em_utc, ultimo_acesso_em_utc, A, V |
| perfil | id, U, organizacao_id condicional, codigo(50), nome(100), descricao(500), nativo, protegido, ativo, A, V |
| permissao | id, modulo_id, codigo(150), nome(150), descricao(500), permite_web, permite_mobile, sensivel, delegavel, privilegio_nativo, ativo |
| usuario_perfil | id, usuario_id, perfil_id, empresa_id/estabelecimento_id condicionais, ativo, A, V |
| perfil_permissao | id, perfil_id, permissao_id, ativo, A, V |
| usuario_empresa | Escopo empresarial autorizado |
| usuario_estabelecimento | Escopo operacional autorizado |
| usuario_sessao | id, UUID obrigatório, usuario_id, dispositivo_id, empresa_id/estabelecimento_id condicionais, canal_acesso, endereco_ip(45), user_agent(500), iniciada_em_utc, ultima_atividade_em_utc, expira_em_utc, encerrada_em_utc, motivo_encerramento, revogada_por_id, V |
| usuario_dispositivo | id, uuid, usuario_id, identificador_dispositivo, nome_dispositivo, plataforma, canal_acesso, confiavel, primeiro_acesso_em_utc, ultimo_acesso_em_utc, revogado_em_utc, ativo |
| usuario_mfa | Fatores protegidos; estrutura técnica pendente |
| usuario_historico_acesso | Eventos de autenticação integrados à auditoria |
| usuario_token | Tokens temporários/refresh; guardar representação protegida, detalhes pendentes |

Categorias 1 Implantador DSF (1 ativo), 2 Admin DSF (1 reservado), 3 Admin contratante (até 4), 4 convencional (sem limite estrutural definido). Limites por implantação, transacionais. Situação 1 ativo, 2 inativo, 3 bloqueado, 4 aguardando ativação; bloqueio temporário separado. Convencional exige PF, uma conta por pessoa/organização; privilegiados vínculo opcional. Identidades técnicas separadas.

RBAC aditivo por contexto; acesso à empresa não implica acesso a todas as filiais. Permissões nativas estáveis MODULO.ENTIDADE.OPERACAO; operações além do CRUD. Nenhum perfil personalizado, nem união de perfis, reproduz privilégios super. Backend valida categoria, delegabilidade, escopo e impede concessão superior à própria. Mobile exclusivamente operacional inclusive administradores. Autorização exige sessão, categoria, canal, organização, empresa/estabelecimento, módulo, permissão e política aplicável. Menus não são segurança.

Argon2id; senha inicial individual temporária, troca obrigatória, recuperação por token único, MFA obrigatório privilegiados e parametrizável convencionais; tokens curtos e refresh rotativo revogável. Sem credenciais universais. Revogação imediata no backend, inclusive token não expirado. Dispositivo identificado por instalação/navegador, não IMEI/MAC. Defaults candidatos: 3 sessões, 30 min inatividade web, 8 h duração, 5 tentativas, 15 min bloqueio inicial, encerramento manual após revalidação. Histórico de login, falha, logout, expiração, revogação, bloqueio, recuperação, troca de senha, falha MFA e novo dispositivo. Matriz nativa e recuperação detalhadas posteriormente.

## ST.01.04.06 — Parâmetros

| Entidade core | Atributos |
|---|---|
| parametro_categoria | Agrupamento funcional |
| parametro_definicao | id, modulo_id, categoria_id, codigo(150), nome(150), descricao TEXT, tipo_dado, valor_padrao/minimo/maximo TEXT, obrigatorio, sensivel, editavel, exige_reinicio, exige_justificativa, ativo, V |
| parametro_escopo | Escopos autorizados por definição |
| parametro_valor | id, U, parametro_definicao_id, tipo_escopo, implantacao_id, organizacao_id, empresa_id, estabelecimento_id, valor, A, V |
| parametro_opcao | Opções válidas de enumeração |
| preferencia_usuario | Preferências individuais |

Estrutural separado (Implantador); segurança, operacional e integração conforme autorização; preferências pessoais. Herança implantação → organização → empresa → estabelecimento → usuário somente se definição permitir. Preferências não alteram regras operacionais. Precisão por empresa conforme DSF-0002, não por estabelecimento sem nova decisão. Tipos booleano, inteiro, decimal, texto, data, horário, enumeração, JSON; texto validado e interpretado pelo backend. Segredos em armazenamento protegido separado. Catálogo mantido pelo DSF; não criar parâmetros arbitrários. Preservar personalizações, distinguir herança de valor explícito; novo parâmetro recebe padrão; incompatibilidade exige migração auditada; restauração autorizada. Auditar escopo, antes/depois permitido, responsável, origem, justificativa, versão. Mudança de default herdado, cache e propagação pendentes.

## ST.01.04.07 — Auditoria

| Entidade | Atributos |
|---|---|
| auditoria.evento | id, UUID obrigatório, correlacao_uuid, implantacao_id, organizacao_id, empresa_id, estabelecimento_id, usuario_id, sessao_id, dispositivo_id, modulo_id, tipo_evento_id, origem, canal_acesso, entidade(150), registro_id, registro_uuid, operacao(50), resultado, descricao, justificativa, endereco_ip(45), identidade_tecnica(150), versao_aplicacao(50), ocorrido_em_utc |
| auditoria.evento_detalhe | id, evento_id, campo(150), tipo_dado, valor_anterior TEXT, valor_novo TEXT, valor_protegido |
| auditoria.tipo_evento | Catálogo de eventos |
| auditoria.politica_auditoria | Níveis de monitoramento com mínimos protegidos |
| core.historico_atualizacao | id, uuid, versao_anterior, versao_nova, build, commit_hash, iniciada_em_utc, finalizada_em_utc, usuario_id, identidade_tecnica, resultado, correlacao_uuid, mensagem_erro sanitizada |
| core.historico_script | Código, descrição, provedor, checksum, versão, início/fim UTC, duração, executor, vínculo atualização, situação, erro sanitizado |

Evento 1:0..N detalhes. Contextos condicionais conforme origem. Origens: 1 usuário, 2 sistema, 3 atualização, 4 migração, 5 integração, 6 sincronização, 7 SQL direto, 8 implantação. Identidades técnicas específicas; conexão direta não prova identidade humana. Correlação agrupa eventos de uma operação. Essencial = contexto; detalhado = diferenças relevantes; integral = campos permitidos. Mínimos integrais para implantação, parâmetros, usuários, perfis, permissões, módulos, atualizações e migrações; detalhados para cadastros, estoque e financeiro; essenciais para autenticação e consultas sensíveis. Contratante não reduz mínimos nem desativa auditoria obrigatória.

Core + triggers: SQL Server SESSION_CONTEXT, inserted/deleted; PostgreSQL set_config/current_setting local à transação, OLD/NEW. Testar pool, lote e não duplicação. Alteração e auditoria obrigatória no mesmo commit; falha impede conclusão; tentativas falhas registradas separadamente após rollback. Nunca registrar senha, hash, tokens completos, MFA, credenciais ou strings de conexão completas. Minimizar dados pessoais. Append-only, inclusive superusuários da aplicação; sem campos de alteração/ativo nos eventos. Privilégio máximo no SGBD pode comprometer histórico local. Central Web de produção com filtros, escopos, relatórios e exportação auditada; logs técnicos separados, correlação compartilhada. Índices por período, executor, entidade, registro e correlação; paginação; retenção/arquivamento protegido e integridade externa futuros, sem exclusão livre. Retenção e mecanismos físicos pendentes.

## ST.01.04.08 — Auxiliares

| Entidade cadastro | Atributos |
|---|---|
| unidade_medida | id, U, organizacao_id condicional, codigo(10), descricao(100), simbolo(10), grandeza, permite_fracionamento, casas_decimais_maximas, nativo, ativo, A, V |
| moeda | id, codigo_iso(3), codigo_iso_numerico(3), nome(100), simbolo(10), casas_decimais, ativo, A, V |
| tipo_endereco | id, codigo(50), nome(100), descricao(500), nativo, protegido, ativo, A, V |
| tipo_contato | Mesmo padrão, atributos específicos quando necessários |
| tipo_documento | Mesmo padrão, aplicabilidade PF/PJ e validações específicas |
| tipo_relacionamento | Mesmo padrão |
| papel_pessoa | Mesmo padrão, módulo de origem quando aplicável |
| atividade_economica | id, pais_id, codigo(20), descricao(500), atividade_superior_id opcional, nivel, sistema_classificacao(30), ativo, A, V |
| natureza_juridica | id, pais_id, codigo(20), descricao(250), ativo, A, V |
| identidade_genero | Catálogo facultativo de autodeclaração |
| feriado | id, U, organizacao_id condicional, pais_id, estado_id/cidade_id opcionais, data_feriado DATE, descricao(150), abrangencia, ativo, A, V |

Classificar nativos protegidos, referências oficiais e operacionais. Entidades específicas, não tabela genérica de valores. Seeds aprovados: UN inteira; KG, G, MG, T, KM, M, CM, MM, M2, HA, M3, L, ML, H, MIN, S até 4 casas. Precisão efetiva limitada pela empresa e unidade. Conversões comerciais por produto (caixa pode conter 12 ou 24 unidades), físicas universais futuras. Moedas globais BRL, USD, EUR, ARS, PYG, JPY; BRL inicial, sem multimoeda transacional nesta fase. Tipos de endereço RESIDENCIAL, COMERCIAL, ENTREGA, COBRANCA, FISCAL, OUTROS; contatos TELEFONE, CELULAR, WHATSAPP, EMAIL, SITE, OUTROS; documentos RG, CNH, passaporte, IE, IM, SUFRAMA e estrangeiros; relacionamentos sócio, representante, responsável financeiro e contato comercial. CNAE hierárquico seção/divisão/grupo/classe/subclasse; associação pessoa_atividade_economica com principal e secundárias. Natureza jurídica por FK. Feriados por data efetiva e abrangência nacional, estadual, municipal ou organizacional; calendário empresarial específico futuro. Regras de vencimento pertencem aos módulos. Cargas oficiais precisam de validação de fonte. Produtos, conversões comerciais, pagamentos, bancos, plano de contas, centros de custos e NCM/CFOP ficam nos módulos futuros.

## Relacionamentos centrais

```mermaid
erDiagram
    IMPLANTACAO ||--o{ ORGANIZACAO : contem
    ORGANIZACAO ||--o{ EMPRESA : agrupa
    EMPRESA ||--|{ ESTABELECIMENTO : possui
    ORGANIZACAO ||--o{ PESSOA : isola
    PESSOA ||--o| PESSOA_FISICA : complementa
    PESSOA ||--o| PESSOA_JURIDICA : complementa
    PESSOA ||--o{ PESSOA_PAPEL : exerce
    EMPRESA ||--o{ PESSOA_PAPEL : contextualiza
    PESSOA o|--o{ USUARIO : identifica
    USUARIO ||--o{ USUARIO_PERFIL : recebe
    PERFIL ||--o{ USUARIO_PERFIL : atribui
    PERFIL ||--o{ PERFIL_PERMISSAO : concede
    PERMISSAO ||--o{ PERFIL_PERMISSAO : integra
    EVENTO ||--o{ EVENTO_DETALHE : detalha
```

Diagrama parcial: exclusividade PF/PJ, vínculo obrigatório de usuário convencional e matriz única são regras adicionais; não são expressas integralmente pelas cardinalidades acima.

## ST.01.05 — Entrada e critérios de saída

1. Inventário definitivo e grafo de dependências; resolver bootstrap implantação/organização/pessoa/usuário/auditoria.
2. Dicionário de dados por bloco: tipos, nulabilidade, defaults, PK/FK, unicidade, checks, índices candidatos e escopos.
3. Resolver dependências circulares, cardinalidades, política de compartilhamento, precisão, segurança e histórico.
4. Revisar equivalência SQL Server/PostgreSQL e diagramas; homologar antes do DDL.

Pendências: campos de entidades apenas catalogadas, chaves compostas de isolamento, regras de unicidade com nulos, escopo de referências operacionais, bootstrap, recuperação privilegiada, retenção, anonimização, precisão e arredondamento fiscal, versões mínimas e testes. Nenhum banco ou tabela criado por esta documentação.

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


## Histórico

| Versão | Data | Alteração |
|---|---|---|
| 0.1.0 | 04/12/2026 | Consolidação dos oito blocos aprovados da ST.01.04 |
| 0.2.0 | 04/12/2026 | Consolidação ST.01.05 e adendos; conferência documental pendente |
