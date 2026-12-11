# Base de données PostgreSQL

Le projet utilise un service PostgreSQL exécuté dans Docker. La base est vide à ce stade : aucun schéma ni aucune donnée métier n'est chargé.

## Configuration

| Fichier | Rôle | Versionné |
|---|---|---|
| `compose.yaml` | Déclaration du service PostgreSQL | Oui |
| `.env.example` | Variables attendues, sans secret réel | Oui |
| `.env` | Valeurs locales, dont le mot de passe | Non (ignoré par Git) |

Variables de `.env` :

| Variable | Rôle |
|---|---|
| `POSTGRES_USER` | Utilisateur créé à la première initialisation |
| `POSTGRES_PASSWORD` | Mot de passe de cet utilisateur |
| `POSTGRES_DB` | Base créée à la première initialisation |
| `POSTGRES_PORT` | Port publié sur la machine hôte |

Les variables sont lues par Docker Compose au lancement de chaque commande. Sans fichier `.env`, la commande échoue avec un message qui renvoie vers cette page.

## Démarrage

Prérequis : Docker Desktop ou OrbStack démarré.

1. Créer la configuration locale, une seule fois :

   ```bash
   cp .env.example .env
   ```

2. Ouvrir `.env` et remplacer la valeur de `POSTGRES_PASSWORD`.

3. Démarrer le service :

   ```bash
   docker compose up -d
   ```

4. Vérifier son état de santé :

   ```bash
   docker compose ps
   ```

   La colonne `Status` doit indiquer `Up ... (healthy)`.

## Création du schéma physique

Les scripts de `sql/01_structure/` créent les schémas `staging` et `mart`, les tables, les contraintes et les index. Ils sont idempotents : on peut les rejouer sans erreur, et les tables se créent sans données. Ils sont exécutés dans l'ordre alphabétique de leurs préfixes (`01_`, `02_`, ...).

```bash
make db-schema
```

Équivalent script par script :

```bash
for f in sql/01_structure/*.sql; do
  docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 < "$f"
done
```

Vérifier que les tables sont créées et vides :

```bash
docker compose exec -T postgres psql -U postgres -d dataimmo -c \
  "SELECT table_schema, table_name FROM information_schema.tables WHERE table_schema IN ('staging','mart') ORDER BY 1, 2;"
```

Pour repartir de zéro en développement : `docker compose down -v`, puis `docker compose up -d` et `make db-schema`.

## Chargement des sources dans le staging (PH2.2-01)

Les trois CSV locaux de `Resources/Data/` sont chargés tels quels dans les tables de `staging`, dont toutes les colonnes sont en `text` : codes `2A`/`2B`, zéros initiaux et virgules décimales sont préservés. Aucune transformation métier n'est effectuée à cette étape, seule une projection des colonnes retenues (`sql/01_structure/02_staging.sql`) est appliquée. Les CSV restent locaux et hors du dépôt (`.gitignore`) ; le conteneur les monte en lecture seule sur `/data` (`compose.yaml`).

Prérequis : `make download`, `docker compose up -d`, `make db-schema`.

### Procédure scriptée (reproductible, versionnée)

```bash
make db-load
```

La cible exécute `sql/02_load/01_load_staging.sql` via `psql`, en trois temps :

