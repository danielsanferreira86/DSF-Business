-- MI00011 - Integridade declarativa de pessoas e contatos
-- Transaction controlled by DSF Database Migrator.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
ALTER TABLE cadastro.pessoa ADD CONSTRAINT uq_pessoa_tipo UNIQUE (organizacao_id,id,tipo_pessoa);
ALTER TABLE cadastro.pessoa_fisica ADD tipo_pessoa SMALLINT NOT NULL CONSTRAINT df_pessoa_fisica_tipo DEFAULT 1 WITH VALUES;
EXEC sys.sp_executesql N'ALTER TABLE cadastro.pessoa_fisica ADD CONSTRAINT ck_pessoa_fisica_tipo CHECK (tipo_pessoa = 1);';
EXEC sys.sp_executesql N'ALTER TABLE cadastro.pessoa_fisica ADD CONSTRAINT fk_pessoa_fisica_tipo FOREIGN KEY (organizacao_id,pessoa_id,tipo_pessoa) REFERENCES cadastro.pessoa (organizacao_id,id,tipo_pessoa);';
ALTER TABLE cadastro.pessoa_juridica ADD tipo_pessoa SMALLINT NOT NULL CONSTRAINT df_pessoa_juridica_tipo DEFAULT 2 WITH VALUES;
EXEC sys.sp_executesql N'ALTER TABLE cadastro.pessoa_juridica ADD CONSTRAINT ck_pessoa_juridica_tipo CHECK (tipo_pessoa = 2);';
EXEC sys.sp_executesql N'ALTER TABLE cadastro.pessoa_juridica ADD CONSTRAINT fk_pessoa_juridica_tipo FOREIGN KEY (organizacao_id,pessoa_id,tipo_pessoa) REFERENCES cadastro.pessoa (organizacao_id,id,tipo_pessoa);';
CREATE UNIQUE INDEX ux_pessoa_contato_principal ON cadastro.pessoa_contato (pessoa_id,tipo_contato_id) WHERE principal = 1 AND ativo = 1;
