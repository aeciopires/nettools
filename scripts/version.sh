#!/usr/bin/env bash
#
# Single source of truth for the nettools version: the VERSION file in the
# repository root (plain semver, e.g. 3.3.0, no "v" prefix).
#
# Everything else is derived from it:
#   - the Makefile reads it (image tag and the git tag vX.Y.Z of "make release");
#   - .github/workflows/docker-publish.yml checks that the pushed tag matches it;
#   - the image tag in nettools.yaml and README.md is updated by "set".
#
# Usage:
#   scripts/version.sh get            # print the version
#   scripts/version.sh set X.Y.Z      # write VERSION and update every derived file
#   scripts/version.sh check          # fail if a derived file is out of sync
#
# NOTE: keep this script compatible with Bash 3.2 and BSD sed (macOS).

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION_FILE="${REPO_ROOT}/VERSION"
CHART_FILE=''
VALUES_FILE=''
CHANGELOG_FILE='CHANGELOG.md'
# Extended regex of the CHANGELOG section of a version (@VERSION@ is replaced)
CHANGELOG_REGEX='^#+ +\[?v?@VERSION@\]?([[:space:]]|$)'
# "yes" when the VERSION file ends with a newline
VERSION_NEWLINE='yes'
NEXT_STEPS='Commit, then run "make release" after the merge (it pushes the tag that publishes the image)'
# Other files that show the version: "file|prefix" per line, where "prefix" is the
# extended regex right before the X.Y.Z (no "#" and no capture groups)
REFS='nettools.yaml|aeciopires/nettools:
README.md|aeciopires/nettools:'
SEMVER='[0-9]+\.[0-9]+\.[0-9]+'

die() {
  echo "[ERROR] $*" >&2
  exit 1
}

usage() {
  sed -n '/^# Usage:/,/^#$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 2
}

validate() {
  [[ "$1" =~ ^${SEMVER}$ ]] || die "invalid version '$1' (expected X.Y.Z, without the 'v' prefix)"
}

get_version() {
  [ -f "${VERSION_FILE}" ] || die "file not found: ${VERSION_FILE}"
  local version
  version="$(tr -d '[:space:]' < "${VERSION_FILE}")"
  validate "${version}"
  echo "${version}"
}

# Portable in-place sed (GNU and BSD)
sed_in_place() {
  local expression="$1" file="$2"
  sed -i.bak -E "${expression}" "${file}"
  rm -f "${file}.bak"
}

# Prints "file:line:version" for every reference listed in REFS
ref_versions() {
  local file prefix
  while IFS='|' read -r file prefix; do
    [ -n "${file}" ] || continue
    grep -noE "${prefix}${SEMVER}" "${REPO_ROOT}/${file}" \
      | sed -E "s#^([0-9]+):(.*[^0-9.])?(${SEMVER})([^0-9.].*)?\$#${file}:\1:\3#" || true
  done <<< "${REFS}"
}

# Prints the appVersion of Chart.yaml without the quotes
chart_app_version() {
  sed -n 's/^appVersion:[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}[[:space:]]*$/\1/p' "${REPO_ROOT}/${CHART_FILE}"
}

# Prints the image.tag of values.yaml without the quotes
values_image_tag() {
  awk '/^image:/ { in_image = 1; next }
       /^[^[:space:]#]/ { in_image = 0 }
       in_image && /^[[:space:]]+tag:/ { sub(/^[[:space:]]+tag:[[:space:]]*/, ""); gsub(/"/, ""); print; exit }' "${REPO_ROOT}/${VALUES_FILE}"
}

cmd_set() {
  local new="${1:-}" old file prefix
  [ -n "${new}" ] || usage
  validate "${new}"
  old="$(get_version)"

  if [ "${VERSION_NEWLINE}" = "yes" ]; then
    printf '%s\n' "${new}" > "${VERSION_FILE}"
  else
    printf '%s' "${new}" > "${VERSION_FILE}"
  fi
  if [ -n "${CHART_FILE}" ]; then
    sed_in_place "s/^appVersion:.*/appVersion: \"${new}\"/" "${REPO_ROOT}/${CHART_FILE}"
  fi
  while IFS='|' read -r file prefix; do
    [ -n "${file}" ] || continue
    sed_in_place "s#(${prefix})${SEMVER}#\\1${new}#g" "${REPO_ROOT}/${file}"
  done <<< "${REFS}"

  echo "[OK] version ${old} -> ${new}: VERSION${CHART_FILE:+, ${CHART_FILE} (appVersion)} and the references listed in scripts/version.sh"
  echo "Next steps:"
  echo "  1. Add the section of ${new} to ${CHANGELOG_FILE}"
  echo "  2. ${NEXT_STEPS}"
}

cmd_check() {
  local version errors=0 value line
  version="$(get_version)"

  if [ -n "${CHART_FILE}" ]; then
    value="$(chart_app_version)"
    if [ "${value}" != "${version}" ]; then
      echo "[ERROR] ${CHART_FILE} appVersion is '${value}', expected '${version}' (run: scripts/version.sh set ${version})" >&2
      errors=$((errors + 1))
    fi
    value="$(values_image_tag)"
    if [ -n "${value}" ]; then
      echo "[ERROR] ${VALUES_FILE} image.tag must be empty (it defaults to the chart appVersion), found '${value}'" >&2
      errors=$((errors + 1))
    fi
  fi

  if ! grep -qE "${CHANGELOG_REGEX//@VERSION@/${version//./\\.}}" "${REPO_ROOT}/${CHANGELOG_FILE}"; then
    echo "[ERROR] ${CHANGELOG_FILE} has no section for ${version}" >&2
    errors=$((errors + 1))
  fi

  while IFS= read -r line; do
    [ -n "${line}" ] || continue
    if [ "${line##*:}" != "${version}" ]; then
      echo "[ERROR] ${line%:*} shows version ${line##*:}, expected ${version}" >&2
      errors=$((errors + 1))
    fi
  done <<< "$(ref_versions)"

  [ "${errors}" -eq 0 ] || die "${errors} file(s) out of sync with VERSION (${version})"
  echo "[OK] every file matches VERSION (${version})"
}

case "${1:-}" in
  get) get_version ;;
  set) shift; cmd_set "$@" ;;
  check) cmd_check ;;
  *) usage ;;
esac
