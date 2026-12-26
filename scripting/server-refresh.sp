// a scheduled minute is over after this many seconds: one restart per minute, not one per second
#define SCHEDULE_COOLDOWN 61

// a server that has just started may still be in the minute that restarted it
#define SCHEDULE_UPTIME 90.0

ConVar
	cvRestartMessage,
	cvRestartMapMessage,
	cvEmptyRestart,
	cvEmptyRestartWait,
	cvEmptyRestartType,
	cvHourlyRestart,
	cvHourlyRestartWait,
	cvHourlyRestartTime,
	cvHourlyRestartType,
	cvHourlyRestartIgnorePlayers,
	cvDailyRestart,
	cvDailyRestartWait,
	cvDailyRestartTime,
	cvDailyRestartType,
	cvDailyRestartIgnorePlayers,
	cvWeeklyRestart,
	cvWeeklyRestartWait,
	cvWeeklyRestartDay,
	cvWeeklyRestartTime,
	cvWeeklyRestartType,
	cvWeeklyRestartIgnorePlayers;
	
int
	g_iEmptyRestart,
	g_iEmptyRestartWait,
	g_iEmptyRestartType,
	g_iHourlyRestart,
	g_iHourlyRestartWait,
	g_iHourlyRestartType,
	g_iHourlyRestartIgnorePlayers,
	g_iDailyRestart,
	g_iDailyRestartWait,
	g_iDailyRestartType,
	g_iDailyRestartIgnorePlayers,
	g_iWeeklyRestart,
	g_iWeeklyRestartWait,
	g_iWeeklyRestartType,
	g_iWeeklyRestartIgnorePlayers,
	g_iLastScheduledRestart;
	
char
	g_sHourlyRestartTime[32],
	g_sDailyRestartTime[32],
	g_sWeeklyRestartDay[32],
	g_sWeeklyRestartTime[32],
	g_sRestartMessage[128],
	g_sRestartMapMessage[128];
	
	
