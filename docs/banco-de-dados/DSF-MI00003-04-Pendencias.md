# MI00003–04 — Pendências estruturais

FKs adiadas:

- core.implantacao_modulo.autorizado_por_id -> seguranca.usuario
- core.implantacao_modulo.criado_por_id -> seguranca.usuario
- core.implantacao_modulo.alterado_por_id -> seguranca.usuario
- cadastro.pais.criado_por_id -> seguranca.usuario
- cadastro.pais.alterado_por_id -> seguranca.usuario
- cadastro.estado.criado_por_id -> seguranca.usuario
- cadastro.estado.alterado_por_id -> seguranca.usuario
- cadastro.cidade.criado_por_id -> seguranca.usuario
- cadastro.cidade.alterado_por_id -> seguranca.usuario
- cadastro.tipo_endereco.organizacao_id -> organizacional.organizacao
- cadastro.tipo_endereco.criado_por_id -> seguranca.usuario
- cadastro.tipo_endereco.alterado_por_id -> seguranca.usuario
- cadastro.tipo_contato.organizacao_id -> organizacional.organizacao
- cadastro.tipo_contato.criado_por_id -> seguranca.usuario
- cadastro.tipo_contato.alterado_por_id -> seguranca.usuario
- cadastro.tipo_documento.organizacao_id -> organizacional.organizacao
- cadastro.tipo_documento.criado_por_id -> seguranca.usuario
- cadastro.tipo_documento.alterado_por_id -> seguranca.usuario
- cadastro.tipo_relacionamento.organizacao_id -> organizacional.organizacao
- cadastro.tipo_relacionamento.criado_por_id -> seguranca.usuario
- cadastro.tipo_relacionamento.alterado_por_id -> seguranca.usuario
- cadastro.papel_pessoa.organizacao_id -> organizacional.organizacao
- cadastro.papel_pessoa.criado_por_id -> seguranca.usuario
- cadastro.papel_pessoa.alterado_por_id -> seguranca.usuario
- cadastro.unidade_medida.organizacao_id -> organizacional.organizacao
- cadastro.unidade_medida.criado_por_id -> seguranca.usuario
- cadastro.unidade_medida.alterado_por_id -> seguranca.usuario
- cadastro.moeda.criado_por_id -> seguranca.usuario
- cadastro.moeda.alterado_por_id -> seguranca.usuario
- cadastro.atividade_economica.criado_por_id -> seguranca.usuario
- cadastro.atividade_economica.alterado_por_id -> seguranca.usuario
- cadastro.natureza_juridica.criado_por_id -> seguranca.usuario
- cadastro.natureza_juridica.alterado_por_id -> seguranca.usuario
- cadastro.feriado.organizacao_id -> organizacional.organizacao
- cadastro.feriado.criado_por_id -> seguranca.usuario
- cadastro.feriado.alterado_por_id -> seguranca.usuario

Regras a validar posteriormente: ciclos de módulos e atividades, nível hierárquico, estado obrigatório no Brasil, coerência completa de abrangência e localização de feriados, colisão de códigos nativos com personalizados, proteção de registros nativos, autorização por Implantador, BRL obrigatório e UUID Hybrid. Unicidade de código oficial de cidade por país adotada provisoriamente; revisar classificação internacional. Sem seeds.
