# Schéma relationnel normalisé

## Périmètre

Ce schéma est conçu à partir du dictionnaire des données et des douze besoins métier. Le schéma relationnel pédagogique fourni est utilisé uniquement après la conception autonome, pour comparer les convergences, les écarts et les choix de modélisation.

La correspondance entre les variables sources et les colonnes du modèle figure dans [`source_mapping.md`](source_mapping.md).

Le modèle cible est volontairement adapté au besoin de DATAImmo et au périmètre d'une agence immobilière. Il représente une transaction comme la vente d'un bien :

```text
property 1──N transaction
```

## Convention de nommage

- Les noms de tables et de colonnes sont en anglais.
- La clé primaire de chaque table s'appelle `id`.
- Les clés étrangères utilisent le format `<table>_id`.
- Les clés primaires sont artificielles.
- Les codes source restent des attributs de rapprochement ou des clés candidates.
- Les colonnes sont ordonnées ainsi : clé primaire, clés étrangères, valeurs métier principales, données techniques ou calculées.
- Le suffixe `?` dans Mermaid indique une valeur nullable. Dans le modèle cible, seules `latitude` et `longitude` sont facultatives.

## Tables et responsabilités

### `region`

Référentiel des régions. Le nom de région est conservé comme clé candidate, car aucun code région n'a été retenu dans le dictionnaire PH1.1.

### `department`

Référentiel des départements. `region_id` rattache chaque département à sa région. `department_code` conserve les codes sous forme textuelle afin de préserver `2A`, `2B` et les codes à trois caractères des départements ultramarins.

### `municipality`

Référentiel des communes. `department_id` rattache chaque commune à son département. Le couple `department_id` + `municipality_code` constitue la clé candidate géographique. Les arrondissements municipaux présents dans la source, notamment ceux de Paris, restent traités comme des communes du référentiel ; aucune table supplémentaire `arrondissement` n'est créée.

Le référentiel est alimenté par `data_ref_geo.csv` : toutes ses communes sont chargées, y compris celles qui n'ont pas de population recensée dans `data_cities.csv`.

Les coordonnées sont séparées en `latitude` et `longitude`, car la source les fournit dans une valeur textuelle composée. Elles restent facultatives et ne sont pas imputées.

### `municipality_population`

Historique de la population par commune et par année de référence.

La clé candidate métier est `municipality_id` + `reference_year`. Les trois valeurs de population sont conservées :

- `municipal_population` ;
- `counted_apart_population` ;
- `total_population`.

La règle de contrôle est :

```text
total_population = municipal_population + counted_apart_population
```

La population totale est stockée comme valeur officielle du recensement. Elle n'est pas supprimée parce qu'elle est calculable.

### `property`

Bien immobilier durablement rattaché à une commune. La table porte les références cadastrales retenues et les caractéristiques du bien :

- `property_type` ;
- `built_area_sqm` ;
- `room_count`.

Dans le périmètre du POC, ces caractéristiques sont considérées comme des attributs du bien et non comme des attributs de la transaction.

### `transaction`

Vente d'un bien dans le périmètre d'analyse. La table porte :

- `property_id` ;
- `transaction_date` ;
- `property_value`.

Deux transactions ayant la même valeur sont distinguées par leur `id` et par leur rattachement à des biens différents.

## Critères d'acceptation

- [x] Le modèle est conçu à partir du dictionnaire et des besoins métier.
- [x] Le schéma pédagogique est utilisé uniquement comme support de comparaison.
- [x] Chaque table, relation et clé est compréhensible.
- [x] Les noms des tables et colonnes sont en anglais.
- [x] Les régions, départements et communes sont séparés.
- [x] Les noms géographiques ne sont pas répétés dans les tables descendantes.
- [x] Les biens et les transactions sont séparés.
- [x] Les attributs nécessaires aux douze besoins métier sont présents.
- [x] Les redondances inutiles sont supprimées.
- [x] Les écarts avec le schéma pédagogique sont justifiés ci-dessous.

## Vérification des formes normales

### Première forme normale

La 1NF est respectée :

- chaque cellule contient une valeur atomique ;
- les coordonnées sont séparées en latitude et longitude ;
- aucune colonne ne contient une liste de valeurs ;
- aucun groupe répétitif de lots n'est conservé dans le modèle cible ;
- les références à plusieurs valeurs sont représentées par des tables ou des relations.

### Deuxième forme normale

La 2NF est respectée :

- chaque table possède une clé primaire artificielle simple `id` ;
- chaque attribut non-clé dépend de la ligne identifiée par cette clé ;
- aucun attribut ne dépend d'une partie d'une clé primaire composée ;
- l'historique de population utilise explicitement l'année de référence pour distinguer les observations.

Les clés candidates métier, comme `municipality_id` + `reference_year`, restent des règles d'unicité indépendantes de la clé primaire artificielle.

### Troisième forme normale

La 3NF est respectée :

