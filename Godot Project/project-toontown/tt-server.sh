#!/bin/bash
# Runs the Toontown district in the background and updates it with one command.
#
# Set it up once:   bash "$HOME/tt/tt-server.sh" setup
# After that:       tt update | start | stop | restart | status | log | backup
#                    players | say | kick | invasion | holiday | code | reports
#
# Godot is found the same way start-server.sh finds it, and that script still
# does the running. This one adds a service, backups and safe updates around it.

SELF="$(readlink -f "$0")"
PROJECT="$(dirname "$SELF")"
SERVICE="toontown"
UNIT="${HOME}/.config/systemd/user/${SERVICE}.service"
LOG="${HOME}/toontown-server.log"
SAVES="${XDG_DATA_HOME:-${HOME}/.local/share}/godot/app_userdata/Toontown-Reimagined"
BACKUPS="${HOME}/toontown-backups"
KEEP_BACKUPS=10
ORDER="${SAVES}/server_command.txt"
ANSWER="${SAVES}/server_reply.txt"
# The private GitHub page for bug reports, and its key. Not with the saves, so no backup has it.
REPORTS="${TT_REPORTS_FILE:-${HOME}/.config/toontown/reports.json}"
# How long players get before a stop, unless the command says otherwise.
DEFAULT_MINUTES=5
MINUTE="${TT_MINUTE:-60}"
READY="Dedicated server listening on UDP port"
READY_WAIT="${TT_READY_WAIT:-180}"
WANTED_VERSION="4.8"

say() { echo "$@"; }
die() { echo "$@" >&2; exit 1; }

repo() { git -C "$PROJECT" "$@"; }

find_godot() {
	local found=""
	local candidate
	for candidate in "${HOME}"/Godot_v${WANTED_VERSION}*-stable_linux.x86_64; do
		[ -f "$candidate" ] && found="$candidate"
	done
	[ -n "$found" ] || return 1
	chmod +x "$found" 2>/dev/null
	echo "$found"
}

need_setup() {
	[ -f "$UNIT" ] || die "The background server is not set up yet. Run: bash \"$SELF\" setup"
}

is_running() { systemctl --user is-active --quiet "$SERVICE"; }

# A server started by hand holds the port, so the background one could not open.
by_hand() {
	is_running && return 1
	pgrep -u "$(id -u)" -f -- "--headless --path .*project-toontown" >/dev/null 2>&1
}

log_size() { stat -c %s "$LOG" 2>/dev/null || echo 0; }

start_server() {
	if is_running; then
		say "The server is already running."
		return 0
	fi
	if by_hand; then
		say "A server is already running in another window. Press Ctrl+C there first, then try again."
		return 1
	fi
	if [ "$(log_size)" -gt 20000000 ]; then
		mv -f "$LOG" "${LOG}.old"
	fi
	touch "$LOG"
	local from
	from="$(log_size)"
	say "Starting the server..."
	systemctl --user reset-failed "$SERVICE" 2>/dev/null
	systemctl --user start "$SERVICE" || return 1
	local waited=0
	while [ "$waited" -lt "$READY_WAIT" ]; do
		if tail -c +"$((from + 1))" "$LOG" | grep -q "$READY"; then
			say "The server is up. Players can join."
			return 0
		fi
		if systemctl --user is-failed --quiet "$SERVICE"; then
			break
		fi
		sleep 1
		waited=$((waited + 1))
	done
	say "The server did not come up. The last lines it printed:"
	tail -c +"$((from + 1))" "$LOG" | tail -n 15
	return 1
}

minutes() {
	if [ "$1" -eq 1 ]; then echo "1 minute"; else echo "$1 minutes"; fi
}

# Hands the running district one line and prints its answer. The district takes
# the file away when it is done, so a file that stays means nobody read it.
order() {
	is_running || return 1
	rm -f "$ORDER" "$ANSWER"
	printf '%s\n' "$1" >"${ORDER}.new" && mv -f "${ORDER}.new" "$ORDER" || return 1
	local tries
	for tries in $(seq 24); do
		if [ ! -f "$ORDER" ]; then
			cat "$ANSWER" 2>/dev/null
			rm -f "$ANSWER"
			return 0
		fi
		sleep 0.25
	done
	rm -f "$ORDER"
	return 1
}

