# OpenAura binary modules: reconstructed source

These are reconstructions of the Windows binary modules in
`../garrysmod/lua/includes/modules/`, rebuilt from the binaries in 2026 for
preservation. They were recovered by hand from disassembly (unpack, then
Capstone, then rewrite in the style of the GMod 12 module base). They are
not the original source files. The behaviour and control flow should match;
names of locals and helpers are guesses.

| Shipped as | Real name | Author | What it is | Source here |
|---|---|---|---|---|
| `gm_openaura_core.dll` | `gm_auth.dll` ("openAuth") | kurozael | DRM loader; also holds parts of the gamemode as obfuscated Lua | `gm_auth/` |
| `gm_openaura_one.dll` | `gm_fileio.dll` | kurozael | Raw file read/write/delete/mkdir outside `data/` | `gm_fileio/`; replaced by `../garrysmod/lua/includes/modules/openaura_one.lua` on gmsv_file |
| `gm_openaura_two.dll` | *(not in the archive)* | | almost certainly a renamed `gm_tmysql` (the gamemode calls `tmysql.initialize/query/escape`) | replaced by `../garrysmod/lua/includes/modules/openaura_two.lua`, a `tmysql`-compatible layer on mysqloo |
| `gm_openaura_three.dll` | `gm_sourcenet3.dll` | Chris (third party) | stock build of gm_sourcenet3 (PDB `c:\Users\Chris\Documents\SVN\gm_sourcenet3\...`) | not reconstructed, not ours to relicense; replaced by `../garrysmod/lua/includes/modules/openaura_three.lua` (`CNetChan(i):Shutdown` only) |
| `gm_openaura_four.dll` | `gm_relative.dll` | kurozael | Returns the absolute path of the `garrysmod\` folder | `gm_relative/`; replaced by `../garrysmod/lua/includes/modules/openaura_four.lua` (empty prefix) |

All of them are 32-bit, built with MSVC 2008 (VC90 CRT). `one`, `three` and
`four` are plain UPX. `core` is UPX with the `UPX0` section renamed to `APX0`
so that `upx -d` refuses it. Rename the section back and it unpacks normally.

The `.cpp` files include `GMLuaModule.h` from Garry's old (GMod 10-12)
module base, which isn't included here. They have not been compiled.

---

## gm_relative: `relative.Get()`

Returns `<dir of hl2.exe/srcds.exe>\garrysmod\` (with a trailing backslash).
OpenAura only uses it in `openAura:SetupFullDirectory()` (`sh_core.lua`)
to build absolute paths for `fileio`.

**GMod 13:** not needed. Use paths relative to `data/` with the `file`
library (or the `"GAME"`/`"MOD"` search paths for reading).

## gm_fileio: `fileio.Write/Read/Delete/MakeDirectory`

| Function | Behaviour |
|---|---|
| `fileio.Write(path, str)` | `std::ofstream` (truncate, text mode); returns `true`, or `false` if the file couldn't be opened |
| `fileio.Read(path)` | reads line by line and returns the text with **every** line ending in `\n` (so there is always a trailing newline and CRLF becomes LF); `false` if the file couldn't be opened |
| `fileio.Delete(path)` | `remove(path)`. **Bug:** returns `true` when the delete *failed* and `false` when it succeeded |
| `fileio.MakeDirectory(path)` | `CreateDirectoryA` (one level only); returns success |

OpenAura uses it for `settings/openaura/**/*.aura` (glon-encoded save data),
plus one write to `lua/autorun/client/openaura.lua` (the unloaded plugin list, `sh_auto.lua:33`).

**GMod 13:** `gmsv_file`, or plain `file.Write/Read/Delete/CreateDir` under `data/`.

## gm_sourcenet3

OpenAura only uses it in `playerMeta:Kick` (`sv_auto.lua`, around line 3429), via
`CNetChan(self:EntIndex()):Shutdown(reason)`, to show a custom kick message.
**GMod 13:** `Player:Kick(reason)` handles that natively.

---

## gm_auth / openAuth (`gm_openaura_core.dll`)

### What `require("openaura_core")` did

Every schema's `init.lua` starts with `require("openaura_core")`. On load the module:

1. Creates the global table `openAuth` and the global `ExitSystem()`, which calls
   C `exit(1)` and kills the server process instantly.
2. Adds `openAuth.EnableTick`, `openAuth.Initialize` and `openAuth.LoadDLC`.
3. **If `openAura` is nil**, which it always is when a schema loads it: it runs
   `openAura = GM`, `openAura.AuthVersion = 3`, `AddCSLuaFile("cl_init.lua")`,
   `DeriveGamemode("openAura")`. This step is what actually loads the
   framework. `openaura/gamemode/init.lua` refuses to run without it
   (`if (!openAura) then return MsgN("[OpenAuth] You need to require...")`).
4. Decodes and runs four embedded Lua payloads (in this order):
   * `payloads/whitelist.lua`: the DRM (see below).
   * `payloads/playerspawn.lua`: `openAura:PlayerSpawn`.
   * `payloads/hookcall.lua`: the server-side `hook.Call` override (plugin
     hook dispatch through `openAura.plugin:CallCachedHook`,
     `DoEntityTakeDamageHook`, ignoring invalid `PlayerDisconnected`, turning `~`
     into `"` in `PlayerSay`, passing `openAuth_loadDLC` through
     `Lua_Preprocess`), plus server-side `openAura:Think` (`CallTimerThink`).
   * `payloads/gamemode.lua`: `openAura:SaveData`, `PlayerCanUseCharacter`,
     `PlayerCanInteractCharacter`, `InitPostEntity` (which calls
     `openAuth.EnableTick()`), `PlayerInitialSpawn`, `PlayerDeathThink`,
     `openAura.player:ConvertDataString`.

