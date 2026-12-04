/*
	gm_relative (shipped as gm_openaura_four.dll)

	Reconstructed from the binary (UPX-packed, MSVC 2008 / VC90, built
	2010-10-10, PDB: C:\Programming\gm_relative\gm_relative\Release\gm_relative.pdb).

	Written against the GMod 10-12 module base (GMLuaModule.h: ILuaInterface,
	ILuaObject, ILuaModuleManager, GMOD_MODULE). The vtable slots below are
	what the binary actually calls (see ../README.md).

	Lua API:
		relative.Get() -> string
			The absolute path of the "garrysmod\" folder, worked out from the
			path of the running executable (hl2.exe / srcds.exe), e.g.
			"C:\srcds\orangebox\garrysmod\". It always ends in a backslash.
*/

#include <windows.h>
#include <string>
#include "GMLuaModule.h"

GMOD_MODULE( Init, Shutdown );

ILuaInterface* g_Lua = NULL;

LUA_FUNCTION( Get )
{
	char buffer[512];
	GetModuleFileNameA( NULL, buffer, sizeof(buffer) );

	std::string path = buffer;
	path = path.substr( 0, path.rfind( "\\" ) + 1 ) + "garrysmod\\";

	g_Lua->Push( path.c_str() );
	return 1;
}

int Init( lua_State* L )
{
	g_Lua = Lua();

	g_Lua->NewGlobalTable( "relative" );

	ILuaObject* relative = g_Lua->GetGlobal( "relative" );
		relative->SetMember( "Get", Get );
	relative->UnReference();

	return 0;
}

int Shutdown( lua_State* L )
{
	return 0;
}
