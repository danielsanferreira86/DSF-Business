-- MI00010 | DSF-OC-00016
-- Transaction and history are owned by the migrator.
LOCK TABLE core.historico_script IN ACCESS EXCLUSIVE MODE;
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM core.historico_script WHERE provedor <> 'postgresql' OR octet_length(provedor) <> 10) THEN
  RAISE EXCEPTION 'MI00010: invalid existing provider; manual review required';
 END IF;
END $$;
ALTER TABLE core.historico_script VALIDATE CONSTRAINT ck_historico_script_provedor;
