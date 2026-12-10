-- PH2.1-02 : index utiles.
-- PostgreSQL n'indexe pas automatiquement les clés étrangères.
-- Les contraintes UNIQUE de 03_mart.sql créent déjà leur index.
-- Idempotent : rejouable sans erreur.

CREATE INDEX IF NOT EXISTS idx_department_region_id       ON mart.department (region_id);
CREATE INDEX IF NOT EXISTS idx_municipality_department_id ON mart.municipality (department_id);
CREATE INDEX IF NOT EXISTS idx_population_municipality_id ON mart.municipality_population (municipality_id);
CREATE INDEX IF NOT EXISTS idx_property_municipality_id   ON mart.property (municipality_id);
CREATE INDEX IF NOT EXISTS idx_transaction_property_id    ON mart.transaction (property_id);

-- Besoins métier : périodes et regroupements fréquents.
CREATE INDEX IF NOT EXISTS idx_transaction_date           ON mart.transaction (transaction_date);
CREATE INDEX IF NOT EXISTS idx_property_type              ON mart.property (property_type);
CREATE INDEX IF NOT EXISTS idx_property_room_count        ON mart.property (room_count);
