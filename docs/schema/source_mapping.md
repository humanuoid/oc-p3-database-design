# Correspondance entre les sources et le modèle

Ce document relie chaque variable conservée du dictionnaire des données à la colonne cible du schéma. Il sert de contrat aux requêtes `INSERT INTO ... SELECT` de la phase 2.

Les fichiers sont abrégés ainsi : (T) `data_transactions.csv`, (C) `data_cities.csv`, (R) `data_ref_geo.csv`. Les colonnes `id` sont des `integer` PostgreSQL générées par une séquence.

## Variables source

| Fichier | Variable | Colonne cible | Règle de chargement |
|---|---|---|---|
| (T) | `Date mutation` | `transaction.transaction_date` | Conversion de `YYYY/MM/DD` en `date`. |
| (T) | `Valeur fonciere` | `transaction.property_value` | Virgule décimale remplacée par un point. Ligne rejetée et comptée en fin de chargement si la valeur est absente. |
| (T) | `Commune` | Aucune | Non chargée : la commune est rattachée par ses codes INSEE (`Code departement` + `Code commune`), qui contrôlent le rattachement. |
| (T) | `Code departement` + `Code commune` | Jointure vers `municipality` | Égal à `CODDEP` + `CODCOM`, donc à `com_code`. |
| (T) | `Type local` | `property.property_type` | Aucune. |
| (T) | `Surface reelle bati` | `property.built_area_sqm` | Ligne rejetée et comptée en fin de chargement si la surface est absente ou nulle. |
| (T) | `Nombre pieces principales` | `property.room_count` | Aucune. |
| (T) | `Code voie`, `No plan`, `1er lot` | `property.street_code`, `property.parcel_number`, `property.first_lot_number` | Avec la commune, ces trois variables identifient le bien. |
| (C) | `CODDEP` | `department.department_code` | Aucune. |
| (C) | `CODCOM` | `municipality.municipality_code` | Aucune. |
| (C) | `COM` | `municipality.municipality_name` | Nom des communes présentes dans (C). Noms double-encodés corrigés. |
| (C) | `PMUN` | `municipality_population.municipal_population` | Aucune. |
| (C) | `PCAP` | `municipality_population.counted_apart_population` | Aucune. |
| (C) | `PTOT` | `municipality_population.total_population` | Contrôle : `PTOT = PMUN + PCAP`. |
| (R) | `dep_nom` | `department.department_name` | Rattaché au département par `com_code`. |
| (R) | `com_code` | `department.department_code` | Deux premiers caractères, sauf trois pour les codes commençant par `97` ou `98`. |
| (R) | `com_code` | Aucune | Clé du référentiel : toutes les communes de (R) sont chargées dans `municipality`. Jointure entre (C) et (R). |
| (R) | `reg_nom` | `region.region_name` | Aucune. |
| (R) | `com_nom` | `municipality.municipality_name` | Nom des communes de (R) absentes de (C). Noms double-encodés corrigés. |
| (R) | `geolocalisation` | `municipality.latitude`, `municipality.longitude` | Séparée sur la virgule. Valeurs nulles si absente. |

## Colonnes sans variable source

| Colonne cible | Origine |
|---|---|
| `id`, `region_id`, `department_id`, `municipality_id`, `property_id` | Identifiants générés par les séquences et le rattachement aux tables de référence. |
| `municipality_population.reference_year` | Renseignée au chargement avec la valeur `2020`, passée par `make db-transform` : aucun fichier source ne porte l'année du recensement. |