| Lua function | Behaviour |
|---|---|
| `openAuth.EnableTick()` | `openAura.ShouldTick = true` (turns on the `ManageThinkChecks` part of `sv_auto.lua`'s Think) |
| `openAuth.Initialize()` | `openAura.config:Import("../gamemodes/openaura/mysql.cfg")`, `openAura.config:Import("../gamemodes/openaura/owner.cfg")`, `openAura.plugin:Call("OpenAuraCoreLoaded")`, then runs `payloads/initialize.lua` (`tmysql.initialize`, the time/date set-up, `OpenAuraConfigInitialized` for every config key, `sv_usermessage_maxsize 1024`, `OpenAuraInitialized`, `openAura:LoadBans()`) |
| `openAuth.LoadDLC(s)` | decodes `s` and `RunString`s it as chunk `openAuth_loadDLC`. It returns the decoy string `"MsgN('[openAuth] An attempt at reading the DLC was made.');"` |

### The "encryption"

See `gm_auth.cpp:Decode` and `tools/openauth_codec.py`. The first char is a
key digit, the rest goes through a digit substitution
(`0→| 1→8 2→5 3→1 4→6 5→7 6→9 7→4 8→3 9→2 -→0`), and the result is
`|`-separated decimal numbers, each one `byte + key`. The codec round-trips
all five payloads byte-for-byte against the DLL.

### Lua inside the gamemode that also went through `LoadDLC`

The gamemode's own Lua has eight more `openAuth.LoadDLC("…")` calls. They are
decoded into `decoded_lua_dlc/`:

| File | Contents |
|---|---|
| `sh_core_line1181.lua` | `openAura:DistributeGeneratorCash()` |
| `sv_auto_line3004.lua` | `GetSerialKey`, `GetLicenseHolder`, `GetShouldTick`, `IsAuthed`/`SetAuthed`, `SetCustomerData`/`GetCustomerData` |
| `sv_auto_line3005.lua` | **DRM:** forces the game description to `"[OA-?] <schema>"`, calls `ExitSystem` every 60 s if not authed, and hangs the server (`while true do end`) if `openAura.SystemEnforced` isn't set |
| `sv_auto_line3006.lua` | `openAura:SetupPlayerVisibility` (also drives the per-player think hook) |
| `sv_auto_line3007.lua` | ~18 KB: every client→server datastream handler (`CreateCharacter`, `InteractCharacter`, `Door`, `EntityMenuOption`, `UnequipItem`, `RecogniseOption`, `GetTargetRecognises`, the `Quiz*` handlers, `LocalPlayerCreated`, `DataStreamInfoSent`, `GetQuizStatus`) |
| `sv_auto_line3844.lua` | ⚠️ **Backdoor**: `aura_netmsg` concommand that runs arbitrary Lua or console commands for `STEAM_0:1:8387555`. Leave it out of any port. |
| `sv_auto_line3845.lua` | `openAura:PlayerAuthed` (ban list check) |
| `sv_auto_line3846.lua` | `openAura:Initialize()` → `openAuth.Initialize()` |

### The DRM (`payloads/whitelist.lua`) and what the server supplied

* Reads `gamemodes/<schema>/serial.cfg`, then calls
  `http://openauth3.kurozael.com/getstatus.php`, falling back to
  `ideal-hosting.biz`, then `openauth.php?serial=…&schema=…&address=…&authkey=<os.time()>`.
* The JSON reply's `dlc` field went into `openAuth.LoadDLC` and was expected
  to set `openAuth.authKey` to the same `authKey`. If `data` held
  `schema/serial/userID/name`, it then fetched `customer.php` and ran that
  through `LoadDLC` too. That one had to set `openAuth.keyLoaded = true` and
  make `openAura:IsAuthed()` true (`openAura:SetAuthed(true)`), and
  presumably also set `openAura.SystemEnforced = true`, since nothing local does.
  If it failed, `blacklist.php` was fetched and run instead.
* On success: `openAura.LicenseHolder = name`, adds `uid:<userID>` to
  `sv_tags`, calls `plugin:Call("OpenAuthInitialized", true)`, and sets `whitelisted = true`.
* Kill switches if not whitelisted: `timer.Simple` for every second from 30 s to 60 s,
  a `Think` hook after 30 s, and `openAura:ManageThinkChecks()` (60 s after
  `EnableTick`). Each one calls `Dewhitelist()`, which creates infinite-loop
  timers and then `ExitSystem()`.

The server responses (`dlc`, `customer.php`, `blacklist.php`) are gone, so
whatever else they defined is lost. Nothing in the local Lua appears to depend on them
beyond the flags above.

### Checklist for a DRM-free Lua replacement of `openaura_core`

* `openAura = GM; openAura.AuthVersion = 3; AddCSLuaFile("cl_init.lua"); DeriveGamemode("openaura")`
  at the top of each schema's `init.lua`, instead of `require("openaura_core")`.
* An `openAuth` table with `EnableTick`, `Initialize` (as in the table above) and
  `LoadDLC = function(s) RunString(decode(s)) end`. Better still, replace each
  `LoadDLC("…")` call in the gamemode with its decoded Lua.
* Include `payloads/playerspawn.lua`, `hookcall.lua` and `gamemode.lua`.
  Leave out `whitelist.lua`, the `sv_auto_line3005` DRM timers and the
  `sv_auto_line3844` backdoor.
* Set `openAura:SetAuthed(true)`, `openAura.SystemEnforced = true`, and give
  `openAura:ManageThinkChecks()` an empty body (`sv_auto.lua` calls it).
  Set `openAura.LicenseHolder` to whatever you like.
* `ExitSystem` is only used by the DRM, so it can be dropped.

---

## Appendix: vtable slots used by these binaries (GMod 12 module base)

Read from the call sites, with each slot's meaning inferred from its arguments and what the call does.

`ILuaInterface`: `0x10` GetLuaState · `0x18` GetGlobal(name) → ILuaObject* ·
`0x24` GetString(i) · `0x50` Push(bool) · `0x58` Push(const char*) ·
`0x5c` Push(ILuaObject*) · `0x64` SetGlobal(name, CLuaFunction) ·
`0x74` SetGlobal(name, ILuaObject*) · `0x94` Call(args, returns) ·
`0xb8` NewGlobalTable(name) · `0xd0` CheckType(i, type) ·
`0xec` GetModuleManager · `0x110` RunString(file, path, code, run, showErrors)

`ILuaObject`: `0x08` UnReference · `0x3c` SetMember(name, CLuaFunction) ·
`0x44` SetMember(name, bool) · `0x48` SetMember(name, float) ·
`0x78` GetMember(name) · `0x84` Push · `0x88` isNil

`ILuaModuleManager`: `0x00` GetLuaInterface(lua_State*)
