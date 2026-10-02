#!/bin/bash
set -e

rm -rf public/* resources/*
hugo
rsync -avz --delete public/ root@docs.nova.storage:/var/www/docs.nova.storage/
