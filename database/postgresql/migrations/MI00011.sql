-- MI00011 - Integridade declarativa de pessoas e contatos
-- Transaction controlled by DSF Database Migrator.
ALTER TABLE cadastro.pessoa ADD CONSTRAINT uq_pessoa_tipo UNIQUE (organizacao_id,id,tipo_pessoa);
ALTER TABLE cadastro.pessoa_fisica ADD COLUMN tipo_pessoa SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE cadastro.pessoa_fisica ADD CONSTRAINT ck_pessoa_fisica_tipo CHECK (tipo_pessoa = 1);
ALTER TABLE cadastro.pessoa_fisica ADD CONSTRAINT fk_pessoa_fisica_tipo FOREIGN KEY (organizacao_id,pessoa_id,tipo_pessoa) REFERENCES cadastro.pessoa (organizacao_id,id,tipo_pessoa);
ALTER TABLE cadastro.pessoa_juridica ADD COLUMN tipo_pessoa SMALLINT NOT NULL DEFAULT 2;
ALTER TABLE cadastro.pessoa_juridica ADD CONSTRAINT ck_pessoa_juridica_tipo CHECK (tipo_pessoa = 2);
ALTER TABLE cadastro.pessoa_juridica ADD CONSTRAINT fk_pessoa_juridica_tipo FOREIGN KEY (organizacao_id,pessoa_id,tipo_pessoa) REFERENCES cadastro.pessoa (organizacao_id,id,tipo_pessoa);
CREATE UNIQUE INDEX ux_pessoa_contato_principal ON cadastro.pessoa_contato (pessoa_id,tipo_contato_id) WHERE principal = TRUE AND ativo = TRUE;
