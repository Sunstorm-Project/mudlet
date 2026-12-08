// Solaris 7 TLuaInterpreter media stub.  Upstream implements MSP/GMCP
// media playback via QtMultimedia, which we don't ship.  All entry points
// below return `false` to Lua callers so mudlet scripts detect missing
// sound support gracefully.  When the SDL_mixer port of TMedia lands,
// replace this file with the real bindings.
#include "TLuaInterpreter.h"

static int mudlet_media_stub_return_false(lua_State* L)
{
    lua_pushboolean(L, 0);
    return 1;
}

int TLuaInterpreter::loadMediaFileAsOrderedArguments(lua_State* L, const char*) { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::loadMediaFileAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::loadMusicFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::loadSoundFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::loadVideoFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playMusicFileAsOrderedArguments(lua_State* L, const char*){ return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playMusicFileAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playMusicFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playSoundFileAsOrderedArguments(lua_State* L, const char*){ return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playSoundFileAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playSoundFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playVideoFile(lua_State* L)                               { return mudlet_media_stub_return_false(L); }
int TLuaInterpreter::playVideoFileAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_return_false(L); }

// The "getPlaying*" and "getPaused*" variants return empty Lua tables.
static int mudlet_media_stub_empty_table(lua_State* L)
{
    lua_newtable(L);
    return 1;
}

int TLuaInterpreter::getPlayingMusic(lua_State* L)                                  { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingMusicAsOrderedArguments(lua_State* L, const char*)   { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingMusicAsTableArgument(lua_State* L, const char*)      { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingSounds(lua_State* L)                                 { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingSoundsAsOrderedArguments(lua_State* L, const char*)  { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingSoundsAsTableArgument(lua_State* L, const char*)     { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingVideos(lua_State* L)                                 { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPlayingVideosAsTableArgument(lua_State* L, const char*)     { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedMusic(lua_State* L)                                   { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedMusicAsTableArgument(lua_State* L, const char*)       { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedSounds(lua_State* L)                                  { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedSoundsAsTableArgument(lua_State* L, const char*)      { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedVideos(lua_State* L)                                  { return mudlet_media_stub_empty_table(L); }
int TLuaInterpreter::getPausedVideosAsTableArgument(lua_State* L, const char*)      { return mudlet_media_stub_empty_table(L); }

// The "stop*" / "pause*" / "purge*" / "receiveMSP" variants return 0 to Lua.
static int mudlet_media_stub_noop(lua_State*) { return 0; }

int TLuaInterpreter::stopMusic(lua_State* L)                                 { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopMusicAsOrderedArguments(lua_State* L, const char*)  { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopMusicAsTableArgument(lua_State* L, const char*)     { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopSounds(lua_State* L)                                { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopSoundsAsOrderedArguments(lua_State* L, const char*) { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopSoundsAsTableArgument(lua_State* L, const char*)    { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopVideos(lua_State* L)                                { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::stopVideosAsTableArgument(lua_State* L, const char*)    { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseMusic(lua_State* L)                                { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseMusicAsTableArgument(lua_State* L, const char*)    { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseSounds(lua_State* L)                               { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseSoundsAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseVideos(lua_State* L)                               { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::pauseVideosAsTableArgument(lua_State* L, const char*)   { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::purgeMediaCache(lua_State* L)                           { return mudlet_media_stub_noop(L); }
int TLuaInterpreter::receiveMSP(lua_State* L)                                { return mudlet_media_stub_noop(L); }
