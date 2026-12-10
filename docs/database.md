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

Les scripts de `sql/` créent les schémas `staging` et `mart`, les tables, les contraintes et les index. Ils sont idempotents : on peut les rejouer sans erreur, et les tables se créent sans données.

```bash
make db-schema
```

Équivalent script par script :

```bash
for f in sql/01_schemas.sql sql/02_staging.sql sql/03_mart.sql sql/04_indexes.sql; do
  docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 < "$f"
done
```

Vérifier que les tables sont créées et vides :

```bash
docker compose exec -T postgres psql -U postgres -d dataimmo -c \
  "SELECT table_schema, table_name FROM information_schema.tables WHERE table_schema IN ('staging','mart') ORDER BY 1, 2;"
```

Pour repartir de zéro en développement : `docker compose down -v`, puis `docker compose up -d` et `make db-schema`.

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