announce() { order "say $1" >/dev/null; }

ask() {
	need_setup
	is_running || die "The server is stopped."
	order "$1" || die "The server did not answer. It may still be starting, or be too old for this command."
}

# How many toons are on, from what the district printed since it last started.
players_on() {
	awk -v ready="$READY" '
		index($0, ready) { on = 0 }
		/^Peer [0-9]+ joined .*\. [0-9]+ connected\.$/ { on = $(NF - 1) }
		/ disconnected\. [0-9]+ still connected\.$/ { on = $(NF - 2) }
		END { print on + 0 }
	' "$LOG" 2>/dev/null || echo 0
}

# "now", a number of minutes, or nothing for the usual wait.
read_minutes() {
	case "${1:-}" in
		"") echo "$DEFAULT_MINUTES" ;;
		now) echo 0 ;;
		*[!0-9]*) return 1 ;;
		*) [ "${#1}" -le 3 ] && echo "$((10#$1))" ;;
	esac
}

call_off() {
	trap - INT
	announce "The district will stay open after all."
	say ""
	say "Called off. The server is still running."
	exit 1
}

# Tells players a stop is coming, and waits. $1 is minutes, $2 what will happen.
countdown() {
	local left="$1"
	local what="$2"
	is_running && [ "$left" -gt 0 ] || return 0
	local on
	on="$(players_on)"
	if [ "$on" -eq 0 ]; then
		say "Nobody is playing, so there is no need to wait."
		return 0
	fi
	if ! announce "The district will ${what} in $(minutes "$left")."; then
		say "The server that is running now is too old to show messages, so players get no warning this time."
		return 0
	fi
	say "${on} playing. Told them the district will ${what} in $(minutes "$left"). Press Ctrl+C to call it off."
	trap call_off INT
	while [ "$left" -gt 0 ]; do
		sleep "$MINUTE"
		left=$((left - 1))
		if [ "$(players_on)" -eq 0 ]; then
			say "Everyone has left."
			break
		fi
		case "$left" in
			1 | 2 | 3 | 5 | 10 | 15 | 30)
				announce "The district will ${what} in $(minutes "$left")."
				say "$(minutes "$left") left."
				;;
		esac
	done
	trap - INT
	[ "$left" -gt 0 ] || { announce "The district will ${what} now." && sleep 3; }
	return 0
}

stop_server() {
	is_running || systemctl --user is-failed --quiet "$SERVICE" || return 0
	say "Telling players the district is closing, then stopping..."
	systemctl --user stop "$SERVICE"
}

