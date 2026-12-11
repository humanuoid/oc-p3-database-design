# P3 - Entraînez-vous avec SQL et créez votre BDD

Proof of Concept du projet DATAImmo pour Laplace Immo : analyser les transactions immobilières en France au premier semestre 2020 à partir de requêtes SQL. Ce dépôt correspond au projet 3 du parcours Data Engineer d'OpenClassrooms.

## Organisation du dépôt

| Emplacement | Contenu |
|---|---|
| `BRIEF.md` | Contexte et besoins métier |
| `Resources/` | Sources de données et documents métier, hors versionnement pour les données |
| `docs/` | Dictionnaire des données et schéma relationnel |
| `notebooks/` | Notebooks d'exploration et de justification |
| `scripts/` | Téléchargement et conversion des sources |
| `compose.yaml`, `.env.example` | Service PostgreSQL |
| `sql/` | Scripts SQL par phase : `01_structure/` (schéma physique), `02_load/` (chargement des sources puis alimentation des tables métiers), `queries/` (requêtes d'analyse des besoins métier) |
| `results/` | Résultats CSV des requêtes d'analyse, nommés comme les fichiers SQL correspondants |
| `presentation/` | Présentation reveal.js du projet et export PDF ([`presentation/README.md`](presentation/README.md)) |

## Prérequis

- [uv](https://docs.astral.sh/uv/), pour l'environnement Python (3.12 ou plus) ;
- Docker, via Docker Desktop ou OrbStack, pour PostgreSQL ;
- Node.js et npm, pour le rendu du schéma et pour la présentation ;
- Google Chrome, pour l'export PDF de la présentation ;
- DataGrip, pour se connecter à la base.

## Démarrage

1. Télécharger les sources et les convertir en CSV dans `Resources/Data/` :

   ```bash
   make download
   ```

2. Créer la configuration locale de la base, puis remplacer la valeur de `POSTGRES_PASSWORD` dans `.env` :

   ```bash
   cp .env.example .env
   ```

3. Démarrer PostgreSQL :

   ```bash
   docker compose up -d
   ```

4. Se connecter à la base depuis DataGrip : paramètres dans [`docs/database.md`](docs/database.md).

5. Créer le schéma physique, charger les sources brutes dans le staging, puis alimenter les tables métiers :

   ```bash
   make db-schema
   make db-load
   make db-transform
   ```

## Commandes

| Commande | Rôle |
|---|---|
| `make download` | Télécharger les sources et produire les CSV |
| `make notebook` | Ouvrir Jupyter Lab sur `notebooks/` |
| `make db-schema` | Créer les schémas, tables, contraintes et index |
| `make db-load` | Charger les CSV locaux dans les tables de staging, avec contrôles |
| `make db-transform` | Alimenter les tables métiers à partir du staging |
| `make db-queries` | Exécuter les requêtes d'analyse et écrire leurs résultats dans `results/` |
| `make start` | Servir la présentation sur http://localhost:8080, avec rechargement automatique |
| `make build` | Produire la présentation en HTML autonome : `presentation/dist/index.html` |
| `make pdf` | Produire l'export PDF de la présentation : `presentation/dist/presentation.pdf` |
| `docker compose up -d` | Démarrer PostgreSQL |
| `docker compose ps` | Vérifier l'état de santé du service |
| `docker compose stop` | Arrêter le service |

Le rendu du schéma se fait avec `npm ci` puis `npm run schema:render`.

## Documentation

- [Besoins métier](BRIEF.md)
- [Dictionnaire des données](docs/Dictionnaire%20des%20données.xlsx)
- [Schéma relationnel](docs/schema/README.md)
- [Correspondance entre sources et modèle](docs/schema/source_mapping.md)
- [Base de données PostgreSQL](docs/database.md)
- [Résultats des requêtes d'analyse](docs/queries.md)
- [Présentation du projet](presentation/README.md)
