-- PH2.1-02 : schémas applicatifs.
-- staging : import brut des sources (texte, sans contrôle).
-- mart : modèle métier, contraintes portées par la base.
-- Idempotent : rejouable sans erreur.

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS mart;