- le nom d'une région dépend de `region.id` ;
- le nom et le code d'un département dépendent de `department.id` ;
- le nom, les coordonnées et le code d'une commune dépendent de `municipality.id` ;
- la région n'est pas répétée dans `municipality` ;
- le département n'est pas répété dans `property` ou `transaction` ;
- la valeur et la date de vente sont conservées dans `transaction` ;
- les caractéristiques du bien sont conservées dans `property`.

Les dépendances transitives sont donc supprimées des tables métiers.

## Couverture des douze besoins métier

| Besoin | Attributs et relations utilisés |
|---|---|
| 1. Nombre d'appartements vendus | `transaction.id`, `transaction.transaction_date`, `property.property_type` |
| 2. Appartements vendus par région | `transaction`, `property`, `municipality`, `department`, `region` |
| 3. Proportion selon le nombre de pièces | `property.room_count`, `property.property_type`, `transaction` |
| 4. Dix départements au prix au m² le plus élevé | `transaction.property_value`, `property.built_area_sqm`, `department` |
| 5. Prix moyen au m² des maisons en Île-de-France | `region.region_name`, `property.property_type`, `transaction.property_value`, `property.built_area_sqm` |
| 6. Dix appartements les plus chers | `transaction.property_value`, `property.property_type`, `property.built_area_sqm`, `region` |
| 7. Évolution des ventes entre les trimestres | `transaction.transaction_date`, `transaction.id` |
| 8. Prix au m² des appartements de plus de quatre pièces par région | `property.room_count`, `property.property_type`, `transaction.property_value`, `property.built_area_sqm`, `region` |
| 9. Communes avec au moins cinquante ventes | `transaction.id`, `transaction.transaction_date`, `municipality` |
| 10. Écart de prix au m² entre deux et trois pièces | `property.room_count`, `transaction.property_value`, `property.built_area_sqm` |
| 11. Valeurs foncières moyennes des communes ciblées | `transaction.property_value`, `municipality`, `department.department_code` |
| 12. Transactions pour 1 000 habitants | `transaction.id`, `municipality`, `municipality_population.total_population`, `reference_year` |

Les transactions dont la valeur foncière est absente, ou dont la surface est absente ou nulle, sont rejetées au chargement et comptées en fin de script : ces valeurs ne peuvent pas être imputées.

Pour le besoin 12, la population retenue est `total_population`, pour l'année de référence `reference_year` (`2020`). Cette année est renseignée au chargement, car le fichier source ne la porte pas.

## Comparaison avec le schéma pédagogique

Le schéma fourni est conservé localement dans [`reference_schema.jpg`](reference_schema.jpg).

### Convergences

Le schéma produit conserve les trois concepts centraux du schéma pédagogique :

- un bien (`property`) ;
- une vente (`transaction`) ;
- une commune (`municipality`).

Dans les deux modèles, une vente est rattachée à un bien et porte une date ainsi qu'une valeur. Les communes portent les informations géographiques nécessaires au rattachement des ventes.

### Écarts et justifications

| Schéma pédagogique | Schéma produit | Justification |
|---|---|---|
| `Bien`, `Vente`, `Commune` | `property`, `transaction`, `municipality` | Même noyau métier, avec des noms anglais demandés pour le projet. |
| Clé géographique composée `id_codedep_codecommune` | Identifiants artificiels `id` et codes conservés séparément | Les clés artificielles simplifient les relations. Les codes restent disponibles pour le rapprochement. |
| Commune directement porteuse de la géographie | `region` → `department` → `municipality` | Suppression de la répétition des noms régionaux et départementaux. |
| Aucun historique de population | `municipality_population` | Réponse au besoin de calculer les transactions pour 1 000 habitants et possibilité d'historiser les recensements. |
| Attributs du bien présents dans `Vente` | `property_type`, `built_area_sqm` et `room_count` dans `property` | Ces attributs sont considérés comme des caractéristiques du bien dans le périmètre du POC. |
| `surface_carrez`, `surface_local`, `total_piece` | `built_area_sqm`, `room_count` | Les variables retenues sont celles du dictionnaire et des douze besoins métier. |
| Adresse détaillée dans `Vente` | Référence cadastrale et `street_code` dans `property` | Les champs d'adresse non nécessaires aux douze besoins ont été écartés. |
| Code commune et département de type numérique | Codes conservés comme texte | Conservation des zéros initiaux, de `2A`, `2B` et des codes ultramarins. |
| Pas de région, département détaillé ou coordonnées | Ajout des référentiels régionaux, départementaux et des coordonnées optionnelles | Ces ajouts pourraient répondre à de futurs besoins d'analyse géographique sur un support cartographique. |

## Fichiers

- [`schema.mmd`](schema.mmd) : source Mermaid ;
- [`source_mapping.md`](source_mapping.md) : correspondance entre les variables sources et les colonnes du modèle ;
- [`schema.svg`](schema.svg) : export vectoriel ;
- [`schema.png`](schema.png) : export image ;
- [`schema.pdf`](schema.pdf) : export PDF ;
- [`reference_schema.jpg`](reference_schema.jpg) : schéma pédagogique fourni pour comparaison.
