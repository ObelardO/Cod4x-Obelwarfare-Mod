#include common_scripts\utility;
#include maps\mp\gametypes\_hud_util;
#include openwarfare\_eventmanager;
#include openwarfare\_utils;

init()
{
	level.scr_prestige_enable = getdvarx( "scr_prestige_enable", "int", 1, 0, 1 );

	level thread addNewEvent( "onPlayerConnected", ::onPlayerConnected );

	if ( !level.scr_prestige_enable || ( !level.rankedMatch && level.scr_server_rank_type != 2 ) )
		return;

	level.scr_prestige_fast_reset = getdvarx( "scr_prestige_fast_reset", "int", 0, 0, 1 );
	level.scr_prestige_resume_mode = getdvarx( "scr_prestige_resume_mode", "int", 1, 0, 1 );

	precacheString( &"PRESTIGE_KILLFEED" );
	precacheString( &"PRESTIGE_RESUME" );

	initPrestigeLevelData();
}

initPrestigeLevelData()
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

	level.prestige = spawnStruct();
	level.prestige.statSetsTotal = processPrestigeResetData( false, "mp/prestigeResetTable.csv" );
	level.prestige.pending = [];
	level.prestige.isUnlockingInProgress = false;
	level.prestige.unlockingPlayer = undefined;
}

onPlayerConnected()
{
	// level.prestige is created only when init kept prestige on. The client dvar survives disconnect.
	if ( !isDefined( level.prestige ) )
	{
		self setClientDvar( "ui_prestige_lock", "1" );
		return;
	}

	self initPrestigePlayerData();
	self setClientDvars( "ui_prestige_fast", level.scr_prestige_fast_reset, "ui_prestige_lock", self getPrestigeClientLock(), "ui_prestige_unlock_resumed", "0" );

	self thread addNewEvent( "onMenuResponse", ::onPrestigeMenuResponse );
	self thread addNewEvent( "onPlayerSpawned", ::onPlayerSpawned );

	if ( level.scr_prestige_resume_mode && !level.scr_prestige_fast_reset )
		self thread resumePrestigeUnlock();
}

onPlayerSpawned()
{
	guid = self getGuid();

	if ( !isDefined( guid ) || guid == "" )
		return;

	if ( !isDefined( level.prestige.pending[guid] ) )
		return;

	prestigeId = level.prestige.pending[guid];
	level.prestige.pending[guid] = undefined;
	self notifyPrestigeUnlockedToPlayer( prestigeId );
}

initPrestigePlayerData()
{
	self.prestige = spawnStruct();
	self.prestige.isResuming = false;
	self.prestige.statSetsChunks = 0;
	self.prestige.statSetsCurrent = 0;
	self.prestige.statSetsPercent = 0;
}

onPrestigeMenuResponse( menu, response )
{
	if ( response == "challenges_back" )
	{
		if ( self.prestige.isResuming )
		{
			self openMenu( "menu_challenges" );
			self openMenu( "popup_prestige" );
			self thread restorePrestigeResumeProgress();
			return;
		}

		self closeMenu();
		self closeInGameMenu();

		if ( isDefined( self.pers["team"] ) && ( self.pers["team"] == "allies" || self.pers["team"] == "axis" ) )
			self openMenu( game["menu_class"] );
		return;
	}

	if ( response != "prestige_enter" )
		return;

	if ( self unlockPrestige() )
		return;

	self closeMenu();
	self closeInGameMenu();
	self setClientDvar( "ui_prestige_lock", self getPrestigeClientLock() );
}

pacePrestigeResetData()
{
	self.prestige.statSetsChunks++;

	// setStat and setClientDvar each send a reliable command when the value
	// changes. More than 128 unacknowledged commands drops the client.
	if ( self.prestige.statSetsChunks < 8 )
		return;

	self.prestige.statSetsChunks = 0;
	wait 0.05;
}

informPrestigeResetProgress()
{
	progress = 0;

	progress = int( ( self.prestige.statSetsCurrent * 100 ) / level.prestige.statSetsTotal );
	if ( progress > 100 )
		progress = 100;
	if ( progress == self.prestige.statSetsPercent )
		return;

	self.prestige.statSetsPercent = progress;
	self setClientDvar( "ui_prestige_pct", progress );
	self pacePrestigeResetData();
}

