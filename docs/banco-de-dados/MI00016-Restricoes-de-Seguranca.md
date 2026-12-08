# MI00016 — Restrições e índices de segurança

## DSF-OC-00023 — Digest de tokens

O contrato usa SHA-256 com digest binário de exatamente 32 bytes. O SQL Server armazena `VARBINARY(32) NOT NULL` e o PostgreSQL armazena `BYTEA NOT NULL`. O CHECK `ck_token_hash_tamanho` usa `DATALENGTH` ou `octet_length`. O índice `ux_usuario_token_hash` aplica unicidade ao valor binário. O token original não é armazenado. O hash de senhas continua seguindo o contrato Argon2id.

O backend futuro deve representar o digest com `byte[]`, validar `Length == 32` **antes** de enviar parâmetros e usar binding binário. No SQL Server, o código deve preservar a largura da entrada até a validação. Conversões ou parâmetros estreitos podem reduzir o valor antes do INSERT, e o CHECK só vê os bytes remanescentes. A prova funcional de rejeição de excesso em SQL Server deve enviar 33 bytes com o byte excedente diferente de zero, usar `ANSI_WARNINGS ON` e deixar a atribuição para o INSERT direto. [Comparação e truncamento documentados pelo SQL Server](https://learn.microsoft.com/sql/t-sql/statements/set-ansi-warnings-transact-sql)

A revisão MI00007 permitia valor textual sem definir uma representação legada conversível. A MI00016 exige a tabela de tokens vazia e a bloqueia até o fim da transação antes de substituir a coluna. Se existir qualquer linha, interrompe com SQL Server 51023 ou PostgreSQL P0023. O migrator reverte a transação da migration e do histórico. Uma conversão de dados preexistentes requer comprovação do formato e uma decisão específica.

## DSF-OC-00024 — Ocupação administrativa

São preservados os códigos do DSF-0003. Ativo (1), bloqueado (3) e aguardando ativação (4) reservam uma posição para as categorias privilegiadas. Inativo (2) e usuário convencional ficam com posição nula. O Implantador e o Administrador DSF têm uma posição cada. O contratante tem quatro posições globais, numeradas de 1 a 4. O índice `ux_usuario_posicao_admin` impede a reserva simultânea de uma mesma posição dentro da categoria.

O preenchimento inicial conta as contas privilegiadas que reservam vaga e interrompe se os limites forem excedidos, com SQL Server 51024 ou PostgreSQL P0024. Atribui posições por categoria em ordem de ID e preserva situação e categoria das contas. Inativação e reativação devem alterar situação e posição na mesma instrução. Na reativação, a posição escolhida deve estar disponível.

A validação desta etapa é estática. A confirmação dos diagnósticos dos provedores e a homologação funcional dependem de execução autorizada em TEST.

