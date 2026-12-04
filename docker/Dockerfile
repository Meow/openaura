# A Garry's Mod dedicated server with OpenAura installed.
#
# The OpenAura tree comes from the "openaura" build context, the "upload" folder of
# this repository (docker-compose.yml points it at ../upload).
# It holds the garrysmod folder: the gamemodes, the addons, the Lua shims and
# the binary modules (gmsv_file, gmsv_mysqloo).
FROM steamcmd/steamcmd:debian-trixie

ARG UID=1000
RUN useradd --create-home --shell /bin/bash --uid "$UID" steam

USER steam
ENV USER=steam HOME=/home/steam
WORKDIR /home/steam/gmod

# Let steamcmd update itself first. Running the download right after the
# self-update tends to fail with "Missing configuration".
RUN steamcmd +quit

# The shipped binary modules are tested on the 64-bit server, so it comes from
# the x86-64 branch. The download is retried, as it fails from time to time.
RUN attempt=0; until steamcmd +force_install_dir /home/steam/gmod +login anonymous +app_update 4020 -beta x86-64 validate +quit; do \
      attempt=$((attempt + 1)); [ "$attempt" -lt 5 ] || exit 1; sleep 10; \
    done

COPY --from=openaura --chown=steam:steam garrysmod garrysmod

# The folders OpenAura saves its data into (fileio writes to
# garrysmod/settings/openaura, the game's file library to garrysmod/data) exist
# in the image, so that the volumes mounted on them belong to the server's user.
RUN mkdir -p garrysmod/settings/openaura garrysmod/data

COPY --chown=steam:steam --chmod=755 entrypoint.sh /home/steam/entrypoint.sh

VOLUME ["/home/steam/gmod/garrysmod/settings/openaura", "/home/steam/gmod/garrysmod/data"]

EXPOSE 27015/udp 27015/tcp

ENTRYPOINT ["/home/steam/entrypoint.sh"]
