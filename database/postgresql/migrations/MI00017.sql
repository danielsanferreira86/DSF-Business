-- MI00017 - Alfabeto ASCII do login. Transacao controlada pelo migrador.

ALTER TABLE seguranca.usuario DROP CONSTRAINT ck_usuario_login;

ALTER TABLE seguranca.usuario
ADD CONSTRAINT ck_usuario_login
CHECK (
    char_length(login) > 0
    AND translate(login, 'abcdefghijklmnopqrstuvwxyz0123456789._-', '') = '' COLLATE "C"
);