processPrestigeResetData( writeStats, tablePath )
{
	row = 0;
	total = 1;
	statId = 0;
	
	statRangeMinRaw = "";
	statRangeMaxRaw = "";

	statRangeMin = 0;
	statRangeMax = 0;
	statValue = 0;

	for ( ;; )
	{
		statRangeMinRaw = tableLookup( tablePath, 0, row, 1 );
		if ( !isDefined( statRangeMinRaw ) || statRangeMinRaw == "" )
			break;

		statRangeMaxRaw = tableLookup( tablePath, 0, row, 2 );
		statRangeMin = int( statRangeMinRaw );
		statValue = int( tableLookup( tablePath, 0, row, 3 ) );
		
		if ( !isDefined( statRangeMaxRaw ) || statRangeMaxRaw == "" )
			statRangeMax = statRangeMin;
		else
			statRangeMax = int( statRangeMaxRaw );

		if ( writeStats )
		{
			for ( statId = statRangeMin; statId <= statRangeMax; statId++ )
				self setPrestigeResetData( statId, statValue );
		}

		total += statRangeMax - statRangeMin + 1;
		row++;
	}

	assertex( row > 0, tablePath + " has no rows" );
	return total;
}

setPrestigeResetData( statId, value )
{
	self setStat( statId, value );
	self.prestige.statSetsCurrent++;
	
	self pacePrestigeResetData();
	self informPrestigeResetProgress();
}

beginPrestigeUnlock()
{
	level.prestige.isUnlockingInProgress = true;
	level.prestige.unlockingPlayer = self;
	self thread clearPrestigeUnlockOnDisconnect();
	setPrestigeClientLock( "1" );
	self.prestige.statSetsChunks = 0;
	self.prestige.statSetsCurrent = 0;
	self.prestige.statSetsPercent = 0;
	self setClientDvar( "ui_prestige_pct", "0" );
}

applyPrestigeIdentity( prestigeId )
{
	// Identity first. A drop during the later wipe keeps the new prestige and level 1.
	self setPrestigeResetData( 2326, prestigeId );
	self maps\mp\gametypes\_persistence::statSet( "minxp", maps\mp\gametypes\_rank::getRankInfoMinXp( 0 ) );
	self maps\mp\gametypes\_persistence::statSet( "maxxp", maps\mp\gametypes\_rank::getRankInfoMaxXp( 0 ) );

	self.pers["prestige"] = prestigeId;
	self.pers["rankxp"] = 0;
	self.pers["rank"] = 0;
	self.cur_rankNum = 0;

	if ( level.gametype != "gg" )
		self setRank( 0, prestigeId );
}

runPrestigeWipe()
{
	self processPrestigeResetData( true, "mp/prestigeResetTable.csv" );
	self notifyPrestigeUnlockedToPlayers( self.pers["prestige"] );

	self.prestige.statSetsPercent = 100;
	self setClientDvar( "ui_prestige_pct", "100" );
	wait 0.75;
}

unlockPrestige()
{
	self endon( "disconnect" );

	if ( isDefined( level.intermission ) && level.intermission )
		return false;

	if ( !isDefined( self.pers["prestige"] ) || self.pers["prestige"] >= level.maxPrestige )
		return false;

	if ( !isDefined( self.pers["rank"] ) || self.pers["rank"] != level.maxRank )
		return false;

	if ( level.prestige.isUnlockingInProgress )
		return ( isDefined( level.prestige.unlockingPlayer ) && level.prestige.unlockingPlayer == self );

	self beginPrestigeUnlock();
	prestigeId = self.pers["prestige"] + 1;

	if ( level.scr_prestige_fast_reset )
	{
		self applyPrestigeIdentity( prestigeId );
		self processPrestigeResetData( true, "mp/prestigeResetFastTable.csv" );
		self notifyPrestigeUnlockedToPlayers( prestigeId );

		self.prestige.statSetsPercent = 100;
		self setClientDvar( "ui_prestige_pct", "100" );

		guid = self getGuid();
		if ( isDefined( guid ) && guid != "" )
			level.prestige.pending[guid] = prestigeId;

		self closeMenu();
		self closeInGameMenu();

		// The cfg uploads on reconnect. These writes must reach the client first.
		wait 1;

		self ExecClientCommand( "exec mp/prestigeReset.cfg" );
		self releasePrestigeUnlock();
		return true;
	}

	// 2327 holds the new prestige id until the slow wipe finishes. Fast reset never writes it.
	if ( level.scr_prestige_resume_mode )
		self setStat( 2327, prestigeId );

	self applyPrestigeIdentity( prestigeId );
	self runPrestigeWipe();

	if ( level.scr_prestige_resume_mode )
		self setStat( 2327, 0 );

	self releasePrestigeUnlock();
	self closeMenu();
	self closeInGameMenu();

	// The promotion banner hides while a menu is open.
	wait 0.2;
	self notifyPrestigeUnlockedToPlayer( prestigeId );
	return true;
}

