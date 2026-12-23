#!/bin/sh
set -eu

# The downstream job exports both parameters. Refuse to inspect any default or
# shared project if the caller did not supply its own isolated project name.
: "${STACK_NAME_OVERRIDE:?an isolated Compose project name is required}"
: "${CONFIG_SERVER_IMAGE_TAG:?the candidate image tag is required}"
case "$STACK_NAME_OVERRIDE" in
  config-server-ci-*) ;;
  *) echo 'Refusing to inspect a non-test Compose project' >&2; exit 1 ;;
esac

candidate="registry:5000/offbeat-iot/config-server:${CONFIG_SERVER_IMAGE_TAG}"
container=$(docker compose --project-name "$STACK_NAME_OVERRIDE" -f rendered-stack.yaml ps --all -q config-server)
if [ -z "$container" ] || [ "$(printf '%s\n' "$container" | wc -l | tr -d ' ')" != 1 ]; then
  echo 'Expected exactly one isolated Config Server container' >&2
  exit 1
fi

# The buildx candidate may have been pushed without loading its tag locally.
# Pulling by tag also lets us compare the registry candidate's local image ID
# with the immutable image ID actually used by the running container.
docker pull "$candidate" >/dev/null
expected=$(docker image inspect --format '{{.Id}}' "$candidate")
actual=$(docker inspect --format '{{.Image}}' "$container")
if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
  echo 'The running container does not use the candidate image' >&2
  exit 1
fi

response=$(docker exec "$container" wget -q -O - http://127.0.0.1:8890/soren-app/default/main)
if ! printf '%s' "$response" | grep -Eq '"ci\.candidate-probe"[[:space:]]*:[[:space:]]*"config-server-isolated-test"'; then
  echo 'Config Server did not return the expected isolated fixture' >&2
  exit 1
fi
echo 'Candidate image served the isolated configuration fixture.'
