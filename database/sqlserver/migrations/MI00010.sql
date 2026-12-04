-- MI00010 | DSF-OC-00016
-- Transaction and history are owned by the migrator.
IF @@TRANCOUNT = 0 THROW 51000, 'MI00010 requires an active transaction.', 1;
IF EXISTS (SELECT 1 FROM core.historico_script WITH (TABLOCKX, HOLDLOCK)
 WHERE provedor COLLATE Latin1_General_100_BIN2 <> N'sqlserver'
 OR DATALENGTH(provedor) <> DATALENGTH(N'sqlserver'))
 THROW 51000, 'MI00010: invalid existing provider; manual review required.', 1;
ALTER TABLE core.historico_script DROP CONSTRAINT ck_historico_script_provedor;
ALTER TABLE core.historico_script WITH CHECK ADD CONSTRAINT ck_historico_script_provedor
 CHECK (provedor COLLATE Latin1_General_100_BIN2 = N'sqlserver'
 AND DATALENGTH(provedor) = DATALENGTH(N'sqlserver'));
