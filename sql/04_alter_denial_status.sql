-- Amplia o tamanho permitido para os status de glosa

ALTER TABLE denials
ALTER COLUMN denial_status TYPE VARCHAR(30);