backup() {
	if [ ! -d "$SAVES" ]; then
		say "There are no saved toons yet, so there is nothing to back up."
		return 0
	fi
	local to
	to="${BACKUPS}/$(date +%Y-%m-%d_%H-%M-%S)"
	mkdir -p "$to" || return 1
	local item
	for item in "$SAVES"/*; do
		[ -f "$item" ] || continue
		cp -p "$item" "$to/" || return 1
	done
	say "Backed up everyone's toons to $to"
	# Names sort by date, so the oldest come first.
	local all=("$BACKUPS"/20*)
	local extra=$((${#all[@]} - KEEP_BACKUPS))
	local index
	for ((index = 0; index < extra; index++)); do
		rm -rf -- "${all[$index]}"
	done
	return 0
}

import_assets() {
	local godot
	godot="$(find_godot)" || { say "Could not find Godot ${WANTED_VERSION} in ${HOME}."; return 1; }
	say "Importing new and changed models and textures..."
	local log="${HOME}/toontown-import.log"
	: >"$log"
	# Printed a line at a time, or the percent would only move in jumps.
	local live=()
	command -v stdbuf >/dev/null 2>&1 && live=(stdbuf -oL)
	"${live[@]}" "$godot" --headless --path "$PROJECT" --import >"$log" 2>&1 &
	local job=$!
	trap 'kill "$job" 2>/dev/null' EXIT
	watch_import "$job" "$log"
	wait "$job"
	local result=$?
	trap - EXIT
	return "$result"
}

# "about 4 minutes", from a number of seconds.
about() {
	if [ "$1" -lt 50 ]; then
		echo "less than a minute"
	else
		echo "about $(minutes $((($1 + 30) / 60)))"
	fi
}

# How far the import is: the phase, the files done and the files in all. Godot
# names every file it finishes after "reimport", and says how many at the start.
import_step() {
	awk '
		{ gsub(/\033\[[0-9;]*m/, ""); sub(/\r$/, "") }
		/ reimport \| Started .*\([0-9]+ steps\)/ {
			n = $0; sub(/.*\(/, "", n); sub(/ steps.*/, "", n)
			if (all == 0) all = n + 0
			phase = "files"
			next
		}
		/ reimport \| (Finalizing|Executing|Preparing)/ { if (/Finalizing/) phase = "end"; next }
		/^\[ *[0-9]+% \] reimport \| / {
			p = $0; sub(/^\[ */, "", p); sub(/%.*/, "", p)
			if (p + 0 > most) most = p + 0
			done++
		}
		END {
			if (done > all) done = all
			print (phase == "" ? "look" : phase), done + 0, all + 0, most + 0
		}
	' "$1" 2>/dev/null
}

# Shows the percent and the time left until the import is over. In a window the
# line is rewritten in place. Anywhere else it prints a line every ten percent.
watch_import() {
	local job="$1"
	local log="$2"
	local began=$SECONDS
	local from=0 told=-1 shown="" phase count all most percent left line
	while kill -0 "$job" 2>/dev/null; do
		read -r phase count all most <<<"$(import_step "$log")"
		percent="${most:-0}"
		line="  Looking for what changed..."
		if [ "$phase" = "files" ] && [ "${all:-0}" -gt 0 ]; then
			[ "$from" -gt 0 ] || from=$((SECONDS > 0 ? SECONDS : 1))
			[ "$percent" -le 99 ] || percent=99
			line="  ${percent}% done, $((all * percent / 100)) of ${all} files"
			# The first few files say little about the rest.
			if [ "$percent" -ge 2 ] && [ $((SECONDS - from)) -ge 5 ]; then
				left=$(((SECONDS - from) * (100 - percent) / percent))
				line="${line}, $(about "$left") left"
			fi
		elif [ "$phase" = "end" ]; then
			percent=99
			line="  99% done, finishing up..."
		fi
		if [ -t 1 ]; then
			printf '\r\033[K%s' "$line"
		elif [ "$phase" != "look" ] && [ $((percent / 10)) -gt "$told" ]; then
			told=$((percent / 10))
			say "$line"
		fi
		sleep 1
	done
	[ -t 1 ] && printf '\r\033[K'
	left=$((SECONDS - began))
	say "  Import finished after $((left / 60))m $((left % 60))s."
}

go_back() {
	say "Going back to the version that worked (${1:0:9})..."
	repo checkout -q -- ':(glob)**/*.import' 2>/dev/null
	repo reset -q --keep "$1" || die "Could not go back. The server is stopped. Its files are at $(repo rev-parse --short HEAD)."
	import_assets
	start_server || die "The old version did not start either. Run: tt log"
	die "The update was undone, and the old version is running again."
}

