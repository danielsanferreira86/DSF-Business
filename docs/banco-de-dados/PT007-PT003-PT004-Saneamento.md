# Origem de auditoria, equivalência e captura direta na MI00022

## Estado vigente — MI00024 (09/12/2026)

Os registros MI00022 abaixo são históricos.

Baseline MI00024 em TEST (SQL Server e PostgreSQL): 24 migrations e cinco seeds por provedor; 58/58 checksums e filtros Git conferidos na auditoria pré-commit. MI00001–MI00022 e seeds históricos preservados. Regressão .NET: 330/330 (API 17, Domain 131, Infrastructure 176, Migrator 6). Não implica homologação de produção.

MI00023: códigos de perfil de 1 a 50 caracteres ASCII (A–Z, a–z, 0–9, sublinhado); prefixo DSF_ reservado sem distinção de caixa ASCII para personalizados, prefixo canônico nos nativos protegidos. Descrições Unicode preservadas. TS110/TS111 aprovados em TEST. Preservar unicidade existente; diferença de caixa do sufixo nativo global registrada, sem ampliar o aceite para outras collations.

MI00024: país e país da cidade armazenados com dois caracteres ASCII maiúsculos; cidade brasileira exige estado. Validador de domínio com 31 casos adicionais. TS112 PostgreSQL aprovado; SQL Server aprovado conforme confirmação local após reorganização das fixtures negativas antes das positivas, sem alterar migration. Evidência JSON final do SQL Server ainda não revisada independentemente. CHECK não garante rejeição de toda entrada bruta antes de conversão/truncamento; validação de entrada no backend e integração do validador ao fluxo de gravação permanecem necessárias. Catálogo ISO oficial e IBGE ficam para os cadastros funcionais.

Inventário MI00024 conforme, zero diferenças estruturais; 245 relacionamentos FK e 287 mapeamentos de colunas por provedor, cobertura completa. 638 comparações equivalentes e 37 encaminhadas à revisão manual. PT.003 permanece aberta. PT.007: TS109 e mapeamento nominal 1–8 validados; aceite formal da adoção do enum na persistência ainda não registrado. PT.004 permanece aberta: política por entidade, produtor único, ator, campos protegidos, rollback e deduplicação. MT.01 encerrada no escopo autorizado; Azure adiado até interface apresentável. PT.001, PT.002, PT.005, PT.006, PT.010, TM08 isolado e revisão comercial SNI preservados; TM04 condicionado à política de bloqueio.

## Revisão das 37 disposições — MI00024

Classificação registrada no JSON estrutural: 16 equivalências estáticas, 13 condicionadas, seis diferenças intencionais, uma divergência corrigida e uma equivalência comprovada para código de perfil. Todas as assinaturas conferem com o catálogo; isso não encerra a revisão funcional.

