# MI00017 — Validação do login

A coluna obrigatória mantém o limite de 100 caracteres e o índice único da MI00016. O CHECK `ck_usuario_login` exige pelo menos um caractere e admite apenas letras ASCII minúsculas, dígitos ASCII, ponto, hífen e sublinhado. A migration transacional substitui somente esse CHECK e valida os valores existentes.

No SQL Server, TRANSLATE com Latin1_General_100_BIN2 converte cada um dos 39 caracteres permitidos em a. O resultado em bytes deve ser igual à repetição de a pelo número original de unidades UTF-16. No PostgreSQL, translate remove os caracteres permitidos e o restante deve ser vazio sob a collation C.

TS100 exercita o alfabeto completo e os valores inválidos por meio da suíte Login. A suíte LocalizedDiagnostics reúne TS78, TS86 e TS94 no executor semântico.

O auditor estrutural v0.3.3 compara as expressões de catálogo com as definições aprovadas de cada provedor e exige o CHECK habilitado e validado. O executor semântico v0.1.14 registra as contagens das onze tabelas usadas pelas fixtures de segurança antes e após as suítes aplicáveis. Na concorrência, o executor v0.1.9 exige o marcador de rejeição exato. A sonda SQL Server usa APPLOCK_TEST para observar o recurso reservado pela conexão A.
