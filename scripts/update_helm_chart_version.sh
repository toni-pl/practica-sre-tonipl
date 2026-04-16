#!/usr/bin/env sh

set -eu

NEXT_RELEASE_VERSION="${1:-}"

if [ -z "${NEXT_RELEASE_VERSION}" ]; then
  echo "Usage: $0 <version>"
  exit 1
fi

NEXT_RELEASE_VERSION="${NEXT_RELEASE_VERSION#v}"
CHART_DIR="./helm/fast-api-webapp"
VALUES_FILE="${CHART_DIR}/values.yaml"

echo "Updating Helm chart image tag to ${NEXT_RELEASE_VERSION}"
version="${NEXT_RELEASE_VERSION}" yq e -i '.image.tag = env(version)' "${VALUES_FILE}"

echo "Regenerating Helm docs for ${CHART_DIR}"
helm-docs -c "${CHART_DIR}"