| Objeto | Disposição registrada | Fundamento e limite |
|---|---|---|
| `auditoria.contexto_transacao.transacao_id` | diferença intencional | Identificador local da transação, sessão ou principal obtido do motor. O trigger valida a origem do valor e seu vínculo à transação. |
| `auditoria.contexto_transacao.conexao_id` | diferença intencional | Identificador local da transação, sessão ou principal obtido do motor. O trigger valida a origem do valor e seu vínculo à transação. |
| `auditoria.contexto_transacao.identidade_tecnica` | diferença intencional | Identificador local da transação, sessão ou principal obtido do motor. O trigger valida a origem do valor e seu vínculo à transação. |
| `auditoria.contexto_transacao.criado_em_utc` | diferença intencional | SYSUTCDATETIME captura o instante da avaliação. CURRENT_TIMESTAMP fixa o início da transação. Ambos representam um instante UTC; não usar este campo para ordenar eventos dentro da transação. |
| `cadastro.cidade.uq_cidade_pais_estado_id` | equivalência estática | A chave ordenada contém id, PK obrigatória e única nos dois catálogos. A diferença do tratamento de NULL em estado_id não admite uma segunda linha com o mesmo id. |
| `auditoria.evento_detalhe.ck_evento_detalhe_protegido` | equivalência estática | Os dois predicados exigem NULL nos valores anterior e novo quando o indicador é verdadeiro. Prova operacional adicional no teste AuditPool. |
| `cadastro.cidade.ck_cidade_br_estado` | equivalência condicionada | UPPER(pais_iso2) e estado obrigatório para BR. Equivalência para os códigos ISO ASCII. A collation fora do domínio ISO precisa de política explícita. |
| `cadastro.cidade.ck_cidade_pais_iso2_formato` | equivalência condicionada | Formato ASCII armazenado; TS112 aprovado conforme evidências e confirmação local acima. Catálogo oficial e conversões anteriores ao CHECK não cobertos. |
| `cadastro.pais.ck_pais_iso2_formato` | equivalência condicionada | Formato ASCII armazenado; TS112 aprovado conforme evidências e confirmação local acima. Catálogo oficial e conversões anteriores ao CHECK não cobertos. |
| `cadastro.pessoa_documento.ck_documento_numero` | equivalência estática | LTRIM/RTRIM sem argumento e btrim sem argumento retiram o espaço ASCII nas extremidades. A verificação do comprimento evita o padding da igualdade textual no SQL Server. |
| `cadastro.tipo_contato.ck_tipo_contato_prefixo` | equivalência condicionada | Prefixo nativo DSF_ literal, reserva sem distinção de caixa para os códigos ASCII. UPPER e a collation podem divergir em caracteres Unicode; a política de equivalência Unicode requer decisão de negócio. |
| `cadastro.tipo_documento.ck_tipo_documento_prefixo` | equivalência condicionada | Prefixo nativo DSF_ literal, reserva sem distinção de caixa para os códigos ASCII. UPPER e a collation podem divergir em caracteres Unicode; a política de equivalência Unicode requer decisão de negócio. |
| `cadastro.tipo_endereco.ck_tipo_endereco_prefixo` | equivalência condicionada | Prefixo nativo DSF_ literal, reserva sem distinção de caixa para os códigos ASCII. UPPER e a collation podem divergir em caracteres Unicode; a política de equivalência Unicode requer decisão de negócio. |
| `cadastro.tipo_relacionamento.ck_tipo_relacionamento_prefixo` | equivalência condicionada | Prefixo nativo DSF_ literal, reserva sem distinção de caixa para os códigos ASCII. UPPER e a collation podem divergir em caracteres Unicode; a política de equivalência Unicode requer decisão de negócio. |
| `cadastro.unidade_medida.ck_unidade_medida_prefixo` | equivalência condicionada | Prefixo nativo DSF_ literal, reserva sem distinção de caixa para os códigos ASCII. UPPER e a collation podem divergir em caracteres Unicode; a política de equivalência Unicode requer decisão de negócio. |
| `core.historico_script.ck_historico_script_checksum` | equivalência condicionada | O migrador valida código/categoria e SHA hexadecimal ASCII sobre os bytes reais. CHECKs físicos usam LIKE binário ou regex. Falta prova para inserções manuais contendo caracteres de controle. |
| `core.historico_script.ck_historico_script_codigo` | equivalência condicionada | O migrador valida código/categoria e SHA hexadecimal ASCII sobre os bytes reais. CHECKs físicos usam LIKE binário ou regex. Falta prova para inserções manuais contendo caracteres de controle. |
| `core.historico_script.ck_historico_script_provedor` | diferença intencional | Cada banco exige seu próprio nome canônico. O migrador confere o nome contra o provedor conectado. |
| `core.historico_script.ck_historico_script_utc` | diferença intencional | SQL Server conserva e verifica o offset zero. PostgreSQL normaliza o instante e perde o offset original. O produtor deve validar a representação UTC antes do envio. |
| `core.parametro_definicao.ck_parametro_definicao_padrao` | divergência de contrato corrigida | MI00021 limitava domínio e precisão frente ao contrato. MI00022 verifica limites, defaults, valores e preferências existentes, amplia BIGINT e horário, compara faixas sem arredondar na quarta casa. TS105 contém vetores dos limites. |
| `core.parametro_definicao.ck_parametro_definicao_tipo` | equivalência estática | Intervalo inclusivo de 1 a 8 nos dois provedores. |
| `core.parametro_escopo.ck_parametro_escopo_tipo` | equivalência estática | Intervalo inclusivo de 1 a 5 nos dois provedores. |
| `core.parametro_opcao.ck_parametro_opcao_codigo` | equivalência estática | Alfabeto ASCII de letras maiúsculas, dígitos e sublinhado. SQL traduz para A com verificação binária e comprimento, PostgreSQL usa regex com collation C e limite da coluna. |
| `core.parametro_valor.ck_parametro_valor_contexto` | equivalência estática | Quatro ramos tornam obrigatória apenas a hierarquia correspondente ao escopo. As FKs compostas controlam vínculos cruzados. |
| `core.perfil_capacidade.ck_perfil_capacidade_perfil` | equivalência estática | OR de três constantes e ANY de 1, 2 e 3 sobre uma coluna inteira têm a mesma tabela-verdade. |
| `seguranca.perfil.ck_perfil_codigo_nativo` | equivalência comprovada para o código de perfil | MI00023 e TS110: ASCII explícito e prefixo reservado. Diferença de unicidade por caixa do sufixo nativo global registrada; preservar contrato existente. |
| `cadastro.pessoa_documento.ux_documento_estrategia_3` | equivalência condicionada | ck_documento_abrangencia exclui NULL na coluna de emissor da estratégia. A comparação textual de numero depende da collation. Falta contrato comum de normalização para caixa, acentos e Unicode. |
| `cadastro.pessoa_documento.ux_documento_estrategia_4` | equivalência condicionada | ck_documento_abrangencia exclui NULL na coluna de emissor da estratégia. A comparação textual de numero depende da collation. Falta contrato comum de normalização para caixa, acentos e Unicode. |
| `cadastro.pessoa_documento.ux_documento_estrategia_5` | equivalência condicionada | ck_documento_abrangencia exclui NULL na coluna de emissor da estratégia. A comparação textual de numero depende da collation. Falta contrato comum de normalização para caixa, acentos e Unicode. |
| `core.implantacao.ux_implantacao_singleton` | equivalência estática | MI00002 cria índice único sobre constante 1 nos dois provedores. SQL Server usa coluna calculada persistida. A prova estática depende do DDL protegido; coletar expressão calculada para detectar alteração direta de catálogo. |
| `core.parametro_valor.ux_parametro_valor_empresa` | equivalência estática | O CHECK de forma do contexto torna obrigatória cada coluna territorial da chave filtrada para este escopo. Chave não contém NULL nas linhas indexadas. |
| `core.parametro_valor.ux_parametro_valor_estabelecimento` | equivalência estática | O CHECK de forma do contexto torna obrigatória cada coluna territorial da chave filtrada para este escopo. Chave não contém NULL nas linhas indexadas. |
| `core.parametro_valor.ux_parametro_valor_organizacao` | equivalência estática | O CHECK de forma do contexto torna obrigatória cada coluna territorial da chave filtrada para este escopo. Chave não contém NULL nas linhas indexadas. |
| `organizacional.politica_compartilhamento.ux_politica_ativa_empresa` | equivalência estática | ck_politica_compartilhamento_1 obriga a chave da estratégia nas linhas indexadas. Ativo e estratégia filtram a mesma população em ambos os motores. |
| `organizacional.politica_compartilhamento.ux_politica_ativa_estab` | equivalência estática | ck_politica_compartilhamento_1 obriga a chave da estratégia nas linhas indexadas. Ativo e estratégia filtram a mesma população em ambos os motores. |
| `organizacional.politica_compartilhamento.ux_politica_ativa_grupo` | equivalência estática | ck_politica_compartilhamento_1 obriga a chave da estratégia nas linhas indexadas. Ativo e estratégia filtram a mesma população em ambos os motores. |
| `organizacional.politica_compartilhamento.ux_politica_ativa_org` | equivalência estática | ck_politica_compartilhamento_1 obriga a chave da estratégia nas linhas indexadas. Ativo e estratégia filtram a mesma população em ambos os motores. |

