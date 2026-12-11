# Deck reveal.js : `make` sert le deck en local avec live reload.
.PHONY: all start build pdf shots clean

all: start

start: node_modules
	npm start

build: node_modules
	npm run build

# livrable PDF : pages de 1280x720 px (16:9)
pdf: node_modules
	npm run pdf

# rendus d'inspection : exactement 1280x720 (16:9)
shots: node_modules
	npm run shots

clean:
	rm -rf dist

node_modules: package.json package-lock.json
	npm install
