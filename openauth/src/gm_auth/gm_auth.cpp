/*
	gm_auth / "openAuth" (shipped as gm_openaura_core.dll)

	Reconstructed from the binary (MSVC 2008 / VC90, built 2011-01-24). The
	DLL was UPX-packed with the "UPX0" section renamed to "APX0" so that
	`upx -d` refused it; renaming the section back is enough to unpack it.

	Written against the GMod 10-12 module base (GMLuaModule.h). See
	../README.md for the vtable slots the binary uses.

	The Lua that actually does the work is stored in the DLL as obfuscated
	number strings (see Decode below and ../tools/openauth_codec.py). The
	encoded strings are in payloads.h (copied verbatim from the binary) and
	the decoded Lua is in payloads/*.lua.

	Schemas load it first thing in their init.lua with require("openaura_core").

	Lua API it creates:
		ExitSystem()              global; calls exit(1) and kills the server process
		openAuth.EnableTick()     sets openAura.ShouldTick = true
		openAuth.Initialize()     server start-up (config import, MySQL, time/date ...)
		openAuth.LoadDLC(encoded) decodes and runs an obfuscated Lua string; it
		                          returns a decoy MsgN(...) string
*/

#include <stdlib.h>
#include <string>
#include <vector>
#include "GMLuaModule.h"
#include "payloads.h"

GMOD_MODULE( Init, Shutdown );

ILuaInterface* g_Lua = NULL;

#define AUTH_VERSION 3.0f

// Splits str on any character in delimiters. Empty fields are dropped.
static void Explode( std::vector<std::string>& output, std::string str, std::string delimiters )
{
	size_t found = str.find_first_of( delimiters );

	while ( found != std::string::npos )
	{
		if ( (int)found > 0 )
			output.push_back( str.substr( 0, found ) );

		str = str.substr( found + 1 );
		found = str.find_first_of( delimiters );
	}

	if ( str.length() > 0 )
		output.push_back( str );
}

/*
	The "encryption":
	  1. The first character is a digit that serves as the key.
	  2. Every other character goes through a fixed digit substitution:
	       0->|  1->8  2->5  3->1  4->6  5->7  6->9  7->4  8->3  9->2  -->0
	  3. The result is a '|'-separated list of decimal numbers. Each one,
	     minus the key, is one byte of Lua source.
	The result goes to RunString under the chunk name "openAuth_loadDLC".
	A 'print' path that echoes the plain text exists but is never enabled.
*/
static void Decode( std::string encoded, bool print )
{
	std::string source = "";

	// The original copies the first character into a single local char and
	// calls atoi() on its address (it reads past the char until it hits a
	// non-digit). In practice the key is a single digit.
	char keyChar = encoded[0];
	int key = atoi( &keyChar );

	encoded.erase( encoded.begin() );

	for ( unsigned int i = 0; i < encoded.length(); i++ )
	{
		switch ( encoded[i] )
		{
			case '0': encoded[i] = '|'; break;
			case '1': encoded[i] = '8'; break;
			case '2': encoded[i] = '5'; break;
			case '3': encoded[i] = '1'; break;
			case '4': encoded[i] = '6'; break;
			case '5': encoded[i] = '7'; break;
			case '6': encoded[i] = '9'; break;
			case '7': encoded[i] = '4'; break;
			case '8': encoded[i] = '3'; break;
			case '9': encoded[i] = '2'; break;
			case '-': encoded[i] = '0'; break;
		}
	}

	std::vector<std::string> bytes;
	Explode( bytes, encoded, "|" );

	for ( unsigned int i = 0; i < bytes.size(); i++ )
		source += (char)( atoi( bytes[i].c_str() ) - key );

	if ( print )
	{
		std::string printCode = "print([[" + source + "]]);";
		g_Lua->RunString( "openAuth_printDLC", "", printCode.c_str(), true, false );
	}

	g_Lua->RunString( "openAuth_loadDLC", "", source.c_str(), true, false );
}

// ExitSystem(): terminate the whole server process.
LUA_FUNCTION( ExitSystem )
{
	exit( 1 );
}

// openAuth.LoadDLC(encoded)
LUA_FUNCTION( LoadDLC )
{
	g_Lua->CheckType( 1, GLua::TYPE_STRING );

	Decode( g_Lua->GetString( 1 ), false );

	// Decoy for anyone who calls it hoping to get the plain text back.
	g_Lua->Push( "MsgN('[openAuth] An attempt at reading the DLC was made.');" );
	return 1;
}

