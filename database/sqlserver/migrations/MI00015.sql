-- MI00015 - RI-ORG-008. Transaction managed by Migrator.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
CREATE UNIQUE INDEX ux_politica_ativa_org ON organizacional.politica_compartilhamento (organizacao_id,dominio_compartilhamento_id) WHERE ativo = 1 AND estrategia IN (1,2);
CREATE UNIQUE INDEX ux_politica_ativa_empresa ON organizacional.politica_compartilhamento (organizacao_id,dominio_compartilhamento_id,empresa_id) WHERE ativo = 1 AND estrategia = 3;
CREATE UNIQUE INDEX ux_politica_ativa_estab ON organizacional.politica_compartilhamento (organizacao_id,dominio_compartilhamento_id,estabelecimento_id) WHERE ativo = 1 AND estrategia = 4;
CREATE UNIQUE INDEX ux_politica_ativa_grupo ON organizacional.politica_compartilhamento (organizacao_id,dominio_compartilhamento_id,grupo_compartilhamento_id) WHERE ativo = 1 AND estrategia = 5;
