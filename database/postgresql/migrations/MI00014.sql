-- MI00014 - PC-CAD-001/002. Transaction managed by Migrator.
ALTER TABLE cadastro.cidade ADD estado_chave BIGINT NULL;
UPDATE cadastro.cidade SET estado_chave=COALESCE(estado_id,0);
ALTER TABLE cadastro.cidade ALTER COLUMN estado_chave SET NOT NULL;
ALTER TABLE cadastro.cidade ADD CONSTRAINT ck_cidade_estado_chave CHECK (estado_chave=COALESCE(estado_id,0) AND (estado_id IS NULL OR estado_id>0));
ALTER TABLE cadastro.pessoa_documento ADD estado_emissor_chave BIGINT NULL;
UPDATE cadastro.pessoa_documento SET estado_emissor_chave=COALESCE(estado_emissor_id,0);
ALTER TABLE cadastro.pessoa_documento ALTER COLUMN estado_emissor_chave SET NOT NULL;
ALTER TABLE cadastro.pessoa_documento ADD CONSTRAINT ck_pessoa_documento_estado_chave CHECK (estado_emissor_chave=COALESCE(estado_emissor_id,0) AND (estado_emissor_id IS NULL OR estado_emissor_id>0));
ALTER TABLE cadastro.pessoa_documento DROP CONSTRAINT fk_documento_estado_cidade;
ALTER TABLE cadastro.pessoa_documento DROP CONSTRAINT fk_documento_pais_cidade;
ALTER TABLE cadastro.pessoa_documento DROP CONSTRAINT ck_documento_abrangencia;
ALTER TABLE cadastro.cidade ADD CONSTRAINT uq_cidade_pais_estado_chave_id UNIQUE (pais_id,estado_chave,id);
ALTER TABLE cadastro.pessoa_documento ADD CONSTRAINT ck_documento_abrangencia CHECK ((estrategia_unicidade < 3 OR pais_emissor_id IS NOT NULL) AND (estrategia_unicidade <> 4 OR estado_emissor_id IS NOT NULL) AND (estrategia_unicidade <> 5 OR cidade_emissora_id IS NOT NULL) AND ((estado_emissor_id IS NULL AND cidade_emissora_id IS NULL) OR pais_emissor_id IS NOT NULL));
ALTER TABLE cadastro.pessoa_documento ADD CONSTRAINT fk_documento_estado_cidade FOREIGN KEY (pais_emissor_id,estado_emissor_chave,cidade_emissora_id) REFERENCES cadastro.cidade(pais_id,estado_chave,id);
