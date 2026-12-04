# OpenAura server in Docker

A Garry's Mod dedicated server (64-bit) with OpenAura from `../upload`, running the HL2RP
schema, and a MariaDB database for it. Run the commands from this folder:

```sh
cp .env.example .env      # optional: owner Steam ID, map, GSLT, passwords
docker compose up -d --build
docker compose logs -f gmod
```

- The server listens on UDP and TCP 27015. OpenAura creates its database tables on the first start.
- Server console: `docker attach openaura-gmod-1`, detach with Ctrl-P Ctrl-Q.
- Stopping: `docker compose stop` ends the server at once, without OpenAura's shutdown saves.
  Type `quit` in the console first for a clean shutdown.
- After changing `../upload`, run `docker compose up -d --build` again. Only the OpenAura
  layer is rebuilt; the server download is cached.
- Saved data lives in the `settings`, `data` and `db` volumes. `docker compose down -v` deletes it.
- `GAMEMODE` picks another schema (`cidertwo`, `newvegas`, `phasefour`, `severance`, `skeleton`).
- The default map is `gm_construct`, since the HL2RP city maps are not part of the game. To use one,
  mount its `.bsp` into `/home/steam/gmod/garrysmod/maps/` in `docker-compose.yml` and set `MAP`.
- Players download the content of the gamemodes and addons as the OpenAura Content Workshop addon
  (https://steamcommunity.com/sharedfiles/filedetails/?id=3850546872) when they join.
- The server needs a Game Server Login Token (`GSLT`) to be listed on the internet.
