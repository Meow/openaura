#!/bin/bash
# Writes OpenAura's mysql.cfg and owner.cfg from the environment, then starts the
# server. Arguments are passed on to srcds.
set -euo pipefail

cd /home/steam/gmod

framework=garrysmod/gamemodes/openaura
gamemode=${GAMEMODE:-hl2rp}

if [ ! -f "garrysmod/gamemodes/$gamemode/$gamemode.txt" ]; then
  echo "There is no \"$gamemode\" gamemode in garrysmod/gamemodes." >&2
  exit 1
fi

# OpenAura's config parser reads "class key = value;" up to the first ";", so a
# value cannot contain one.
for name in MYSQL_HOST MYSQL_USERNAME MYSQL_PASSWORD MYSQL_DATABASE OWNER_STEAMID; do
  if [[ "${!name:-}" == *";"* ]]; then
    echo "$name contains a \";\", which OpenAura's config files cannot hold." >&2
    exit 1
  fi
done

for name in SERVER_NAME RCON_PASSWORD; do
  if [[ "${!name:-}" == *'"'* ]]; then
    echo "$name contains a double quote, which server.cfg cannot hold." >&2
    exit 1
  fi
done

cat > "$framework/mysql.cfg" <<EOF
// This is the MySQL configuration file for the OpenAura framework.
// Written by the container from its environment on every start.
[MySQL]
force mysql_characters_table = ${MYSQL_CHARACTERS_TABLE:-characters};
force mysql_players_table = ${MYSQL_PLAYERS_TABLE:-players};
force mysql_username = ${MYSQL_USERNAME:-openaura};
force mysql_password = ${MYSQL_PASSWORD:-openaura};
force mysql_database = ${MYSQL_DATABASE:-openaura};
force mysql_host = ${MYSQL_HOST:-db};
EOF

cat > "$framework/owner.cfg" <<EOF
// This is the owner configuration file for the OpenAura framework.
// Written by the container from its environment on every start.
[Owner]
force owner_steamid = ${OWNER_STEAMID:-STEAM_0:0:0000000};
EOF

# The hostname goes into server.cfg rather than onto the command line, where the
# engine keeps only its first word.
{
  echo "// Written by the container from its environment on every start."
  if [ -n "${SERVER_NAME:-}" ]; then
    echo "hostname \"$SERVER_NAME\""
  fi
  if [ -n "${RCON_PASSWORD:-}" ]; then
    echo "rcon_password \"$RCON_PASSWORD\""
  fi
} > garrysmod/cfg/server.cfg

# OpenAura does not survive Lua auto-refresh, so changes need a restart.
args=(
  -game garrysmod
  -console
  -disableluarefresh
  -port "${PORT:-27015}"
  +maxplayers "${MAXPLAYERS:-16}"
  +gamemode "$gamemode"
  +map "${MAP:-gm_construct}"
)

if [ -n "${GSLT:-}" ]; then
  args+=(+sv_setsteamaccount "$GSLT")
fi

# The server binary is started directly, with the library path srcds_run_x64
# would set, so that it gets the container's stop signal itself.
export LD_LIBRARY_PATH="$PWD/bin/linux64:.:bin/linux64:linux64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

exec ./bin/linux64/srcds "${args[@]}" "$@"
