
#!/bin/bash
# set -e: Exit immediately if a command exits with a non-zero status.
set -e

echo "SIMPLE DB only setup script"
echo "\n"

# Default area can be overridden by first script argument.
area="${1:-Stockholm}"

# save cwd
project_root=$(pwd)

echo "Building openmaptiles-tools docker image"
cd ../openmaptiles-tools
echo "make build-docker"
make build-docker

echo "Setting up openmaptiles postgis database"
cd $project_root

if [ "$(uname -m)" = "arm64" ]; then
	echo "Apple Silicon detected: make build-native-arm64-images"
	echo "make build-native-arm64-images"
	make build-native-arm64-images
	echo "\n"
fi


echo "Build the project sql, yaml, etc files"
echo "make"
make

echo "\n\n"
echo "Downloading data for area=$area"
echo "make download area=$area"
make download area="$area"

echo "\n\n"
echo "Importing generic data"
echo "make import-data"
make import-data

echo "\n\n"
echo "Importing OSM data for area=$area"
echo "make import-osm area=$area"
make import-osm area="$area"

echo "\n\n"
echo "Importing Wikidata"
echo "make import-wikidata"
make import-wikidata

echo "\n\n"
echo "Importing SQL functions, views, etc"
echo "make import-sql"
make import-sql
echo "\n\n"

echo "Success!"


