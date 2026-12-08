.PHONY: download notebook

download:
	uv run --locked python scripts/download_resources.py

notebook:
	uv run --locked jupyter lab notebooks --LabApp.extension_manager=readonly --no-browser