// runs when the plugin is started
public void OnPluginStart()
{
	// cvar initializations
	cvRestartMessage = CreateConVar("sm_restart_message", "The server will be restarting in {0} seconds.", "Change the message that appears before the server is restarted");
	cvRestartMessage.GetString(g_sRestartMessage, sizeof(g_sRestartMessage));
	
	cvRestartMapMessage = CreateConVar("sm_restart_map_message", "The map will be refresh in {0} seconds.", "Change the message that appears before the map is restarted");
	cvRestartMapMessage.GetString(g_sRestartMapMessage, sizeof(g_sRestartMapMessage));
	
	cvEmptyRestart = CreateConVar("sm_restart_empty", "1", "Enable restart when empty (0 = No, 1 = Yes, Default = 1)", _, true, 0.0, true, 1.0);
	g_iEmptyRestart = cvEmptyRestart.IntValue;
	
	cvEmptyRestartWait = CreateConVar("sm_restart_empty_wait", "30", "The amount of time to wait after a server is emptied before restarting in seconds (Default = 30)");
	g_iEmptyRestartWait = cvEmptyRestartWait.IntValue;
	
	cvEmptyRestartType = CreateConVar("sm_restart_empty_type", "0", "The type of restart when empty (0 = Map, 1 = Server, Default = 0)", _, true, 0.0, true, 1.0);
	g_iEmptyRestartType = cvEmptyRestartType.IntValue;
	
	cvHourlyRestart = CreateConVar("sm_restart_hourly", "1", "Enable hourly restart (0 = No, 1 = Yes, Default = 1)", _, true, 0.0, true, 1.0);
	g_iHourlyRestart = cvHourlyRestart.IntValue;
	
	cvHourlyRestartWait = CreateConVar("sm_restart_hourly_wait", "30", "The amount of time to wait after an hourly restart is here in seconds (Default = 30)");
	g_iHourlyRestartWait = cvHourlyRestartWait.IntValue;
	
	cvHourlyRestartTime = CreateConVar("sm_restart_hourly_time", "00", "At what minute should the restart happen in 2 digits (Minimum = 00, Maximum = 60, Default = 00)");
	cvHourlyRestartTime.GetString(g_sHourlyRestartTime, sizeof(g_sHourlyRestartTime));
	
	cvHourlyRestartType = CreateConVar("sm_restart_hourly_type", "0", "The type of restart done hourly (0 = Map, 1 = Server, Default = 0)", _, true, 0.0, true, 1.0);
	g_iHourlyRestartType = cvHourlyRestartType.IntValue;
	
	cvHourlyRestartIgnorePlayers = CreateConVar("sm_restart_hourly_ignoreplayers", "0", "Ignore players on hourly restart (0 = No, 1 = Yes, Default = 0)", _, true, 0.0, true, 1.0);
	g_iHourlyRestartIgnorePlayers = cvHourlyRestartIgnorePlayers.IntValue;
	
	cvDailyRestart = CreateConVar("sm_restart_daily", "1", "Enable daily restart (0 = No, 1 = Yes, Default = 1)", _, true, 0.0, true, 1.0);
	g_iDailyRestart = cvDailyRestart.IntValue;
	
	cvDailyRestartWait = CreateConVar("sm_restart_daily_wait", "30", "The amount of time to wait after an daily restart is here in seconds (Default = 30)");
	g_iDailyRestartWait = cvDailyRestartWait.IntValue;
	
	cvDailyRestartTime = CreateConVar("sm_restart_daily_time", "0500", "At what hour and minute should the restart happen in 4 digits (Minimum = 0000, Maximum = 2359, Default = 0500)");
	cvDailyRestartTime.GetString(g_sDailyRestartTime, sizeof(g_sDailyRestartTime));
	
	cvDailyRestartType = CreateConVar("sm_restart_daily_type", "0", "The type of restart done daily (0 = Map, 1 = Server, Default = 0)", _, true, 0.0, true, 1.0);
	g_iDailyRestartType = cvDailyRestartType.IntValue;
	
	cvDailyRestartIgnorePlayers = CreateConVar("sm_restart_daily_ignoreplayers", "0", "Ignore players on daily restart (0 = No, 1 = Yes, Default = 0)", _, true, 0.0, true, 1.0);
	g_iDailyRestartIgnorePlayers = cvDailyRestartIgnorePlayers.IntValue;
	
	cvWeeklyRestart = CreateConVar("sm_restart_weekly", "0", "Enable weekly restart (0 = No, 1 = Yes, Default = 0)", _, true, 0.0, true, 1.0);
	g_iWeeklyRestart = cvWeeklyRestart.IntValue;
	
	cvWeeklyRestartWait = CreateConVar("sm_restart_weekly_wait", "30", "The amount of time to wait after an weekly restart is here in seconds (Default = 30)");
	g_iWeeklyRestartWait = cvWeeklyRestartWait.IntValue;
	
	cvWeeklyRestartDay = CreateConVar("sm_restart_weekly_day", "sun", "On which day should the restart happen in 3 letters (Default = sun)");
	cvWeeklyRestartDay.GetString(g_sWeeklyRestartDay, sizeof(g_sWeeklyRestartDay));
	StringToLower(g_sWeeklyRestartDay);
	
	cvWeeklyRestartTime = CreateConVar("sm_restart_weekly_time", "0500", "At what hour and minute should the restart happen in 4 digits (Minimum = 0000, Maximum = 2359, Default = 0500)");
	cvWeeklyRestartTime.GetString(g_sWeeklyRestartTime, sizeof(g_sWeeklyRestartTime));
	
	cvWeeklyRestartType = CreateConVar("sm_restart_weekly_type", "1", "The type of restart done weekly (0 = Map, 1 = Server, Default = 1)", _, true, 0.0, true, 1.0);
	g_iWeeklyRestartType = cvWeeklyRestartType.IntValue;
	
	cvWeeklyRestartIgnorePlayers = CreateConVar("sm_restart_weekly_ignoreplayers", "0", "Ignore players on weekly restart (0 = No, 1 = Yes, Default = 0)", _, true, 0.0, true, 1.0);
	g_iWeeklyRestartIgnorePlayers = cvWeeklyRestartIgnorePlayers.IntValue;
	
	RegAdminCmd("sm_restart_schedule", Command_ShowSchedule, ADMFLAG_RCON, "Shows every restart that is set up");
	
	// hooking cvar changes
	cvRestartMessage.AddChangeHook(OnCvarChanged);
	cvRestartMapMessage.AddChangeHook(OnCvarChanged);
	cvEmptyRestart.AddChangeHook(OnCvarChanged);
	cvEmptyRestartWait.AddChangeHook(OnCvarChanged);
	cvEmptyRestartType.AddChangeHook(OnCvarChanged);
	cvHourlyRestart.AddChangeHook(OnCvarChanged);
	cvHourlyRestartWait.AddChangeHook(OnCvarChanged);
	cvHourlyRestartTime.AddChangeHook(OnCvarChanged);
	cvHourlyRestartType.AddChangeHook(OnCvarChanged);
	cvHourlyRestartIgnorePlayers.AddChangeHook(OnCvarChanged);
	cvDailyRestart.AddChangeHook(OnCvarChanged);
	cvDailyRestartWait.AddChangeHook(OnCvarChanged);
	cvDailyRestartTime.AddChangeHook(OnCvarChanged);
	cvDailyRestartType.AddChangeHook(OnCvarChanged);
	cvDailyRestartIgnorePlayers.AddChangeHook(OnCvarChanged);
	cvWeeklyRestart.AddChangeHook(OnCvarChanged);
	cvWeeklyRestartWait.AddChangeHook(OnCvarChanged);
	cvWeeklyRestartDay.AddChangeHook(OnCvarChanged);
	cvWeeklyRestartTime.AddChangeHook(OnCvarChanged);
	cvWeeklyRestartType.AddChangeHook(OnCvarChanged);
	cvWeeklyRestartIgnorePlayers.AddChangeHook(OnCvarChanged);
}

