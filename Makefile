.PHONY: download notebook db-schema

download:
	uv run --locked python scripts/download_resources.py

notebook:
	uv run --locked jupyter lab notebooks --LabApp.extension_manager=readonly --no-browser

db-schema:
	for f in sql/01_schemas.sql sql/02_staging.sql sql/03_mart.sql sql/04_indexes.sql; do \
		docker compose exec -T postgres psql -U postgres -d dataimmo -v ON_ERROR_STOP=1 < $$f || exit 1; \
	done
