#!/bin/bash
# Starts the dedicated district. Leave this terminal open.
# Ctrl+C tells connected toons the district is closing, then stops the server.
# Ctrl+C again stops it immediately.
#
# After an update that changes models or textures, start it with:
#   bash start-server.sh --import
# That re-imports the assets with the same Godot the server runs, then starts the server.

# The project is made with Godot 4.8, so the server should run 4.8 too.
# This uses the newest Godot_v4.8...-stable_linux.x86_64 in the home folder.
WANTED_VERSION="4.8"
OLD_GODOT="${HOME}/Godot_v4.7.2-stable_linux.x86_64"
PROJECT="$(cd "$(dirname "$0")" && pwd)"

GODOT=""
for candidate in "${HOME}"/Godot_v${WANTED_VERSION}*-stable_linux.x86_64; do
	if [ -f "$candidate" ]; then
		GODOT="$candidate"
	fi
done

if [ -z "$GODOT" ]; then
	if [ -f "$OLD_GODOT" ]; then
		echo "Warning: could not find Godot ${WANTED_VERSION} in ${HOME}"
		echo "Using Godot 4.7.2 for now. The project is made with ${WANTED_VERSION}, so some things may not work."
		GODOT="$OLD_GODOT"
	else
		echo "Could not find Godot ${WANTED_VERSION} in ${HOME}"
		exit 1
	fi
fi
if [ ! -f "$PROJECT/project.godot" ]; then
	echo "Could not find the project at $PROJECT"
	exit 1
fi

chmod +x "$GODOT" 2>/dev/null
echo "Using $(basename "$GODOT")"

if [ "$1" = "--import" ]; then
	echo "Importing models and textures. This can take a while..."
	if ! "$GODOT" --headless --path "$PROJECT" --import; then
		echo "The import reported a problem. The server was not started."
		exit 1
	fi
	echo "Import finished."
fi

STOP_FILE="$(mktemp "${TMPDIR:-/tmp}/tt-stop.XXXXXX")"
stopping=0
server_pid=0

shutdown_server() {
	if [ "$stopping" -eq 1 ]; then
		echo "Stopping immediately."
		if [ "$server_pid" -ne 0 ]; then
			kill -KILL "$server_pid" 2>/dev/null || true
		fi
		rm -f "$STOP_FILE"
		exit 1
	fi
	stopping=1
	echo "Telling players the district is closing..."
	printf 'quit\n' > "$STOP_FILE"
}

trap shutdown_server INT TERM

"$GODOT" --headless --path "$PROJECT" -- --stop-file "$STOP_FILE" &
server_pid=$!
while kill -0 "$server_pid" 2>/dev/null; do
	wait "$server_pid" || true
done
status=$?
rm -f "$STOP_FILE"
exit "$status"