As 13 disposições condicionadas não são encerradas por esta atualização documental. As cinco regras de prefixo cadastral, dois CHECKs de histórico e três índices documentais exigem revisão de contrato e limites; os três CHECKs geográficos ficam condicionados ao escopo de entrada e catálogo descrito acima.


Revisão técnica de 09/12/2026, candidata à homologação. A baseline Git foi a658ecf em develop. O catálogo TEST tem 68 tabelas por provedor. As 35 disposições manuais ainda correspondem aos objetos da auditoria estrutural.

## PT.007 — Origem do evento

| Código persistido | Domínio C# | Contrato conceitual / lógico |
|---:|---|---|
| 1 | Usuario | Usuário |
| 2 | Automatica | Sistema / rotina |
| 3 | Atualizacao | Atualização |
| 4 | Migracao | Migração |
| 5 | Integracao | Integração |
| 6 | Sincronizacao | Sincronização |
| 7 | BancoDireto | SQL direto |
| 8 | Implantacao | Implantação |

A associação consta dos modelos DSF-0003 e DSF-0004, na descrição de auditoria.evento. A ADR-014 distingue o produtor do evento, a origem e o ator. Um login técnico de banco, sozinho, não identifica a pessoa responsável.

O método RecordSeedAudit do DatabaseMigrator informa 3 explicitamente para a atualização por seed. O diagnóstico AuditPool usa 4 em uma fixture. O enum de domínio continua sem uso na gravação. A MI00009 valida a faixa por ck_evento_1 e a MI00020 protege o contexto. TS109 gravou e releu as oito origens, rejeitou 0 e 9 pela restrição correta e verificou a ausência dos eventos após rollback nos dois motores. TS103, TS108 e AuditPool verificaram contexto, isolamento e rollback. O teste de domínio passou a verificar cada membro nominal. A adoção do enum na persistência aguarda homologação humana.

