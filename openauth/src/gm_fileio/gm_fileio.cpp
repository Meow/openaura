/*
	gm_fileio (shipped as gm_openaura_one.dll)

	Reconstructed from the binary (UPX-packed, MSVC 2008 / VC90,
	PDB: C:\Programming\gm_fileio\gm_fileio\Release\gm_fileio.pdb).

	Written against the GMod 10-12 module base (GMLuaModule.h). See
	../README.md for the vtable slots the binary uses.

	Lua API (all paths are handed straight to the C runtime, so they are
	relative to the process working directory, normally the folder that
	holds hl2.exe/srcds.exe; OpenAura builds absolute paths with
	relative.Get()):

		fileio.Write(path, contents) -> bool      (false if the file could not be opened)
		fileio.Read(path)            -> string | false
		fileio.Delete(path)          -> bool      (NOTE: inverted, see below)
		fileio.MakeDirectory(path)   -> bool      (single level, like CreateDirectoryA)
*/

#include <windows.h>
#include <stdio.h>
#include <share.h>
#include <string>
#include <fstream>
#include <sstream>
#include "GMLuaModule.h"

GMOD_MODULE( Init, Shutdown );

ILuaInterface* g_Lua = NULL;

LUA_FUNCTION( Write )
{
	const char* path = g_Lua->GetString( 1 );
	const char* contents = g_Lua->GetString( 2 );

	std::ofstream file( path, std::ios::out, _SH_DENYNO );

	if ( file.is_open() )
	{
		file << contents;
		file.close();

		g_Lua->Push( true );
	}
	else
	{
		g_Lua->Push( false );
	}

	return 1;
}

LUA_FUNCTION( Read )
{
	std::ifstream file( g_Lua->GetString( 1 ), std::ios::in, _SH_DENYNO );

	if ( file.is_open() )
	{
		std::string line;
		std::ostringstream stream( std::ios::out );

		// Every line (including the last one) gets a trailing newline, so the
		// returned string always ends in "\n" and CRLF files come back as LF.
		while ( !file.eof() )
		{
			std::getline( file, line );
			stream << line << std::endl;
		}

		g_Lua->Push( stream.str().c_str() );
		file.close();
	}
	else
	{
		g_Lua->Push( false );
	}

	return 1;
}

LUA_FUNCTION( Delete )
{
	// Faithful to the binary: remove() returns 0 on success, and the
	// original pushes that result as a bool, so this returns false when the
	// file WAS deleted and true when it was NOT. OpenAura never checks the
	// return value, so the bug was harmless.
	if ( remove( g_Lua->GetString( 1 ) ) )
		g_Lua->Push( true );
	else
		g_Lua->Push( false );

	return 1;
}

LUA_FUNCTION( MakeDirectory )
{
	if ( CreateDirectoryA( g_Lua->GetString( 1 ), NULL ) )
		g_Lua->Push( true );
	else
		g_Lua->Push( false );

	return 1;
}

int Init( lua_State* L )
{
	g_Lua = Lua();

	g_Lua->NewGlobalTable( "fileio" );

	ILuaObject* fileio = g_Lua->GetGlobal( "fileio" );
		fileio->SetMember( "Write", Write );
		fileio->SetMember( "Read", Read );
		fileio->SetMember( "Delete", Delete );
		fileio->SetMember( "MakeDirectory", MakeDirectory );
	fileio->UnReference();

	return 0;
}

int Shutdown( lua_State* L )
{
	return 0;
}