// called when a cvar is changed
public void OnCvarChanged(ConVar cvar, const char[] oldValue, const char[] newValue)
{
	// updating cvar values when they change
	if (cvar == cvRestartMessage)
		cvRestartMessage.GetString(g_sRestartMessage, sizeof(g_sRestartMessage));
	
	if (cvar == cvRestartMapMessage)
		cvRestartMapMessage.GetString(g_sRestartMapMessage, sizeof(g_sRestartMapMessage));
	
	if (cvar == cvEmptyRestart)
		g_iEmptyRestart = cvEmptyRestart.IntValue;
	
	if (cvar == cvEmptyRestartWait)
		g_iEmptyRestartWait = cvEmptyRestartWait.IntValue;
	
	if (cvar == cvEmptyRestartType)
		g_iEmptyRestartType = cvEmptyRestartType.IntValue;
	
	if (cvar == cvHourlyRestart)
		g_iHourlyRestart = cvHourlyRestart.IntValue;
	
	if (cvar == cvHourlyRestartWait)
		g_iHourlyRestartWait = cvHourlyRestartWait.IntValue;
	
	if (cvar == cvHourlyRestartTime)
		cvHourlyRestartTime.GetString(g_sHourlyRestartTime, sizeof(g_sHourlyRestartTime));
	
	if (cvar == cvHourlyRestartType)
		g_iHourlyRestartType = cvHourlyRestartType.IntValue;
	
	if (cvar == cvHourlyRestartIgnorePlayers)
		g_iHourlyRestartIgnorePlayers = cvHourlyRestartIgnorePlayers.IntValue;
	
	if (cvar == cvDailyRestart)
		g_iDailyRestart = cvDailyRestart.IntValue;
	
	if (cvar == cvDailyRestartWait)
		g_iDailyRestartWait = cvDailyRestartWait.IntValue;
	
	if (cvar == cvDailyRestartTime)
		cvDailyRestartTime.GetString(g_sDailyRestartTime, sizeof(g_sDailyRestartTime));
	
	if (cvar == cvDailyRestartType)
		g_iDailyRestartType = cvDailyRestartType.IntValue;
	
	if (cvar == cvDailyRestartIgnorePlayers)
		g_iDailyRestartIgnorePlayers = cvDailyRestartIgnorePlayers.IntValue;
	
	if (cvar == cvWeeklyRestart)
		g_iWeeklyRestart = cvWeeklyRestart.IntValue;
	
	if (cvar == cvWeeklyRestartWait)
		g_iWeeklyRestartWait = cvWeeklyRestartWait.IntValue;
		
	if (cvar == cvWeeklyRestartDay)
	{
		cvWeeklyRestartDay.GetString(g_sWeeklyRestartDay, sizeof(g_sWeeklyRestartDay));
		StringToLower(g_sWeeklyRestartDay);
	}
	
	if (cvar == cvWeeklyRestartTime)
		cvWeeklyRestartTime.GetString(g_sWeeklyRestartTime, sizeof(g_sWeeklyRestartTime));
	
	if (cvar == cvWeeklyRestartType)
		g_iWeeklyRestartType = cvWeeklyRestartType.IntValue;
	
	if (cvar == cvWeeklyRestartIgnorePlayers)
		g_iWeeklyRestartIgnorePlayers = cvWeeklyRestartIgnorePlayers.IntValue;
}

