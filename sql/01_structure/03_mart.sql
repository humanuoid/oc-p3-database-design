-- PH2.1-02 : tables métiers du modèle validé en phase 1 (docs/schema).
-- Clés primaires artificielles, générées par une séquence interne
-- (integer GENERATED ALWAYS AS IDENTITY).
-- Codes géographiques conservés en texte : zéros initiaux, 2A/2B et codes ultramarins.
-- Contraintes inline dans le CREATE TABLE : le script reste rejouable (IF NOT EXISTS).
-- Ordre de création : référentiels d'abord, puis property, puis transaction.

CREATE TABLE IF NOT EXISTS mart.region (
    id          integer GENERATED ALWAYS AS IDENTITY,
    region_name varchar(26) NOT NULL,
    CONSTRAINT pk_region PRIMARY KEY (id),
    CONSTRAINT uq_region_name UNIQUE (region_name)
);

CREATE TABLE IF NOT EXISTS mart.department (
    id              integer GENERATED ALWAYS AS IDENTITY,
    region_id       integer NOT NULL,
    department_code varchar(3) NOT NULL,
    department_name varchar(43) NOT NULL,
    CONSTRAINT pk_department PRIMARY KEY (id),
    CONSTRAINT uq_department_code UNIQUE (department_code),
    CONSTRAINT fk_department_region FOREIGN KEY (region_id) REFERENCES mart.region (id)
);

CREATE TABLE IF NOT EXISTS mart.municipality (
    id                integer GENERATED ALWAYS AS IDENTITY,
    department_id     integer NOT NULL,
    municipality_code char(3) NOT NULL,
    municipality_name varchar(60) NOT NULL,
    latitude          numeric,  -- facultatif, jamais imputé
    longitude         numeric,
    CONSTRAINT pk_municipality PRIMARY KEY (id),
    CONSTRAINT uq_municipality_geo UNIQUE (department_id, municipality_code),  -- clé géographique composée
    CONSTRAINT fk_municipality_department FOREIGN KEY (department_id) REFERENCES mart.department (id)
);

-- Bases créées avant PH2.2-02 : nom de commune élargi à 60 caractères.
ALTER TABLE mart.municipality ALTER COLUMN municipality_name TYPE varchar(60);

CREATE TABLE IF NOT EXISTS mart.municipality_population (
    id                       integer GENERATED ALWAYS AS IDENTITY,
    municipality_id          integer NOT NULL,
    reference_year           integer NOT NULL,
    municipal_population     integer NOT NULL,
    counted_apart_population integer NOT NULL,
    total_population         integer NOT NULL,
    CONSTRAINT pk_municipality_population PRIMARY KEY (id),
    CONSTRAINT uq_population_year UNIQUE (municipality_id, reference_year),
    CONSTRAINT ck_population_total CHECK (total_population = municipal_population + counted_apart_population),
    CONSTRAINT fk_population_municipality FOREIGN KEY (municipality_id) REFERENCES mart.municipality (id)
);

CREATE TABLE IF NOT EXISTS mart.property (
    id               integer GENERATED ALWAYS AS IDENTITY,
    municipality_id  integer NOT NULL,
    street_code      varchar(4) NOT NULL,
    parcel_number    varchar(4) NOT NULL,
    first_lot_number varchar(7) NOT NULL,
    property_type    varchar(11) NOT NULL,
    built_area_sqm   numeric(8,2) NOT NULL,
    room_count       integer NOT NULL,
    CONSTRAINT pk_property PRIMARY KEY (id),
    CONSTRAINT ck_built_area_positive CHECK (built_area_sqm > 0),  -- surface nulle rejetée (dictionnaire)
    CONSTRAINT uq_property_business UNIQUE (municipality_id, street_code, parcel_number, first_lot_number),  -- clé métier du bien
    CONSTRAINT fk_property_municipality FOREIGN KEY (municipality_id) REFERENCES mart.municipality (id)
);

CREATE TABLE IF NOT EXISTS mart.transaction (
    id               integer GENERATED ALWAYS AS IDENTITY,
    property_id      integer NOT NULL,
    transaction_date date NOT NULL,
    property_value   numeric(12,2) NOT NULL,
    CONSTRAINT pk_transaction PRIMARY KEY (id),
    CONSTRAINT uq_transaction_business UNIQUE (property_id, transaction_date),  -- clé métier : date + bien
    CONSTRAINT ck_transaction_value_positive CHECK (property_value > 0),  -- valeur foncière strictement positive
    CONSTRAINT fk_transaction_property FOREIGN KEY (property_id) REFERENCES mart.property (id)
);

-- Bases créées avant PH2.3-01 : la contrainte est ajoutée à la table existante.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'ck_transaction_value_positive'
          AND conrelid = 'mart.transaction'::regclass
    ) THEN
        ALTER TABLE mart.transaction
            ADD CONSTRAINT ck_transaction_value_positive CHECK (property_value > 0);
    END IF;
END $$;
