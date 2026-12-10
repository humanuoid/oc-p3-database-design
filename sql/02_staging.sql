-- PH2.1-02 : tables de staging.
-- Colonnes utiles des sources, toutes en text : aucun contrôle ici,
-- les rejets se feront au passage vers mart (journalisés, phase suivante).
-- "Nom de l'acquereur" exclu : donnée personnelle non chargée (dictionnaire des données).
-- Idempotent : rejouable sans erreur.

CREATE TABLE IF NOT EXISTS staging.raw_transaction (
    date_mutation             text,
    valeur_fonciere           text,
    commune                   text,
    code_departement          text,
    code_commune              text,
    type_local                text,
    surface_reelle_bati       text,
    nombre_pieces_principales text,
    code_voie                 text,
    no_plan                   text,
    premier_lot               text
);

CREATE TABLE IF NOT EXISTS staging.raw_city (
    coddep text,
    codcom text,
    com    text,
    pmun   text,
    pcap   text,
    ptot   text
);

CREATE TABLE IF NOT EXISTS staging.raw_ref_geo (
    reg_nom         text,
    dep_nom         text,
    com_code        text,
    geolocalisation text
);
