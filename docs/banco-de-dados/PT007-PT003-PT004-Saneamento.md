# Origem de auditoria, equivalência e captura direta na MI00022

## Estado vigente — MI00025 (10/12/2026)

Esta seção prevalece sobre os estados históricos abaixo.

### Baseline e aceite técnico — DSF-OC-00017

MI00025 aplicada exclusivamente em SQL Server TEST e PostgreSQL TEST. Conforme evidências da ordem: TS113–TS122, 20/20 execuções aprovadas com rollback e sem resíduos detectados; regressão .NET com cobertura 345/345 (API 17, Domain 146, Infrastructure 176, Migrator 6); auditoria estrutural com seeds sem divergências reportadas, 245 FKs e 287 mapeamentos por provedor. Preservação reportada dos 29 registros históricos anteriores por provedor. Conferência pré-staging: 58 checksums anteriores preservados e 60 atuais compatíveis com o manifesto, conforme conferência registrada. Verificação dos bytes staged e auditoria de segurança ainda pendentes. Não implica homologação de produção.

- PT.007 encerrada no escopo do contrato nominal de OrigemAuditoria (DA-PT007.01); valores 1–8 permanentes. Integração às futuras escritas permanece requisito funcional; produtor, origem e ator distintos.
- PT.003 aberta: cinco códigos cadastrais com formato ASCII e prefixo reservado DSF_, quatro limites de 1–50 e unidade de medida 1–10; CodigoCatalogo disponível, integração às escritas pendente. Índices preservados; divergência de unicidade por caixa permanece condicionante. Dois CHECKs de histórico reforçados (categorias MI/SE/MT/VD, cinco dígitos não todos zero, SHA-256 hexadecimal ASCII minúsculo).
- Documentos: preservar texto e zeros à esquerda em toda a cadeia; rejeitar controles na entrada e definir normalização por tipo e emissor. Três estratégias de unicidade preservadas; tabuladores internos e formas Unicode composta/decomposta permanecem condicionantes. Eventual chave canônica depende de análise de colisões e autorização específica.
- Geografia: MI00024 preservada; aceite físico limitado ao contrato comprovado. Validação antes da persistência, catálogos ISO/IBGE e vínculos comerciais ficam para implementação funcional. Mantida a ressalva sobre a evidência final SQL Server do TS112 não revisada independentemente.
- PT.004 aberta, próxima ordem específica: política por entidade, produtor, ator, campos protegidos, rollback e deduplicação. Demais pendências anteriores preservadas; Azure adiado até interface apresentável.

Aceite técnico condicionado da DSF-OC-00017.06/.07 aprovado por Daniel em 10/12/2026. A publicação Git ainda não foi homologada. Evidências: pacote DSF-OC-00017-20261210T115037Z.zip; matriz das 13 disposições. Não repetir testes sem alteração relevante ou necessidade justificada.

## Estado histórico — MI00024 (09/12/2026)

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

## Decisões da DSF-OC-00017 — 10/12/2026

**DA-PT007.01.** Daniel S Ferreira aprovou a associação nominal da tabela PT.007 deste documento. Os códigos de Usuario (1) a Implantacao (8) são permanentes e não podem ser renumerados nem reutilizados. Origem descreve o tipo de operação, produtor identifica o componente que emite o evento e ator identifica a pessoa ou identidade técnica responsável. TS109 e os testes nominais do domínio são as evidências reaproveitadas. A integração do enum às futuras escritas continua pendente. RecordSeedAudit permanece com o comportamento homologado.

**DA-PT003.01.** A MI00025 exige ASCII alfanumérico ou sublinhado nos cinco catálogos. Os quatro tipos aceitam 1–50 caracteres e unidade de medida aceita 1–10. Para personalizados, DSF_ é reservado em todas as combinações de caixa ASCII. Nativos conservam o prefixo canônico. Descrições permanecem Unicode. A validação da entrada está disponível em CodigoCatalogo, e sua integração aos futuros fluxos de gravação permanece pendente. A decisão do responsável foi manter os índices globais e por organização e registrar a diferença de caixa como condicionante. A igualdade desses índices não é uma nova equivalência homologada.

**DA-PT003.02.** O número de documento permanece texto em toda a cadeia, inclusive em JSON, apresentação e intercâmbio. Preservar zeros à esquerda. A entrada deverá rejeitar controles e remover espaços externos, com apresentação separada. Caixa, espaços internos, pontuação e canonicidade dependem do tipo e do emissor. CPF numérico, CNPJ numérico ou alfanumérico conforme o futuro contrato oficial e documentos internacionais precisam de políticas próprias. A MI00025 preservou a coluna, as três estratégias de unicidade e as FKs. O DML mostrou que um tabulador interno ainda pode ser armazenado e que as formas Unicode composta e decomposta podem coexistir. A decisão sobre uma eventual chave física canônica depende do contrato por tipo, de uma análise de colisões em dados representativos e de autorização específica.

**DA-PT003.03.** O histórico armazena MI, SE, MT ou VD conforme a categoria, seguidos de cinco dígitos ASCII diferentes em conjunto de 00000. O checksum tem 64 dígitos hexadecimais ASCII minúsculos. O migrador confere o SHA-256 dos bytes das migrations e seeds do manifesto. A aceitação das categorias MT/VD na tabela não cria um modo de execução no migrador.

**DA-PT003.04.** Preservado o aceite físico de MI00024 para os dois códigos geográficos e a obrigatoriedade de estado na cidade BR. A existência no catálogo ISO/IBGE, a validação antes de conversões, a sincronização e os vínculos de cadastros comerciais ficam para a etapa funcional. A ressalva histórica sobre a revisão independente da evidência SQL Server do TS112 continua registrada.

A implantação desta rodada abrange somente TEST. A matriz detalhada das 13 disposições e as evidências de execução acompanham o pacote DSF-OC-00017. PT.003 continua aberta.
