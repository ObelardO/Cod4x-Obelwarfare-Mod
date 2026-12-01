#include common_scripts\utility;
#include maps\mp\gametypes\_hud_util;
#include openwarfare\_eventmanager;
#include openwarfare\_utils;

init()
{
	level.scr_prestige_enable = getdvarx( "scr_prestige_enable", "int", 1, 0, 1 );
	level.prestigeEnabled = level.scr_prestige_enable && ( level.rankedMatch || level.scr_server_rank_type == 2 );

	level thread addNewEvent( "onPlayerConnected", ::onPlayerConnected );

	if ( !level.prestigeEnabled )
		return;

	precacheString( &"PRESTIGE_KILLFEED" );
	precachePrestigeTitles();
}

precachePrestigeTitles()
{
	prestigeId = 1;

	for ( ;; )
	{
		prestigeTitle = tableLookupIString( "mp/prestigeNameTable.csv", 0, prestigeId, 1 );
		if ( !isDefined( prestigeTitle ) || prestigeTitle == &"" )
			break;

		precacheString( prestigeTitle );
		prestigeId++;
	}

	assertex( prestigeId > 1, "mp/prestigeNameTable.csv has no rows" );
}

onPlayerConnected()
{
	self setClientDvar( "ui_prestige_enable", level.scr_prestige_enable );

	if ( !level.prestigeEnabled )
		return;

	self thread addNewEvent( "onMenuResponse", ::onPrestigeMenuResponse );
	self thread addNewEvent( "onPlayerSpawned", ::onPlayerSpawned );

	self completeIngamePrestigeUnlock();
}

onPlayerSpawned()
{
	self endon( "disconnect" );

	if ( !isDefined( self.unlockedPrestigeId ) )
		return;

	self notifyPrestigeUnlocked();
	self notifyPrestigeUnlockedToPlayer();

	self.unlockedPrestigeId = undefined;
}

onPrestigeMenuResponse( menu, response )
{
	if ( response == "challenges_back" )
	{
		self closeMenu();
		self closeInGameMenu();
		self openPrestigeParentMenu();
		return;
	}

	if ( response == "prestige_enter" )
	{
		self startIngamePrestigeUnlock();
	}
}

startIngamePrestigeUnlock()
{
	if ( !isDefined( self.pers["prestige"] ) || self.pers["prestige"] >= level.maxPrestige )
	{
		return;
	}

	if ( !isDefined( self.pers["rank"] ) || self.pers["rank"] != level.maxRank )
	{
		return;
	}

	// Close the popup first. clientcmd cannot open while that menu is still up.
	self setStat( 262, self.pers["prestige"] + 1 );

	wait 0.05;
	self ExecClientCommand( "exec mp/prestigeUnlock.cfg" );
}

completeIngamePrestigeUnlock()
{
	// 262 is the prestige id the server stored. 0 means this connect has nothing to finish.
	prestigeId = self getStat( 262 );
	if ( prestigeId == 0 )
		return;

	if ( prestigeId > level.maxPrestige || prestigeId != self getStat( 2326 ) + 1 )
	{
		self setStat( 262, 0 );
		return;
	}

	self applyPrestigeRankStats( prestigeId );
	self applyPrestigeLoadoutStats();

	self setStat( 262, 0 );

	self.unlockedPrestigeId = prestigeId;
}


applyPrestigeRankStats( prestigeId )
{
	self setStat( 2326, prestigeId );
	self maps\mp\gametypes\_persistence::statSet( "minxp", maps\mp\gametypes\_rank::getRankInfoMinXp( 0 ) );
	self maps\mp\gametypes\_persistence::statSet( "maxxp", maps\mp\gametypes\_rank::getRankInfoMaxXp( 0 ) );

	self.pers["prestige"] = prestigeId;
	self.pers["rankxp"] = 0;
	self.pers["rank"] = 0;
	self.cur_rankNum = 0;

	if ( level.gametype != "gg" )
		self setRank( 0, prestigeId );
}

applyPrestigeLoadoutStats()
{
	self endon( "disconnect" );

	row = 0;
	writes = 0;
	statIdRaw = "";

	for ( ;; )
	{
		statIdRaw = tableLookup( "mp/prestigeStatsTable.csv", 0, row, 1 );
		if ( !isDefined( statIdRaw ) || statIdRaw == "" )
			break;

		self setStat( int( statIdRaw ), int( tableLookup( "mp/prestigeStatsTable.csv", 0, row, 2 ) ) );
		writes++;
		row++;

		// setStat sends a reliable command. More than 128 unacknowledged commands drops the client.
		if ( writes < 8 )
			continue;

		writes = 0;
		wait 0.05;
	}

	assertex( row > 0, "mp/prestigeStatsTable.csv has no rows" );
}

openPrestigeParentMenu()
{
	if ( isDefined( self.pers["team"] ) && ( self.pers["team"] == "allies" || self.pers["team"] == "axis" ) )
		self openMenu( game["menu_class"] );
	else
		self openMenu( game["menu_team"] );
}

notifyPrestigeUnlocked()
{
	iprintln( &"PRESTIGE_KILLFEED", self, getPrestigeTitle( self.unlockedPrestigeId ) );
}

notifyPrestigeUnlockedToPlayer()
{
	prestigeId = self.unlockedPrestigeId;

	notifyData = spawnStruct();
	notifyData.titleText = &"RANK_PROMOTED";
	notifyData.notifyText = getPrestigeTitle( prestigeId );
	notifyData.iconName = maps\mp\gametypes\_rank::getRankInfoIcon( 0, prestigeId );
	notifyData.sound = "mp_level_up";
	notifyData.duration = 4.0;

	self thread maps\mp\gametypes\_hud_message::notifyMessage( notifyData );
}

getPrestigeTitle( prestigeId )
{
	return tableLookupIString( "mp/prestigeNameTable.csv", 0, prestigeId, 1 );
}