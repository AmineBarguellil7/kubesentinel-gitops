#!/usr/bin/env bash
# Checks and unit-tests the demo alerts with promtool (needs Docker and python3 with PyYAML).
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 -c 'import sys, yaml; yaml.safe_dump(yaml.safe_load(sys.stdin)["spec"], sys.stdout)' \
  < ../apps/demo/prometheusrule.yaml > "$work/rules.yaml"
cp demo-alerts.test.yaml "$work/"
chmod -R a+rX "$work"
promtool() { docker run --rm -v "$work":/w:ro -w /w --entrypoint promtool "prom/prometheus:${PROM_VERSION:-v3.16.0}" "$@"; }
promtool check rules rules.yaml
promtool test rules demo-alerts.test.yaml