resumePrestigeUnlock()
{
	self endon( "disconnect" );

	prestigeId = self getStat( 2327 );
	if ( prestigeId < 1 || prestigeId > level.maxPrestige )
		return;

	self iprintlnbold( &"PRESTIGE_RESUME" );

	while ( level.prestige.isUnlockingInProgress )
		wait 0.05;

	self beginPrestigeUnlock();
	// The progress popup swallows input. Other players still see the lock.
	self setClientDvar( "ui_prestige_lock", "0" );
	self closeMenu();
	self closeInGameMenu();
	self.prestige.isResuming = true;
	self setClientDvars( "ui_prestige_unlock_resumed", "1", "ui_prestige_pct", "0" );
	self openMenu( "menu_challenges" );
	self openMenu( "popup_prestige" );
	// Let the popup open and clear the bar before the wipe writes progress.
	wait 0.05;

	self applyPrestigeIdentity( prestigeId );
	self runPrestigeWipe();

	self setStat( 2327, 0 );
	self.prestige.isResuming = false;
	self setClientDvar( "ui_prestige_unlock_resumed", "0" );
	self releasePrestigeUnlock();
	self closeMenu();
	self closeInGameMenu();

	if ( isDefined( self.pers["team"] ) && ( self.pers["team"] == "allies" || self.pers["team"] == "axis" ) )
		self openMenu( game["menu_class"] );
	else
		self openMenu( game["menu_team"] );
}

restorePrestigeResumeProgress()
{
	self endon( "disconnect" );

	// Menu onOpen clears the bar. Put the current percent back once that has run.
	wait 0.05;
	if ( !self.prestige.isResuming )
		return;

	self setClientDvar( "ui_prestige_pct", self.prestige.statSetsPercent );
}

notifyPrestigeUnlockedToPlayer( prestigeId )
{
	notifyData = spawnStruct();
	notifyData.titleText = &"RANK_PROMOTED";
	notifyData.notifyText = getPrestigeTitle( prestigeId );
	notifyData.iconName = maps\mp\gametypes\_rank::getRankInfoIcon( 0, prestigeId );
	notifyData.sound = "mp_level_up";
	notifyData.duration = 4.0;

	self thread maps\mp\gametypes\_hud_message::notifyMessage( notifyData );
}

notifyPrestigeUnlockedToPlayers( prestigeId )
{
	iprintln( &"PRESTIGE_KILLFEED", self, getPrestigeTitle( prestigeId ) );
}

getPrestigeTitle( prestigeId )
{
	return tableLookupIString( "mp/prestigeNameTable.csv", 0, prestigeId, 1 );
}

getPrestigeClientLock()
{
	if ( level.prestige.isUnlockingInProgress )
		return "1";

	return "0";
}

setPrestigeClientLock( locked )
{
	for ( i = 0; i < level.players.size; i++ )
	{
		if ( isDefined( level.players[i] ) )
			level.players[i] setClientDvar( "ui_prestige_lock", locked );
	}
}

clearPrestigeUnlockOnDisconnect()
{
	self endon( "prestige_unlock_finished" );

	self waittill( "disconnect" );

	if ( !isDefined( level.prestige ) )
		return;

	level.prestige.isUnlockingInProgress = false;
	level.prestige.unlockingPlayer = undefined;
	setPrestigeClientLock( "0" );
}

releasePrestigeUnlock()
{
	self notify( "prestige_unlock_finished" );
	level.prestige.isUnlockingInProgress = false;
	level.prestige.unlockingPlayer = undefined;
	setPrestigeClientLock( "0" );
}