## PT.003 — Resultados e decisões necessárias

O catálogo classificou 638 comparações como equivalentes e encaminhou 35 para revisão. As disposições históricas compreendem 16 equivalências estáticas, seis diferenças intencionais, uma divergência previamente corrigida e 12 comparações condicionadas. Foram avaliados 192 vetores por motor para essas 12, consultando a definição dos CHECKs no próprio catálogo. Para os índices, a sondagem mediu a igualdade do número com as demais chaves fixas. T, F e U representam os três resultados lógicos de SQL. Um predicado desconhecido não prova que a coluna aceita NULL.

- Os cinco prefixos de cadastro, o checksum e o código de histórico coincidiram em todos os vetores correspondentes. Isso delimita a equivalência à amostra examinada.
- O predicado da cidade diferiu para BR seguido de espaço e estado nulo. A coluna comporta dois caracteres. A expressão isolada com entrada de três caracteres não demonstra uma cidade inválida persistida.
- Em uma inserção real de perfil personalizado, o prefixo formado por D, U+017F (s longo), F e sublinhado passou no SQL Server e foi rejeitado pelo PostgreSQL por ck_perfil_codigo_nativo. A política para equivalências Unicode do prefixo reservado exige decisão.
- Nos índices de documento das estratégias 3, 4 e 5, a igualdade isolada de A e A seguido de espaço diferiu. Na fixture real com colisão, o SQL Server rejeitou pelo índice único correspondente e o PostgreSQL por ck_documento_numero. Sem colisão, ambos rejeitaram pelo CHECK. A precedência dos diagnósticos difere. O ensaio não demonstrou duplicidade persistida.

Para o perfil, decidir se apenas as variantes ASCII de DSF_ reservam o prefixo ou se uma lista explícita de equivalentes Unicode também deve ser reservada. Após a decisão, propor uma nova migration que imponha o mesmo predicado nos dois motores, revise previamente os dados existentes e inclua o caso U+017F na regressão. A política para Unicode, controles e collation além dos vetores testados permanece aberta.

## PT.004 — Limites da captura direta

Os dois catálogos e o inventário histórico têm as mesmas 68 tabelas. A matriz de entrega discrimina 408 combinações de tabela, motor e operação. Cada célula distingue obrigatoriedade, evidência observada e lacunas. Nos dois motores, fixtures criadas na própria transação comprovaram a rejeição de UPDATE e DELETE em contexto, evento e detalhe. AuditPool comprovou a rejeição de detalhe protegido com valor, ausência de resíduos e isolamento após reutilização física.

O histórico do migrador e o evento explícito de atualização de parâmetros não demonstram captura automática de escrita arbitrária. A política detalhada da ADR-014 requer definir, por operação de domínio, produtor único, ator, campos permitidos e correlação, inclusive para lotes e tentativas malsucedidas. O inventário inclui 62 tabelas descritas sem emissão automática no DDL e seis com tratamento específico. A captura direta integral, a ausência de duplicidade entre produtores e a atribuição humana permanecem pendentes.

As matrizes detalhadas, vetores, resultados por cenário e inventários estão no pacote local da rodada PT007-003-004-20261209-173900.