// called on map load
public void OnMapStart()
{
	// checks the hourly, daily and weekly restart every second
	CreateTimer(1.0, Timer_Schedule, _, TIMER_REPEAT|TIMER_FLAG_NO_MAPCHANGE);
}

// called when a player disconnects
public void OnClientDisconnect(int iClient)
{
	// a bot that leaves does not empty the server
	if (g_iEmptyRestart != 1 || IsFakeClient(iClient))
		return;
	
	// the player who leaves still counts as connected here
	if (GetConnectedPlayerCount(iClient) == 0)
		ExecuteRestart(g_iEmptyRestartType, g_iEmptyRestartWait, false);
}

// timer function for the hourly, daily and weekly restart
// the first one that is due runs, so a weekly server restart wins over a map change in the same minute
public Action Timer_Schedule(Handle hTimer)
{
	int iNow = GetTime();
	if (GetEngineTime() < SCHEDULE_UPTIME || iNow - g_iLastScheduledRestart < SCHEDULE_COOLDOWN)
		return Plugin_Continue;
	
	bool bEmpty = GetConnectedPlayerCount() == 0;
	
	if (g_iWeeklyRestart == 1 && (bEmpty || g_iWeeklyRestartIgnorePlayers == 1) && IsTime("%w", GetWeeklyDay()) && IsTime("%H%M", g_sWeeklyRestartTime))
	{
		g_iLastScheduledRestart = iNow;
		ExecuteRestart(g_iWeeklyRestartType, g_iWeeklyRestartWait, g_iWeeklyRestartIgnorePlayers == 1);
	}
	
	else if (g_iDailyRestart == 1 && (bEmpty || g_iDailyRestartIgnorePlayers == 1) && IsTime("%H%M", g_sDailyRestartTime))
	{
		g_iLastScheduledRestart = iNow;
		ExecuteRestart(g_iDailyRestartType, g_iDailyRestartWait, g_iDailyRestartIgnorePlayers == 1);
	}
	
	else if (g_iHourlyRestart == 1 && (bEmpty || g_iHourlyRestartIgnorePlayers == 1) && IsTime("%M", g_sHourlyRestartTime))
	{
		g_iLastScheduledRestart = iNow;
		ExecuteRestart(g_iHourlyRestartType, g_iHourlyRestartWait, g_iHourlyRestartIgnorePlayers == 1);
	}
	
	return Plugin_Continue;
}

// checks a part of the server's local time, such as "%H%M" against "0500"
bool IsTime(const char[] sFormat, const char[] sWanted)
{
	char sTime[8];
	FormatTime(sTime, sizeof(sTime), sFormat);
	return StrEqual(sTime, sWanted);
}

// the weekly restart day as FormatTime's "%w" writes it: "0" is Sunday, "" is a day that does not exist
char[] GetWeeklyDay()
{
	static const char sDays[][] = { "sun", "mon", "tue", "wed", "thu", "fri", "sat" };
	char sDay[4];
	for (int i = 0; i < sizeof(sDays); i++)
	{
		if (StrEqual(g_sWeeklyRestartDay, sDays[i]))
			IntToString(i, sDay, sizeof(sDay));
	}
	return sDay;
}

// function for restarting
// used to notify the server before a restart
// only useful if the plugin ignores player count and there are players in the server
// then they would know a server restart is coming
// without bIgnorePlayers it is called off when somebody joins during the wait
void ExecuteRestart(int iType, int iTime, bool bIgnorePlayers)
{
	char sTime[32];
	IntToString(iTime, sTime, sizeof(sTime));
	
	char sFormat[256];
	// if it is a map restart then print map restart message
	if (iType == 0)
	{
		// replace {0} with the time left to restart
		strcopy(sFormat, sizeof(sFormat), g_sRestartMapMessage);
		ReplaceString(sFormat, sizeof(sFormat), "{0}", sTime);
		
		// notify the server
		PrintCenterTextAll("%s", sFormat);
		PrintToChatAll("%s", sFormat);
	}
	
	// if it is a server restart then print server restart message
	else
	{
		// replace {0} with the time left to restart
		strcopy(sFormat, sizeof(sFormat), g_sRestartMessage);
		ReplaceString(sFormat, sizeof(sFormat), "{0}", sTime);
		
		// notify the server
		PrintCenterTextAll("%s", sFormat);
		PrintToChatAll("%s", sFormat);
	}
	
	// execute the restart function after wait time
	DataPack hPack;
	CreateDataTimer(float(iTime), Timer_Restart, hPack, TIMER_FLAG_NO_MAPCHANGE);
	hPack.WriteCell(iType);
	hPack.WriteCell(bIgnorePlayers);
}

