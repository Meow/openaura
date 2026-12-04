# OpenAura

This is a software preservation project. Think of it like a museum exhibit.

The aim of this project is to take OpenAura and make it run on modern Garry's Mod with as few modification as humanly possible. This project does not aim to patch its bugs, nor does it seek to optimize it or change any of its behaviors. We merely provide Lua shims that stand in for defunct features (such as OpenAuth, tmysql, sourcenet3), and patch things where absolutely required.

## OpenAuth

As part of the research to make this project possible, I have decompiled and reproduced OpenAuth binary module. The source for it can be found in the "openauth" folder.

OpenAuth is reproduced as pure Lua module, minus the backdoors and the actual "auth" part.

## Notable changes from original OpenAura

- No backdoors
- No auth (the auth URL is dead since 2011 anyhow)
- Bare minimum work to make it run in modern Garry's Mod
- `fileio` is shimmed via `gmsv_file` (https://github.com/Meow/gmsv_file)
- `tmysql` is shimmed via `gmsv_mysqloo` (https://github.com/FredyH/MySQLOO)
- `sourcenet3` is shimmed via a pure-Lua replacement that reproduces some of its behavior
- `gm_auth` is shimmed by a pure-Lua replacement that implements its functions

## Docker

The "docker" folder holds a Docker Compose setup that runs a Garry's Mod dedicated server with OpenAura and a MariaDB database for it. See [docker/README.md](docker/README.md).

## License

Since the original was released [here](https://github.com/kurozael/project-archive) under MIT, this project is also released under MIT.

Any original code by its original author is subject to the copyright notice in LICENSE_ORIGINAL

Any shims, reverse-engineering work, and compatibility layers are subject to the copyright notice in LICENSE
