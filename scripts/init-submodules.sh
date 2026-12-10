#!/usr/bin/env bash
# Shallowly initializes only the submodules that `forge build` compiles sources from.
#
# `git submodule update --init --recursive` clones ~230 nested repositories (several GB), almost all of them test
# dependencies of our dependencies. The build reads only from the top-level submodules and the four nested ones below.
# If a spell imports from another nested submodule, `forge build` fails with a missing-file error: init it here too.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

git submodule update --init --depth 1 --jobs 8

git -C lib/diamond-pau submodule update --init --depth 1 --jobs 2 -- lib/openzeppelin-contracts lib/nfat &
diamond_pau=$!
git -C lib/spark-gov-relay submodule update --init --depth 1 -- lib/openzeppelin-contracts &
spark_gov_relay=$!
wait "$diamond_pau"
wait "$spark_gov_relay"

git -C lib/diamond-pau/lib/nfat submodule update --init --depth 1 -- lib/openzeppelin-contracts
