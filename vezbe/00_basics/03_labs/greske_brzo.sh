#!/usr/bin/env bash
# BRZA verzija: jedan jedini proces (awk) prolazi kroz ceo fajl.
set -euo pipefail
awk '$4 == 500 { n++ } END { print "broj gresaka (500): " n+0 }' access.log