update() {
	need_setup
	local wait_for
	wait_for="$(read_minutes "$1")" || die "Use a number of minutes, or now. For example: tt update 10"
	by_hand && die "A server is already running in another window. Press Ctrl+C there first, then try again."
	repo rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1 || die "This copy does not follow a GitHub branch."
	find_godot >/dev/null || die "Could not find Godot ${WANTED_VERSION} in ${HOME}."
	say "Downloading from GitHub ($(repo rev-parse --abbrev-ref HEAD) branch). The server stays up for this part."
	GIT_TERMINAL_PROMPT=0 repo fetch -q || die "The download failed. Nothing was changed."
	local old new
	old="$(repo rev-parse HEAD)"
	new="$(repo rev-parse '@{u}')"
	if [ "$old" = "$new" ]; then
		say "Already on the newest version ($(repo rev-parse --short HEAD))."
		is_running || start_server
		return
	fi
	repo merge-base --is-ancestor "$old" "$new" || die "This server has commits GitHub does not have. Nothing was changed."
	# An import can rewrite these on its own. GitHub's copies are the right ones.
	repo checkout -q -- ':(glob)**/*.import' 2>/dev/null
	if ! repo diff --quiet HEAD --; then
		say "These files were changed on the server:"
		repo diff --name-only HEAD -- | head -n 10
		die "Nothing was updated. Ask before removing them."
	fi
	countdown "$wait_for" "restart for an update"
	stop_server
	backup || { start_server; die "The backup failed, so nothing was updated."; }
	if ! repo merge -q --ff-only '@{u}'; then
		start_server
		die "The update could not be put in place. The old version is running."
	fi
	if ! import_assets; then
		say "The import reported a problem:"
		tail -n 15 "${HOME}/toontown-import.log"
		go_back "$old"
	fi
	start_server || { stop_server; go_back "$old"; }
	say "Updated to $(repo log -1 --format='%h  %s')"
}

halt() {
	need_setup
	local wait_for
	wait_for="$(read_minutes "$1")" || die "Use a number of minutes, or now. For example: tt restart 10"
	countdown "$wait_for" "$2"
	stop_server
}

setup() {
	command -v systemctl >/dev/null 2>&1 || die "This computer does not use systemd, so the background server can not be set up."
	by_hand && die "Stop the running server first with Ctrl+C in its window, then run this again."
	find_godot >/dev/null || die "Could not find Godot ${WANTED_VERSION} in ${HOME}."
	mkdir -p "$(dirname "$UNIT")"
	cat >"$UNIT" <<UNIT_FILE
[Unit]
Description=Toontown Reimagined district
StartLimitIntervalSec=300
StartLimitBurst=5

[Service]
ExecStart=/bin/bash "${PROJECT}/start-server.sh"
Restart=always
RestartSec=5
KillMode=mixed
TimeoutStopSec=90
StandardOutput=append:${LOG}
StandardError=append:${LOG}

[Install]
WantedBy=default.target
UNIT_FILE
	systemctl --user daemon-reload || die "Could not reach your user services. Log in to the server directly as $(id -un), not with su or sudo, and try again."
	systemctl --user enable -q "$SERVICE"
	say "Your password lets the server run while you are logged out, and adds the tt command."
	sudo loginctl enable-linger "$(id -un)" || say "Could not turn that on. The server will stop when you log out."
	printf '#!/bin/bash\nexec bash "%s" "$@"\n' "$SELF" | sudo tee /usr/local/bin/tt >/dev/null && sudo chmod 755 /usr/local/bin/tt || die "Could not add the tt command."
	start_server || exit 1
	say ""
	say "All set. You can close this window. From now on:"
	usage
}

status() {
	need_setup
	if is_running; then
		say "The server is running since $(systemctl --user show -p ActiveEnterTimestamp --value "$SERVICE")."
		say "Playing now: $(players_on)"
	elif by_hand; then
		say "The server is running by hand in another window."
	else
		say "The server is stopped."
	fi
	say "Version: $(repo log -1 --format='%h  %s')"
	say "Newest backup: $(ls -1 "$BACKUPS" 2>/dev/null | tail -n 1)"
}

