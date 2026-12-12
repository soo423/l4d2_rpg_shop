
public GameInstructor(QueryCookie:q_Cookie, i_Client, ConVarQueryResult:c_Result, const String:s_CvarName[], const String:s_CvarValue[])
{
	g_GameInstructor[i_Client] = StringToInt(s_CvarValue);
}

public Action:event_Save(Handle:event, const String:name[], bool:dontBroadcast)
{
	new Victim = GetClientOfUserId(GetEventInt(event, "victim"));
	if (Victim == 0 || !IsClientInGame(Victim) || IsFakeClient(Victim)) return;
	g_bSurvivorisEnsnared[Victim] = false;
	g_bSurvivorisRidden[Victim] = false;
}

public UnPwnUserid (Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (!client) return;
	g_bSurvivorisEnsnared[client] = false;
	g_bSurvivorisRidden[client] = false;
}

public UnPwnUserid1 (Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "subject"));
	if (!client) return;
	g_bSurvivorisEnsnared[client] = false;
	g_bSurvivorisRidden[client] = false;
}

/*
 * 안정성 우선 근접무기 공격속도 처리 (단일 클라이언트).
 * OnGameFrame 생존자 패스에서 호출해 MaxClients 이중 스캔을 피한다.
 */
stock void MA_ProcessClientMelee(int client, float flGameTime)
{
    if (!IsPlayerAlive(client) || IsPlayerIncap(client))
        return;

    new weapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);

    if (weapon <= 0 || !IsValidEntity(weapon))
    {
        g_iMAEntid[client] = -1;
        g_flMANextTime[client] = -1.0;
        return;
    }

    decl String:classname[64];

    if (!GetEntityNetClass(weapon, classname, sizeof(classname)))
    {
        g_iMAEntid[client] = -1;
        g_flMANextTime[client] = -1.0;
        return;
    }

    /*
     * 근접무기가 아니면 공격속도 추적을 완전히 초기화한다.
     */
    if (!StrEqual(classname, "CTerrorMeleeWeapon", false))
    {
        g_iMAEntid[client] = -1;
        g_flMANextTime[client] = -1.0;
        return;
    }

    new Float:flNextTime = GetEntDataFloat(weapon, g_iNextPAttO);

    if (flNextTime < 0.0)
        return;

    /*
     * 새로운 근접무기를 장착한 경우.
     * 첫 프레임에는 게임이 정한 공격시간을 그대로 사용한다.
     */
    if (g_iMAEntid[client] != weapon)
    {
        g_iMAEntid[client] = weapon;
        g_flMANextTime[client] = flNextTime;
        return;
    }

    if (g_flMANextTime[client] < 0.0)
    {
        g_flMANextTime[client] = flNextTime;
        return;
    }

    /*
     * 공격 가능 시간이 이미 지났으면 게임 시스템에 맡긴다.
     * 공격이 끝난 뒤 새 시간을 임의로 생성하지 않는다.
     */
    if (flNextTime <= flGameTime)
    {
        g_flMANextTime[client] = flNextTime;
        return;
    }

    /*
     * 이전에 처리한 동일 공격 사이클이면 다시 건드리지 않는다.
     */
    if (flNextTime <= g_flMANextTime[client] + 0.001)
        return;

    /*
     * 새로운 공격 사이클 감지.
     *
     * 공격 횟수를 검사하지 않는다.
     * 따라서 랜덤 횟수 제한 없이 계속 처리한다.
     */
    new Float:speed = melee_speed[client];

    if (speed <= 0.0)
    {
        g_flMANextTime[client] = flNextTime;
        return;
    }

    /*
     * 너무 빠른 값을 그대로 적용하면
     * L4D2 근접무기의 애니메이션/판정 주기와 충돌할 수 있다.
     */
    if (speed < 0.25)
        speed = 0.25;

    new Float:flRPGNextTime = flGameTime + speed;

    /*
     * 안정성 우선:
     *
     * RPG가 요구하는 시간이 게임이 이미 설정한 시간보다
     * 빠른 경우에만 공격 가능 시간을 앞당긴다.
     *
     * 게임 시간이 더 빠르면 게임 값을 유지한다.
     */
    if (flRPGNextTime < flNextTime)
    {
        if ((flNextTime - flRPGNextTime) > 0.002)
        {
            SetEntDataFloat(
                weapon,
                g_iNextPAttO,
                flRPGNextTime,
                true
            );

            g_flMANextTime[client] = flRPGNextTime;
        }
        else
        {
            g_flMANextTime[client] = flNextTime;
        }
    }
    else
    {
        g_flMANextTime[client] = flNextTime;
    }

    // 실제 공격 종료와 다음 공격 가능 시간은 L4D2 근접무기 시스템에 맡긴다.
}

public Action:MA_OnGameFrame()
{
    new Float:flGameTime = GetGameTime();

    for (new client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || IsFakeClient(client))
            continue;

        if (GetClientTeam(client) != TEAM_SURVIVOR)
            continue;

        MA_ProcessClientMelee(client, flGameTime);
    }

    return Plugin_Continue;
}