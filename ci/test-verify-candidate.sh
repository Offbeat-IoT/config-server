#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cat > "$tmp/docker" <<'MOCK'
#!/bin/sh
case "$1 $2" in
  'pull registry:5000/offbeat-iot/config-server:candidate-sha')
    [ "${MOCK_CASE:-success}" != missing-image ] || exit 1 ;;
  'compose --project-name')
    case "${MOCK_CASE:-success}" in
      missing-container) exit 0 ;;
      multiple-containers) printf 'first\nsecond\n' ;;
      *) echo container-id ;;
    esac ;;
  'image inspect')
    [ "${MOCK_CASE:-success}" != missing-image ] || exit 1
    echo candidate-image-id ;;
  'inspect --format')
    if [ "${MOCK_CASE:-success}" = wrong-image ]; then echo other-image-id; else echo candidate-image-id; fi ;;
  'exec container-id')
    if [ "${MOCK_CASE:-success}" = wrong-response ]; then
      echo '{"propertySources":[]}'
    else
      echo '{"propertySources":[{"source":{"ci.candidate-probe":"config-server-isolated-test"}}]}'
    fi ;;
  *) echo 'Unexpected Docker command' >&2; exit 1 ;;
esac
MOCK
chmod +x "$tmp/docker"
PATH="$tmp:$PATH"
export PATH
STACK_NAME_OVERRIDE=config-server-ci-pr-9-3
CONFIG_SERVER_IMAGE_TAG=candidate-sha
export STACK_NAME_OVERRIDE CONFIG_SERVER_IMAGE_TAG

sh "$root/ci/verify-candidate.sh"
for MOCK_CASE in missing-container multiple-containers missing-image wrong-image wrong-response; do
  export MOCK_CASE
  if sh "$root/ci/verify-candidate.sh" >/dev/null 2>&1; then
    echo "Expected verification to fail: $MOCK_CASE" >&2
    exit 1
  fi
done
unset MOCK_CASE
STACK_NAME_OVERRIDE=configuration-core
export STACK_NAME_OVERRIDE
if sh "$root/ci/verify-candidate.sh" >/dev/null 2>&1; then
  echo 'Expected verification to reject a production project name' >&2
  exit 1
fi
echo 'Candidate verification contract tests passed.'