// openAuth.EnableTick(): called from the (decoded) openAura:InitPostEntity.
LUA_FUNCTION( EnableTick )
{
	ILuaObject* openAura = g_Lua->GetGlobal( "openAura" );
		openAura->SetMember( "ShouldTick", true );
	openAura->UnReference();

	return 0;
}

// openAuth.Initialize(): called from the (encoded) openAura:Initialize hook in sv_auto.lua.
LUA_FUNCTION( Initialize )
{
	ILuaObject* openAura = g_Lua->GetGlobal( "openAura" );
	ILuaObject* plugin = openAura->GetMember( "plugin" );
	ILuaObject* config = openAura->GetMember( "config" );

	// openAura.config:Import("../gamemodes/openaura/mysql.cfg");
	ILuaObject* import = config->GetMember( "Import" );
		import->Push();
		g_Lua->Push( config );
		g_Lua->Push( "../gamemodes/openaura/mysql.cfg" );
		g_Lua->Call( 2, 0 );
	import->UnReference();

	// openAura.config:Import("../gamemodes/openaura/owner.cfg");
	import = config->GetMember( "Import" );
		import->Push();
		g_Lua->Push( config );
		g_Lua->Push( "../gamemodes/openaura/owner.cfg" );
		g_Lua->Call( 2, 0 );
	import->UnReference();

	// openAura.plugin:Call("OpenAuraCoreLoaded");
	ILuaObject* call = plugin->GetMember( "Call" );
		call->Push();
		g_Lua->Push( plugin );
		g_Lua->Push( "OpenAuraCoreLoaded" );
		g_Lua->Call( 2, 0 );
	call->UnReference();

	plugin->UnReference();
	config->UnReference();
	openAura->UnReference();

	// payloads/initialize.lua: tmysql.initialize, time/date setup,
	// OpenAuraConfigInitialized / OpenAuraInitialized, LoadBans.
	Decode( PAYLOAD_INITIALIZE, false );

	return 0;
}

int Init( lua_State* L )
{
	g_Lua = Lua();

	g_Lua->NewGlobalTable( "openAuth" );
	g_Lua->SetGlobal( "ExitSystem", ExitSystem );

	ILuaObject* openAuth = g_Lua->GetGlobal( "openAuth" );
	ILuaObject* gamemode = g_Lua->GetGlobal( "GM" );

	openAuth->SetMember( "EnableTick", EnableTick );
	openAuth->SetMember( "Initialize", Initialize );
	openAuth->SetMember( "LoadDLC", LoadDLC );

	// When a schema's init.lua requires us, openAura does not exist yet:
	// make the schema's GM table *be* openAura and pull in the framework.
	ILuaObject* openAura = g_Lua->GetGlobal( "openAura" );

	if ( openAura->isNil() )
	{
		ILuaObject* addCSLuaFile = g_Lua->GetGlobal( "AddCSLuaFile" );
		ILuaObject* deriveGamemode = g_Lua->GetGlobal( "DeriveGamemode" );

		// openAura = GM; openAura.AuthVersion = 3;
		g_Lua->SetGlobal( "openAura", gamemode );
		g_Lua->GetGlobal( "openAura" )->SetMember( "AuthVersion", AUTH_VERSION );

		// AddCSLuaFile("cl_init.lua");
		addCSLuaFile->Push();
		g_Lua->Push( "cl_init.lua" );
		g_Lua->Call( 1, 0 );

		// DeriveGamemode("openAura");  (loads openaura/gamemode/init.lua right away)
		deriveGamemode->Push();
		g_Lua->Push( "openAura" );
		g_Lua->Call( 1, 0 );

		addCSLuaFile->UnReference();
		deriveGamemode->UnReference();
	}

	// The original leaks the openAura object (and the temporary from the
	// second GetGlobal above); it never UnReferences them.

	Decode( PAYLOAD_WHITELIST, false );    // payloads/whitelist.lua (DRM + phone-home)
	Decode( PAYLOAD_PLAYERSPAWN, false );  // payloads/playerspawn.lua
	Decode( PAYLOAD_HOOKCALL, false );     // payloads/hookcall.lua
	Decode( PAYLOAD_GAMEMODE, false );     // payloads/gamemode.lua

	openAuth->UnReference();
	gamemode->UnReference();

	return 0;
}

int Shutdown( lua_State* L )
{
	return 0;
}