# Asks for the private page and its key, checks both with GitHub, and keeps them
# where only this user can read them. The key is never shown or put in a command.
reports_setup() {
	command -v curl >/dev/null 2>&1 || die "This needs curl. Install it first with: sudo apt install curl"
	local page key found
	say "Which private GitHub page should the bug reports go to?"
	read -r -p "Owner/name or its web address: " page || die "Nothing was changed."
	page="${page#https://github.com/}"
	page="${page%/}"
	page="${page%.git}"
	[[ "$page" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || die "That does not look like a GitHub page. For example: yourname/bug-reports"
	say "Paste the key for that page and press Enter. It stays hidden while you paste."
	read -rs -p "Key: " key || die "Nothing was changed."
	say ""
	[[ "$key" =~ ^[A-Za-z0-9_]+$ ]] || die "That does not look like a GitHub key. Nothing was changed."
	found="$(printf 'header = "Authorization: Bearer %s"\n' "$key" | curl -sS -m 30 -K - -A toontown-bug-reports "${TT_GITHUB_API:-https://api.github.com}/repos/${page}")" || die "Could not reach GitHub. Nothing was changed."
	grep -q '"full_name"' <<<"$found" || die "GitHub did not find that page with that key. Nothing was changed."
	# Reports have pictures of the game and players' words in them.
	grep -Eq '"private": *true' <<<"$found" || die "That page is public, so anyone could read the reports. Make it private first. Nothing was changed."
	mkdir -p "$(dirname "$REPORTS")" || die "Could not make the folder for the key."
	(umask 077 && printf '{"repo": "%s", "key": "%s"}\n' "$page" "$key" >"${REPORTS}.new") && mv -f "${REPORTS}.new" "$REPORTS" || die "The key could not be saved."
	say "Saved. Bug reports go to https://github.com/${page}/issues"
	say "Try it with: tt reports test"
}

usage() {
	say "  tt update    get the newest version and restart"
	say "  tt start     start the server"
	say "  tt stop      stop the server"
	say "  tt restart   stop it and start it again"
	say "  tt status    see if it is running, and which version"
	say "  tt players   see who is online and where"
	say "  tt say ...   show everyone online a message (type tt say alone if it has a ' in it)"
	say "  tt kick NAME            take someone off the server"
	say "  tt invasion flunky 500  start a Cog invasion (tt invasion stop ends it)"
	say "  tt holiday double xp    start a holiday (type tt holiday alone to see how)"
	say "  tt code      make prize codes for the Codes page (type it alone to see how)"
	say "  tt reports   see how many bug reports there are (tt reports setup sends them to GitHub)"
	say "  tt log       watch what it prints (Ctrl+C to leave; the server keeps going)"
	say "  tt backup    back up everyone's toons now"
	say ""
	say "Update, stop and restart give players ${DEFAULT_MINUTES} minutes when anyone is on. Pick your own"
	say "time with a number, like tt update 10, or use tt update now."
}

# In one function, so an update that replaces this file can not change it midway.
main() {
	case "${1:-}" in
		setup) setup ;;
		update) update "${2:-}" ;;
		start) need_setup; start_server ;;
		stop) halt "${2:-}" "close" && say "The server is stopped." ;;
		restart) halt "${2:-}" "restart" && start_server ;;
		say)
			shift
			local words="$*"
			# On the command line a ' or & means something else. Here anything can be typed.
			if [ -z "$words" ] && [ -t 0 ]; then
				need_setup
				is_running || die "The server is stopped."
				read -r -p "  Message for everyone online: " words
			fi
			[ -n "$words" ] || die "Type a message too. For example: tt say Trolley party at 8"
			ask "say $words"
			;;
		players) ask "players" ;;
		kick)
			shift
			[ -n "$*" ] || die "Type the toon's name too. For example: tt kick Flippy"
			ask "kick $*"
			;;
		invasion)
			shift
			[ -n "$*" ] || die "Say which Cog too. For example: tt invasion flunky 500, or tt invasion stop"
			ask "invasion $*"
			;;
		holiday)
			shift
			ask "holiday $*"
			;;
		code)
			shift
			ask "code $*"
			;;
		reports)
			case "${2:-}" in
				setup) reports_setup ;;
				off) rm -f "$REPORTS" && say "Bug reports stay on this server now, and the key is gone from it." ;;
				"" | test) ask "reports ${2:-}" ;;
				*) die "Use tt reports, tt reports setup, tt reports test or tt reports off." ;;
			esac
			;;
		status) status ;;
		log) tail -n 40 -F "$LOG" ;;
		backup) backup ;;
		*) usage ;;
	esac
}

main "$@"
exit $?
