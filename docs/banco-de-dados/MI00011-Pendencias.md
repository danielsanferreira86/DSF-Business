# MI00011 — Integridade declarativa

RI-CAD-001/002: discriminador fixo e FK composta impedem subtipo incompatível; existência do subtipo permanece transacional. RI-CAD-003: índice único para contato principal ativo por pessoa/tipo. Contatos inativos e não principais não entram no índice.

RI-CAD-004/005/006 permanecem pendentes; não se presume estratégia documental ou reserva de códigos sem definição. MI00001–10 preservadas. Homologação exclusivamente TEST; testes TS13–20 por provedor, rollback não restaura contadores identity/sequence. Auditoria estrutural espera 815 colunas lógicas, 816 físicas SQL Server e 815 PostgreSQL.
