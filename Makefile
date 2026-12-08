.PHONY: download

download:
	uv run --locked python scripts/download_resources.py