// timer function for restart
public Action Timer_Restart(Handle hTimer, DataPack hPack)
{
	hPack.Reset();
	int iType = hPack.ReadCell();
	bool bIgnorePlayers = hPack.ReadCell();
	
	if (!bIgnorePlayers && GetConnectedPlayerCount() > 0)
		return Plugin_Stop;
	
	// if it is a map restart
	if (iType == 0)
	{
		// get the next map name
		char sMap[128];
		GetNextMap(sMap, sizeof(sMap));
		
		// if the map is valid
		if (IsMapValid(sMap))
		{
			// change the server to the next map
			ServerCommand("changelevel %s", sMap);
		}
		
		// otherwise - probably if the server is a single map server
		else
		{
			// restart the map
			GetCurrentMap(sMap, sizeof(sMap));
			ServerCommand("changelevel %s", sMap);
		}
	}
	
	// then it is a server restart
	else
	{
		// attempt to reconnect every client
		for (int i = 1; i <= MaxClients; i++)
			if (IsValidClient(i) && !IsFakeClient(i))
				FakeClientCommand(i, "retry");
				
		ServerCommand("_restart");
	}
	
	return Plugin_Stop;
}

// lists every restart for an admin or the server console
public Action Command_ShowSchedule(int iClient, int iArgs)
{
	char sWhen[64];
	ReplyToCommand(iClient, "[Server Refresh] Restarts, in the server's local time:");
	
	ShowRestart(iClient, "Empty", g_iEmptyRestart, "when the last player leaves", g_iEmptyRestartType, g_iEmptyRestartWait, false);
	
	Format(sWhen, sizeof(sWhen), "every hour at minute %s", g_sHourlyRestartTime);
	ShowRestart(iClient, "Hourly", g_iHourlyRestart, sWhen, g_iHourlyRestartType, g_iHourlyRestartWait, g_iHourlyRestartIgnorePlayers == 1);
	
	Format(sWhen, sizeof(sWhen), "every day at %s", g_sDailyRestartTime);
	ShowRestart(iClient, "Daily", g_iDailyRestart, sWhen, g_iDailyRestartType, g_iDailyRestartWait, g_iDailyRestartIgnorePlayers == 1);
	
	Format(sWhen, sizeof(sWhen), "every week on %s at %s", g_sWeeklyRestartDay, g_sWeeklyRestartTime);
	ShowRestart(iClient, "Weekly", g_iWeeklyRestart, sWhen, g_iWeeklyRestartType, g_iWeeklyRestartWait, g_iWeeklyRestartIgnorePlayers == 1);
	
	return Plugin_Handled;
}

// writes one line of the list
void ShowRestart(int iClient, const char[] sName, int iEnabled, const char[] sWhen, int iType, int iWait, bool bIgnorePlayers)
{
	if (iEnabled != 1)
	{
		ReplyToCommand(iClient, "%s: off", sName);
		return;
	}
	
	ReplyToCommand(iClient, "%s: %s, %s, %d seconds wait, %s", sName, sWhen, iType == 0 ? "map change" : "server restart", iWait, bIgnorePlayers ? "also with players on" : "only when nobody is on");
}

// stock for converting a string to lower case
stock void StringToLower(char[] sFormat)
{
	for (int i = 0; i < strlen(sFormat); i++)
	{
		if (sFormat[i] != '\0') {
			sFormat[i] = CharToLower(sFormat[i]);
		}
	}
}

// stock for getting the number of players connected in the server, without iLeaving
stock int GetConnectedPlayerCount(int iLeaving = 0)
{
	int iCount;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (i != iLeaving && IsClientConnected(i) && !IsFakeClient(i))
			iCount++;
	}
	return iCount;
}

// stock for checking if a client is valid
stock bool IsValidClient(int iClient, bool bReplay = true)
{
	if (iClient <= 0 || iClient > MaxClients || !IsClientInGame(iClient))
		return false;
	if (bReplay && (IsClientSourceTV(iClient) || IsClientReplay(iClient)))
		return false;
	return true;
}


// plugin information
public Plugin myinfo = 
{
	name 			= 	"Titan 2 - Server Refresh",
	description 	= 	"All inclusive server restart features in one plugin, ensures your server is always refreshed and prepared for the next load.",
	author 			= 	"myst",
	version 		= 	"2.1",
}