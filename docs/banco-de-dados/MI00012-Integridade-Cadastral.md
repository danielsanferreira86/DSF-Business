# MI00012 — Integridade cadastral complementar

RI-CAD-004: pais_iso2 obrigatório e FK composta; BR exige estado. Alteração do ISO2 referenciado é bloqueada. Backend fornece ISO2 junto do ID.

RI-CAD-005: organização e estratégia são discriminadores obrigatórios, validados por FK. Estratégia 1 sem unicidade adicional; 2 por organização/tipo/número; 3 acrescenta país; 4 estado; 5 cidade. Índices únicos incluem inativos e garantem concorrência. Mudança de estratégia com documentos existentes bloqueada. Número comparado de forma binária, sensível a caixa, sem espaços ASCII nas extremidades; normalização de negócio fica no backend. País obrigatório a partir de 3, estado a partir de 4, cidade em 5. Coerência cidade/estado e autorização do catálogo por organização ainda requerem complemento.

RI-CAD-006: prefixo DSF_ obrigatório para nativos e reservado contra personalizados (inclusive caixa alternativa) em tipo_endereco, tipo_contato, tipo_documento, tipo_relacionamento e unidade_medida. Papel_pessoa é exclusivamente nativo e não foi alterado. Seeds futuros devem usar prefixo; unidades mantêm símbolo oficial separado. Não renomeia registros existentes: dados incompatíveis abortam migration. Proteção de alteração/exclusão de nativos permanece pendente.

Testes TS21–32 por provedor; regressão TS01–20. Testes de concorrência em duas sessões, estratégias 4/5 e alterações de escopo adicionais ainda pendentes. Não executado em banco nesta preparação. Aplicar apenas TEST. Não alterar MI00001–11.