1. contrôle des en-têtes : l'en-tête de chaque CSV doit être identique à l'en-tête attendu ;
2. chargement : vidage des tables (`TRUNCATE`), copie de chaque CSV par `\copy` dans une table temporaire (colonnes `text`, dans l'ordre du fichier), puis recopie des colonnes retenues dans la table de staging ;
3. contrôle des volumes : le nombre de lignes chargées doit être égal au nombre de lignes du CSV moins l'en-tête, passé en `-v` par le Makefile.

Les deux contrôles font échouer le script (`ON_ERROR_STOP`) en cas d'écart. Volumes de référence actuels : `raw_transaction` 34 169, `raw_ref_geo` 38 916, `raw_city` 34 991 lignes.

### Procédure DataGrip

Pour chaque table de `staging` (`raw_transaction`, `raw_city`, `raw_ref_geo`) :

1. Vider la table pour rejouer le chargement : `TRUNCATE staging.<table> ;`
2. Clic droit sur la table, **Import Data from File...**, choisir le CSV dans `Resources/Data/`.
3. Lecture du fichier : séparateur `;`, **First row is header** coché, charset UTF-8.
4. Important : passer chaque colonne importée en type **String**. Par défaut, DataGrip détecte les codes comme des entiers (`CODCOM` `001`, `CODDEP` `01`, `com_code` `01001`) et l'import perdrait les zéros initiaux, voire `2A`/`2B` selon l'échantillon.
5. Mapping : relier chaque colonne source à sa colonne cible (`Date mutation` vers `date_mutation`, etc., voir `sql/02_load/01_load_staging.sql`) et exclure les colonnes non retenues.

### Contrôles après chargement

Que le chargement soit fait par script ou par DataGrip, ces requêtes vérifient les volumes, puis que le brut est conservé (codes `2A`/`2B`, zéros initiaux, virgule décimale) :

```sql
-- Volumes : un compteur par table, à comparer au CSV moins l'en-tête
SELECT 'raw_transaction' AS table_chargee, count(*) FROM staging.raw_transaction
UNION ALL SELECT 'raw_city', count(*) FROM staging.raw_city
UNION ALL SELECT 'raw_ref_geo', count(*) FROM staging.raw_ref_geo;

-- Valeurs textuelles conservées telles quelles
SELECT 'transactions 2A/2B' AS controle, count(*) FROM staging.raw_transaction WHERE code_departement IN ('2A', '2B')
UNION ALL SELECT 'codes commune à zéro initial', count(*) FROM staging.raw_transaction WHERE code_commune LIKE '0%'
UNION ALL SELECT 'valeurs foncières à virgule', count(*) FROM staging.raw_transaction WHERE valeur_fonciere LIKE '%,%'
UNION ALL SELECT 'communes 2A/2B (ref_geo)', count(*) FROM staging.raw_ref_geo WHERE com_code LIKE '2A%' OR com_code LIKE '2B%';
```

Résultats attendus avec les sources actuelles : 34 169 / 34 991 / 38 916 lignes, puis 251 / 11 233 / 219 / 366. Un zéro dans la seconde requête signale une conversion involontaire en nombre.

## Alimentation des tables métiers (PH2.2-02)

Le script `sql/02_load/02_load_mart.sql` remplit les tables de `mart` à partir de celles de `staging`, uniquement par `INSERT INTO ... SELECT`. Les règles appliquées à chaque colonne figurent dans [`source_mapping.md`](schema/source_mapping.md).

Prérequis : `make db-load`.

```bash
make db-transform
```

La cible exécute le script via `psql`, avec l'année de référence de la population en paramètre (`reference_year=2020`), car aucun fichier source ne la porte. Le script :

1. vide les six tables métiers, puis remplit `region`, `department`, `municipality`, `municipality_population`, `property` et `transaction` dans cet ordre, pour respecter les clés étrangères ;
2. rattache chaque ligne par les codes INSEE : une transaction dont la commune ne figure pas dans le référentiel n'est pas chargée ;
3. convertit les dates (`AAAA/MM/JJ` vers `date`), les surfaces et les valeurs foncières (virgule décimale remplacée par un point) ;
4. écarte les transactions sans valeur foncière ou sans surface, et affiche leur nombre en fin d'exécution.

Tout le script tient dans une transaction : en cas d'échec, les tables métiers restent dans leur état antérieur. Aucune contrainte n'est désactivée pendant le chargement. Il est rejouable.

Volumes de référence actuels : `region` 19, `department` 110, `municipality` 38 916, `municipality_population` 34 991, `property` 34 151, `transaction` 34 151, et 18 transactions rejetées. La somme `transaction` + transactions rejetées est égale aux 34 169 lignes de `staging.raw_transaction`.

Les communes sans population recensée (3 925) et sans coordonnées (2 171) sont chargées : les requêtes qui ont besoin de la population ou des coordonnées utilisent une jointure interne.

## Connexion DataGrip

Créer une source de données de type PostgreSQL avec les paramètres suivants :

| Paramètre | Valeur |
|---|---|
| Host | `localhost` |
| Port | `5432`, ou la valeur de `POSTGRES_PORT` |
| Database | `dataimmo`, ou la valeur de `POSTGRES_DB` |
| User | `postgres`, ou la valeur de `POSTGRES_USER` |
| Password | valeur de `POSTGRES_PASSWORD` dans `.env` |

URL JDBC correspondante :

```text
jdbc:postgresql://localhost:5432/dataimmo
```

Le mot de passe est saisi dans DataGrip et conservé par l'IDE. Il n'apparaît ni dans le dépôt ni dans les scripts.

## Commandes courantes

```bash
# Exécuter une requête depuis le terminal
docker compose exec postgres psql -U postgres -d dataimmo -c "SELECT version();"

# Ouvrir une console psql interactive
docker compose exec postgres psql -U postgres -d dataimmo

# Afficher les journaux du service
docker compose logs postgres

# Arrêter le service, les données sont conservées
docker compose stop

# Supprimer le conteneur, les données sont conservées
docker compose down

# Supprimer le conteneur et le volume, la base est réinitialisée
docker compose down -v
```

`psql` est exécuté dans le conteneur : aucun client PostgreSQL n'est nécessaire sur la machine hôte.
