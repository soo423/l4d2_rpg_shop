
public Teampanel(client)
{
	if (!IsValidClient(client, false, true))
		return;

	new surcount = 0;
	new infcount = 0;
	new sepcount = 0;
	new surbotcount = 0;
	new infbotcount = 0;
	new String:name[64];
	new String:addoutput[128];

	static Handle:hSurvivorLimit = INVALID_HANDLE;
	static Handle:hMaxPlayerZombies = INVALID_HANDLE;
	if (hSurvivorLimit == INVALID_HANDLE)
		hSurvivorLimit = FindConVar("survivor_limit");
	if (hMaxPlayerZombies == INVALID_HANDLE)
		hMaxPlayerZombies = FindConVar("z_max_player_zombies");
	if (Gamemode == INVALID_HANDLE)
		Gamemode = FindConVar("mp_gamemode");

	// 팀 인원 집계를 한 번의 MaxClients 패스로 처리
	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i))
			continue;

		new team = GetClientTeam(i);
		new bool:isBot = IsFakeClient(i);

		if (team == 2)
		{
			surcount++;
			if (isBot)
				surbotcount++;
		}
		else if (team == 3)
		{
			infcount++;
			if (isBot)
				infbotcount++;
		}
		else if (team == 1)
		{
			sepcount++;
		}
	}

	new surreal = surcount - surbotcount;
	new infreal = infcount - infbotcount;

	new team = GetClientTeam(client);
	if (team != 1 && team != 2 && team != 3)
		return;

	new Handle:TeamPanel = CreatePanel();
	SetPanelTitle(TeamPanel, "접속자 팀 상태");
	FormatEx(addoutput, sizeof(addoutput), "생존자 팀: %d/%d", surreal, GetConVarInt(hSurvivorLimit));
	DrawPanelText(TeamPanel, addoutput);

	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != 2)
			continue;

		GetClientName(i, name, sizeof(name));
		new bool:badName = (FindCharInString(name, '[') != -1 || FindCharInString(name, ']') != -1);
		new String:displayName[64];
		strcopy(displayName, sizeof(displayName), badName ? "Unknown" : name);

		if (!IsPlayerAlive(i))
			FormatEx(addoutput, sizeof(addoutput), "%s (사망)", displayName);
		else if (IsPlayerIncap(i))
			FormatEx(addoutput, sizeof(addoutput), "%s (다운) HP: %d", displayName, GetClientHealth(i));
		else
			FormatEx(addoutput, sizeof(addoutput), "%s HP: %d", displayName, GetClientHealth(i));

		DrawPanelText(TeamPanel, addoutput);
	}

	DrawPanelText(TeamPanel, " \n");
	FormatEx(addoutput, sizeof(addoutput), "감염자팀: %d/%d", infreal, GetConVarInt(hMaxPlayerZombies));
	DrawPanelText(TeamPanel, addoutput);

	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != 3)
			continue;

		GetClientName(i, name, sizeof(name));
		new bool:badName = (FindCharInString(name, '[') != -1 || FindCharInString(name, ']') != -1);
		new String:displayName[64];
		strcopy(displayName, sizeof(displayName), badName ? "Unknown" : name);

		if (!IsPlayerAlive(i))
			FormatEx(addoutput, sizeof(addoutput), "%s (사망)", displayName);
		else if (IsPlayerGhost(i))
			FormatEx(addoutput, sizeof(addoutput), "%s (고스트모드)", displayName);
		else
			FormatEx(addoutput, sizeof(addoutput), "%s HP: %d", displayName, GetClientHealth(i));

		DrawPanelText(TeamPanel, addoutput);
	}

	DrawPanelText(TeamPanel, "\n");
	FormatEx(addoutput, sizeof(addoutput), "관전자: %d", sepcount);
	DrawPanelText(TeamPanel, addoutput);
	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != 1)
			continue;
		GetClientName(i, name, sizeof(name));
		DrawPanelText(TeamPanel, name);
	}

	SendPanelToClient(TeamPanel, client, TeamPanelHandler, 20);
	CloseHandle(TeamPanel);
}

public Teampanel_SU(client)
{
	if (!IsValidClient(client, false, true))
		return;

	new Handle:TeamPanel_SU = CreatePanel();

	DrawPanelText(TeamPanel_SU, "생존자 팀 목록");

	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || GetClientTeam(i) != 2 || IsFakeClient(i))
			continue;

		new String:name[64];
		new String:addoutput[128];
		new String:jobName[32];
		new String:jobName2[32];

		GetClientName(i, name, sizeof(name));
		SelectJobname(i, jobName, sizeof(jobName));
		SelectJobname2(i, jobName2, sizeof(jobName2));
		FormatEx(addoutput, sizeof(addoutput), "%s | Lv:%d 환생: %d | 직업: %s(%s)", name, Lv[i], reincarnation[i], jobName2, jobName);
		DrawPanelText(TeamPanel_SU, addoutput);
	}
	SendPanelToClient(TeamPanel_SU, client, TeamPanelHandler, MENU_TIME_FOREVER);
	CloseHandle(TeamPanel_SU);
}

public Teampanel_IN(client)
{
	if (!IsValidClient(client, false, true))
		return;

	new Handle:TeamPanel_IN = CreatePanel();

	DrawPanelText(TeamPanel_IN, "RPG_SHOP 플러그인 정보");
	DrawPanelText(TeamPanel_IN, " ");
	DrawPanelText(TeamPanel_IN, "L4D2 RPG_SHOP 플러그인 v1.0, 제작자:Anais");
	DrawPanelText(TeamPanel_IN, "Anais 소스를 기반으로 재수정한 플러그인 입니다.");
	DrawPanelText(TeamPanel_IN, "RPGSHOP 플러그인 v1.0 제작자: Anais");
	DrawPanelText(TeamPanel_IN, " ");
	DrawPanelText(TeamPanel_IN, "초기 버전: 1.0 | 현재: Beta");
	DrawPanelText(TeamPanel_IN, "컴파일 완료 시간: PM 8:18 11/15/2026");

	SendPanelToClient(TeamPanel_IN, client, TeamPanelHandler, MENU_TIME_FOREVER);
	CloseHandle(TeamPanel_IN);
}

public TeamPanelHandler(Handle:menu, MenuAction:action, param1, param2)
{
}
