-- MI00018 - Contextos de parametros e protecao do detalhe de auditoria.

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

IF EXISTS (SELECT 1 FROM core.parametro_definicao WITH (TABLOCKX, HOLDLOCK))
    THROW 51018, 'MI00018: classify existing parameter definitions before upgrade', 1;

ALTER TABLE organizacional.organizacao
ADD CONSTRAINT uq_organizacao_implantacao_id UNIQUE (implantacao_id, id);

ALTER TABLE core.parametro_definicao
ADD CONSTRAINT ck_parametro_definicao_tipo
CHECK (tipo_dado BETWEEN 1 AND 8);

ALTER TABLE core.parametro_escopo
ADD CONSTRAINT ck_parametro_escopo_tipo
CHECK (tipo_escopo BETWEEN 1 AND 5);

ALTER TABLE core.parametro_valor
ADD CONSTRAINT fk_parametro_valor_escopo
FOREIGN KEY (parametro_definicao_id, tipo_escopo)
REFERENCES core.parametro_escopo (parametro_definicao_id, tipo_escopo);

ALTER TABLE core.parametro_valor
ADD CONSTRAINT ck_parametro_valor_contexto
CHECK (
    (tipo_escopo = 1 AND organizacao_id IS NULL AND empresa_id IS NULL AND estabelecimento_id IS NULL)
    OR (tipo_escopo = 2 AND organizacao_id IS NOT NULL AND empresa_id IS NULL AND estabelecimento_id IS NULL)
    OR (tipo_escopo = 3 AND organizacao_id IS NOT NULL AND empresa_id IS NOT NULL AND estabelecimento_id IS NULL)
    OR (tipo_escopo = 4 AND organizacao_id IS NOT NULL AND empresa_id IS NOT NULL AND estabelecimento_id IS NOT NULL)
);

ALTER TABLE core.parametro_valor
ADD CONSTRAINT fk_parametro_valor_contexto_organizacao
FOREIGN KEY (implantacao_id, organizacao_id)
REFERENCES organizacional.organizacao (implantacao_id, id);

ALTER TABLE core.parametro_valor
ADD CONSTRAINT fk_parametro_valor_contexto_empresa
FOREIGN KEY (organizacao_id, empresa_id)
REFERENCES organizacional.empresa (organizacao_id, id);

ALTER TABLE core.parametro_valor
ADD CONSTRAINT fk_parametro_valor_contexto_estabelecimento
FOREIGN KEY (empresa_id, estabelecimento_id)
REFERENCES organizacional.estabelecimento (empresa_id, id);

CREATE UNIQUE INDEX ux_parametro_valor_implantacao
ON core.parametro_valor (parametro_definicao_id, implantacao_id)
WHERE tipo_escopo = 1;

CREATE UNIQUE INDEX ux_parametro_valor_organizacao
ON core.parametro_valor (parametro_definicao_id, implantacao_id, organizacao_id)
WHERE tipo_escopo = 2;

CREATE UNIQUE INDEX ux_parametro_valor_empresa
ON core.parametro_valor (parametro_definicao_id, implantacao_id, organizacao_id, empresa_id)
WHERE tipo_escopo = 3;

CREATE UNIQUE INDEX ux_parametro_valor_estabelecimento
ON core.parametro_valor (parametro_definicao_id, implantacao_id, organizacao_id, empresa_id, estabelecimento_id)
WHERE tipo_escopo = 4;

CREATE INDEX ix_modulo_dependencia_requerido
ON core.modulo_dependencia (modulo_requerido_id, modulo_id);

ALTER TABLE auditoria.evento_detalhe
ADD CONSTRAINT ck_evento_detalhe_protegido
CHECK (valor_protegido = 0 OR (valor_anterior IS NULL AND valor_novo IS NULL));
