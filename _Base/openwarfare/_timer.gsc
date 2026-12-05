//******************************************************************************
//  _____                  _    _             __
// |  _  |                | |  | |           / _|
// | | | |_ __   ___ _ __ | |  | | __ _ _ __| |_ __ _ _ __ ___
// | | | | '_ \ / _ \ '_ \| |/\| |/ _` | '__|  _/ _` | '__/ _ \
// \ \_/ / |_) |  __/ | | \  /\  / (_| | |  | || (_| | | |  __/
//  \___/| .__/ \___|_| |_|\/  \/ \__,_|_|  |_| \__,_|_|  \___|
//       | |               We don't make the game you play.
//       |_|                 We make the game you play BETTER.
//
//            Website: http://openwarfaremod.com/
//******************************************************************************

#include maps\mp\_utility;
#include maps\mp\gametypes\_hud_util;
#include openwarfare\_utils;

init()
{
	// Wait for the game to start
	level waittill("prematch_over");
	
	// Init some variables we'll be using
	level.timerStart = gettime();
	level.timerDiscard = 0;
	
	// Start the thread to monitor timeouts
	level thread monitorTimeOuts();	
}


monitorTimeOuts()
{
	level endon("game_ended");

	// Snapshot real time so a timeout discards the actual elapsed milliseconds.
	// wait(0.05) is only "at least one frame", so a fixed +50 lets the clock drift.
	lastTime = gettime();

	for (;;)
	{
		wait (0.05);

		now = gettime();
		if ( level.inTimeoutPeriod )
			level.timerDiscard += ( now - lastTime );

		lastTime = now;
	}
}

getTimePassed()
{
	if ( level.inReadyUpPeriod ) {
		return gettime();
	} else if ( !isDefined( level.timerStart ) ) {
		return 0;
	} else {
		return ( gettime() - level.timerStart - level.timerDiscard );	
	}
}