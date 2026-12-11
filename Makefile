.PHONY: download notebook db-schema db-load db-transform db-queries start build pdf

download:
	uv run --locked python scripts/download_resources.py

notebook:
	uv run --locked jupyter lab notebooks --LabApp.extension_manager=readonly --no-browser

# PH2.1 : schéma physique. Les fichiers de sql/01_structure/ sont exécutés
# dans l'ordre alphabétique (préfixes 01, 02, ...).
db-schema:
	for f in sql/01_structure/*.sql; do \
		docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 < $$f || exit 1; \
	done

# PH2.2-01 : chargement brut des CSV locaux dans les tables de staging.
# Les compteurs de lignes attendus (lignes du fichier - 1 en-tête) sont passés
# au script, qui contrôle en-têtes et volumes et échoue sinon.
db-load:
	@for f in data_transactions data_ref_geo data_cities; do \
		test -f Resources/Data/$$f.csv || { echo "CSV manquant : Resources/Data/$$f.csv (voir make download)"; exit 1; }; \
	done
	docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 \
		-v expected_transaction=$$(awk 'END{print NR-1}' Resources/Data/data_transactions.csv) \
		-v expected_ref_geo=$$(awk 'END{print NR-1}' Resources/Data/data_ref_geo.csv) \
		-v expected_city=$$(awk 'END{print NR-1}' Resources/Data/data_cities.csv) \
		< sql/02_load/01_load_staging.sql

# PH2.2-02 : alimentation des tables métiers à partir du staging.
# L'année de référence de la population n'est dans aucun fichier source :
# elle est passée au script.
db-transform:
	docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 \
		-v reference_year=2020 \
		< sql/02_load/02_load_mart.sql

# Exécution des requêtes d'analyse sur les tables métiers.
# Chaque requête de sql/queries/ produit un résultat CSV
# de même nom dans results/.
db-queries:
	@mkdir -p results
	@for f in sql/queries/*.sql; do \
		echo "$$f" >&2; \
		docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 --csv -q \
			< $$f > results/$$(basename $${f%.sql}).csv || exit 1; \
	done

# Présentation reveal.js (P3) : les cibles détaillées sont dans presentation/Makefile.
# start sert le deck en local, build produit le HTML autonome, pdf produit l'export PDF.
start:
	$(MAKE) -C presentation start

build:
	$(MAKE) -C presentation build

pdf:
	$(MAKE) -C presentation pdf

