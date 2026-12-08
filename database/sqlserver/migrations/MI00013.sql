-- MI00013 - DSF-OC-00019. Transaction managed by Migrator.
ALTER TABLE cadastro.cidade ADD CONSTRAINT uq_cidade_pais_estado_id UNIQUE (pais_id,estado_id,id);
ALTER TABLE cadastro.pessoa_documento WITH CHECK ADD CONSTRAINT fk_documento_estado_cidade FOREIGN KEY (pais_emissor_id,estado_emissor_id,cidade_emissora_id) REFERENCES cadastro.cidade(pais_id,estado_id,id);
