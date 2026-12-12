// RS_MA2.inc
// 마이스터 2차(JD2 == 6) 확산탄
// 메인 RPG_SHOP_Su_In.sp에서 include하여 함께 컴파일
// 자탄 피해 계수는 Calc_MA2_CB_Damage와 같은 식을 사용한다.

#define RS_MA2_CB_RANGE RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_RANGE)
#define RS_MA2_CB_MARKER_DELAY     5.6
#define RS_MA2_CB_BARRAGE_INTERVAL 1.0
#define RS_MA2_CB_DROP_HEIGHT      1200.0
#define RS_MA2_CB_APPROACH_OFFSET  500.0
#define RS_MA2_CB_INDOOR_OFFSET    400.0
#define RS_MA2_CB_ARC_HEIGHT       350.0
#define RS_MA2_CB_INDOOR_ARC       36.0
#define RS_MA2_CB_CEILING_CHECK    400.0
#define RS_MA2_CB_MISSILE_TRAVEL   0.45
#define RS_MA2_CB_MISSILE_TICKS    12
#define RS_MA2_CB_MAX_SUBS         8
#define RS_MA2_CB_WAVE_TURN        30.0
#define RS_MA2_CB_HIT_LIFE         0.35
#define RS_MA2_CB_SMOKE_LIFE       0.6
#define RS_MA2_CB_FINALE_LIFE      0.8
#define RS_MA2_CB_RING_INTERVAL    0.5
#define RS_MA2_CB_MISSILE_MODEL    "models/missiles/f18_agm65maverick.mdl"
#define RS_MA2_CB_PARTICLE_HIT1    "missile_hit1"
#define RS_MA2_CB_PARTICLE_SMOKE   "rpg_smoke"
#define RS_MA2_CB_PARTICLE_FINALE  "gas_explosion_main"
#define RS_MA2_CB_PARTICLE_HEAT    "embers_small_01"
#define RS_MA2_CB_SOUND_CALL1      "npc/soldier2/nags01.wav"
#define RS_MA2_CB_SOUND_CALL2      "npc/soldier2/nags03.wav"

new Float:g_flMA2_CBNextUse[MAXPLAYERS + 1];
new bool:g_bMA2_CBSelected[MAXPLAYERS + 1];
new bool:g_bMA2_CBZoomArmed[MAXPLAYERS + 1];
new bool:g_bMA2_CBAttackDown[MAXPLAYERS + 1];
new bool:g_bMA2_CBCommitted[MAXPLAYERS + 1];
new bool:g_bMA2_CBMarkerActive[MAXPLAYERS + 1];
int g_iMA2_CBWaveSerial[MAXPLAYERS + 1];
int g_iMA2_CBHitWave[MAXPLAYERS + 1][2049];
new Handle:g_hMA2_CBCastTimer[MAXPLAYERS + 1];
new Handle:g_hMA2_CBMarkerTimer[MAXPLAYERS + 1];
float g_vMA2_CBMarkerPos[MAXPLAYERS + 1][3];
float g_flMA2_CBMarkerRadius[MAXPLAYERS + 1];
float g_flMA2_CBPreviewAt[MAXPLAYERS + 1];

int RS_MA2_CB_ClampLevel(int level)
{
    if (level < 0)
        return 0;
    if (level > RS_MA2_CB_MAX_LEVEL)
        return RS_MA2_CB_MAX_LEVEL;
    return level;
}

int RS_MA2_CB_GetSubmunitions(int level)
{
    level = RS_MA2_CB_ClampLevel(level);
    if (level >= RS_MA2_CB_MAX_LEVEL)
        return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_SUBS_HIGH);
    if (level >= RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_MID_LEVEL))
        return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_SUBS_MID);
    return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_SUBS_LOW);
}

int RS_MA2_CB_GetWaves(int level)
{
    level = RS_MA2_CB_ClampLevel(level);
    if (level >= RS_MA2_CB_MAX_LEVEL)
        return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_WAVES_HIGH);
    if (level >= RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_MID_LEVEL))
        return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_WAVES_MID);
    return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_WAVES_LOW);
}

bool RS_MA2_CB_HasHeat(int level)
{
    return RS_MA2_CB_ClampLevel(level) >= 15;
}

bool RS_MA2_CB_HasFinale(int level)
{
    return RS_MA2_CB_ClampLevel(level) >= 30;
}

float RS_MA2_CB_SpreadRadiusForWave(int waveNumber)
{
    if (waveNumber < 1)
        waveNumber = 1;
    return RS_MA2_CB_SPREAD_START + float(waveNumber - 1) * RS_MA2_CB_SPREAD_STEP;
}

float RS_MA2_CB_GetMarkerRadius(int level)
{
    int waves = RS_MA2_CB_GetWaves(level);
    int spreadWaves = RS_MA2_CB_HasFinale(level) ? (waves - 1) : waves;
    if (spreadWaves < 1)
        spreadWaves = 1;

    float outer = RS_MA2_CB_SpreadRadiusForWave(spreadWaves) + RS_MA2_CB_BLAST_RADIUS;
    if (RS_MA2_CB_HasFinale(level) && RS_MA2_CB_FINALE_RADIUS > outer)
        outer = RS_MA2_CB_FINALE_RADIUS;
    return outer;
}

float RS_MA2_CB_MaxTotalDamage(int client, float damage)
{
    int level = 1;
    if (client >= 1 && client <= MaxClients)
        level = RS_MA2_CB_ClampLevel(MA2_LSWLv[client]);
    if (level < 1)
        level = 1;

    int waves = RS_MA2_CB_GetWaves(level);
    float total;
    if (RS_MA2_CB_HasFinale(level))
    {
        total = damage * RS_MA2_CB_CORE_MULTIPLIER * float(waves - 1);
        total += damage * RS_MA2_CB_FINALE_MULTIPLIER;
    }
    else
        total = damage * RS_MA2_CB_CORE_MULTIPLIER * float(waves);

    if (RS_MA2_CB_HasHeat(level))
        total += damage * RS_MA2_CB_HEAT_FRACTION * float(RS_MA2_CB_HEAT_TICKS) * float(waves);
    return total;
}

float RS_MA2_CB_GetCooldownRemaining(int client)
{
    if (client < 1 || client > MaxClients)
        return 0.0;

    float remaining = g_flMA2_CBNextUse[client] - GetGameTime();
    return (remaining > 0.0) ? remaining : 0.0;
}

public void RS_MA2_Precache()
{
    PrecacheSound(RS_MA2_CB_SOUND_CALL1, true);
    PrecacheSound(RS_MA2_CB_SOUND_CALL2, true);
    PrecacheParticle(RS_MA2_CB_PARTICLE_HIT1);
    PrecacheParticle(RS_MA2_CB_PARTICLE_SMOKE);
    PrecacheParticle(RS_MA2_CB_PARTICLE_FINALE);
    PrecacheParticle(RS_MA2_CB_PARTICLE_HEAT);
}

void RS_MA2_CB_ResetClient(int client)
{
    g_flMA2_CBNextUse[client] = 0.0;
    g_bMA2_CBSelected[client] = false;
    g_bMA2_CBZoomArmed[client] = false;
    g_bMA2_CBAttackDown[client] = false;
    g_bMA2_CBCommitted[client] = false;
    g_bMA2_CBMarkerActive[client] = false;
    g_iMA2_CBWaveSerial[client] = 0;
    g_flMA2_CBMarkerRadius[client] = 0.0;
    g_flMA2_CBPreviewAt[client] = 0.0;
    g_vMA2_CBMarkerPos[client][0] = 0.0;
    g_vMA2_CBMarkerPos[client][1] = 0.0;
    g_vMA2_CBMarkerPos[client][2] = 0.0;
    for (int entity = 0; entity < sizeof(g_iMA2_CBHitWave[]); entity++)
        g_iMA2_CBHitWave[client][entity] = 0;
}

public void RS_MA2_OnMapStart()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        KillSkillTimer(g_hMA2_CBCastTimer[client]);
        KillSkillTimer(g_hMA2_CBMarkerTimer[client]);
        RS_MA2_CB_ResetClient(client);
    }
}

public void RS_MA2_OnClientConnected(int client)
{
    KillSkillTimer(g_hMA2_CBCastTimer[client]);
    KillSkillTimer(g_hMA2_CBMarkerTimer[client]);
    RS_MA2_CB_ResetClient(client);
}

public void RS_MA2_OnClientDisconnect(int client)
{
    KillSkillTimer(g_hMA2_CBCastTimer[client]);
    RS_MA2_CB_StopMarker(client, true);
    RS_MA2_CB_ResetClient(client);
}

bool RS_MA2_PrepareCluster(int client)
{
    if (!IsClientInGame(client) || !IsPlayerAlive(client)
        || GetClientTeam(client) != TEAM_SURVIVOR)
        return false;

    if (JD2[client] != 6)
    {
        PrintToChat(client, "\x04[RS] \x03확산탄은 마이스터 2차 직업 전용 스킬입니다.");
        EmitSoundToClient(client, "buttons/blip2.wav");
        return false;
    }

    if (GetGameTime() < g_flMA2_CBNextUse[client])
    {
        PrintToChat(client, "\x04[RS] \x05확산탄\x03 재사용 대기시간: \x04%.0f\x03초",
            g_flMA2_CBNextUse[client] - GetGameTime());
        return false;
    }

    if (MA2_LSWLv[client] <= 0)
    {
        RS_ShortcutWarn(client, "확산탄 스킬이 없습니다.");
        EmitSoundToClient(client, "buttons/blip2.wav");
        return false;
    }

    g_bMA2_CBSelected[client] = true;
    g_bMA2_CBZoomArmed[client] = false;
    SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
    PrintToChat(client, "\x04[RS] \x05확산탄\x03을(를) 사용하려면 저격 키를 클릭하세요.");
    return true;
}

public bool RS_MA2_OnRunCmd(int client, int &buttons, bool zoomPressed)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;

    bool attackDown = (buttons & IN_ATTACK) != 0;
    bool attackPressed = attackDown && !g_bMA2_CBAttackDown[client];
    g_bMA2_CBAttackDown[client] = attackDown;

    if (!g_bMA2_CBSelected[client])
        return false;

    // 다른 액티브(각성탄 등)를 선택했으면 확산탄 선택을 해제하고 ZOOM을 넘겨준다.
    if (SkillConfirm[client] != RS_SKILL_CONFIRM_NONE)
    {
        g_bMA2_CBSelected[client] = false;
        g_bMA2_CBZoomArmed[client] = false;
        return false;
    }

    if (!IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR
        || JD2[client] != 6 || MA2_LSWLv[client] <= 0)
    {
        g_bMA2_CBSelected[client] = false;
        g_bMA2_CBZoomArmed[client] = false;
        return false;
    }

    if (zoomPressed)
    {
        g_bMA2_CBZoomArmed[client] = true;
        buttons &= ~IN_ZOOM;
        PrintToChat(client, "\x04[RS] \x03공격 키로 목표 지점을 지정하세요.");
        PrintHintText(client, "공격 키로 확산탄 목표 지점을 지정하세요");
        return true;
    }

    if (g_bMA2_CBZoomArmed[client] && !attackPressed
        && GetGameTime() >= g_flMA2_CBPreviewAt[client])
    {
        float preview[3];
        g_flMA2_CBPreviewAt[client] = GetGameTime() + RS_MA2_CB_RING_INTERVAL;
        RS_MA2_CB_TraceImpact(client, preview);
        RS_MA2_CB_DrawZoneRing(preview, RS_MA2_CB_GetMarkerRadius(MA2_LSWLv[client]));
    }

    if (!g_bMA2_CBZoomArmed[client] || !attackPressed)
        return false;

    float impact[3], eyeAngles[3];
    RS_MA2_CB_TraceImpact(client, impact);
    GetClientEyeAngles(client, eyeAngles);

    int skillLevel = RS_MA2_CB_ClampLevel(MA2_LSWLv[client]);
    int waves = RS_MA2_CB_GetWaves(skillLevel);
    float markerLife = RS_MA2_CB_MARKER_DELAY
        + float(waves - 1) * RS_MA2_CB_BARRAGE_INTERVAL
        + RS_MA2_CB_MISSILE_TRAVEL
        + 0.6;
    RS_AirStrike_SpawnFlare(client, impact, markerLife, RS_MA2_CB_MARKER_DELAY);
    RS_MA2_CB_StartMarker(client, impact, RS_MA2_CB_GetMarkerRadius(skillLevel));

    if (GetRandomInt(0, 1) == 0)
        EmitSoundToAll(RS_MA2_CB_SOUND_CALL1, client, SNDCHAN_VOICE, SNDLEVEL_NORMAL);
    else
        EmitSoundToAll(RS_MA2_CB_SOUND_CALL2, client, SNDCHAN_VOICE, SNDLEVEL_NORMAL);

    KillSkillTimer(g_hMA2_CBCastTimer[client]);
    g_bMA2_CBCommitted[client] = false;

    DataPack pack;
    g_hMA2_CBCastTimer[client] = CreateDataTimer(
        RS_MA2_CB_MARKER_DELAY, RS_MA2_CB_CastTimer, pack,
        TIMER_FLAG_NO_MAPCHANGE);
    pack.WriteCell(GetClientUserId(client));
    pack.WriteFloat(impact[0]);
    pack.WriteFloat(impact[1]);
    pack.WriteFloat(impact[2]);
    pack.WriteFloat(eyeAngles[0]);
    pack.WriteFloat(eyeAngles[1]);
    pack.WriteFloat(eyeAngles[2]);
    pack.WriteFloat(Calc_MA2_CB_Damage(client));
    pack.WriteCell(waves);
    pack.WriteCell(waves);
    pack.WriteCell(skillLevel);

    float cooldown = RS_Rebirth_ModifyCooldown(
        client,
        RS_MA2_CB_COOLDOWN - float(skillLevel)
    );
    g_flMA2_CBNextUse[client] = GetGameTime() + cooldown;
    g_bMA2_CBSelected[client] = false;
    g_bMA2_CBZoomArmed[client] = false;
    buttons &= ~IN_ATTACK;
    PrintToChat(client, "\x04[RS] \x035.6초 뒤 확산탄이 발사됩니다.");
    PrintToChat(client, "\x04[RS] \x03재사용 대기시간: \x04%.0f초", cooldown);
    return true;
}

public void RS_MA2_OnClientDeath(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (!g_bMA2_CBCommitted[client])
    {
        KillSkillTimer(g_hMA2_CBCastTimer[client]);
        RS_MA2_CB_StopMarker(client, true);
    }

    g_bMA2_CBSelected[client] = false;
    g_bMA2_CBZoomArmed[client] = false;
    g_bMA2_CBAttackDown[client] = false;
}

public Action RS_MA2_CB_CastTimer(Handle timer, DataPack pack)
{
    pack.Reset();
    int client = GetClientOfUserId(pack.ReadCell());
    float impact[3], eyeAngles[3];
    impact[0] = pack.ReadFloat();
    impact[1] = pack.ReadFloat();
    impact[2] = pack.ReadFloat();
    eyeAngles[0] = pack.ReadFloat();
    eyeAngles[1] = pack.ReadFloat();
    eyeAngles[2] = pack.ReadFloat();
    float baseDamage = pack.ReadFloat();
    int wavesRemaining = pack.ReadCell();
    int totalWaves = pack.ReadCell();
    int skillLevel = pack.ReadCell();

    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Stop;

    g_hMA2_CBCastTimer[client] = INVALID_HANDLE;
    if (!g_bMA2_CBCommitted[client])
    {
        if (!IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR
            || JD2[client] != 6 || MA2_LSWLv[client] <= 0)
        {
            RS_MA2_CB_StopMarker(client, true);
            return Plugin_Stop;
        }
        g_bMA2_CBCommitted[client] = true;
    }

    int waveNumber = totalWaves - wavesRemaining + 1;
    RS_MA2_CBLaunchSalvo(client, impact, eyeAngles, baseDamage,
        waveNumber, totalWaves, skillLevel);
    wavesRemaining--;
    if (wavesRemaining <= 0)
        return Plugin_Stop;

    DataPack nextPack;
    g_hMA2_CBCastTimer[client] = CreateDataTimer(
        RS_MA2_CB_BARRAGE_INTERVAL, RS_MA2_CB_CastTimer, nextPack,
        TIMER_FLAG_NO_MAPCHANGE);
    nextPack.WriteCell(GetClientUserId(client));
    nextPack.WriteFloat(impact[0]);
    nextPack.WriteFloat(impact[1]);
    nextPack.WriteFloat(impact[2]);
    nextPack.WriteFloat(eyeAngles[0]);
    nextPack.WriteFloat(eyeAngles[1]);
    nextPack.WriteFloat(eyeAngles[2]);
    nextPack.WriteFloat(baseDamage);
    nextPack.WriteCell(wavesRemaining);
    nextPack.WriteCell(totalWaves);
    nextPack.WriteCell(skillLevel);
    return Plugin_Stop;
}

void RS_MA2_CBLaunchSalvo(int client, const float impact[3],
    const float eyeAngles[3], float baseDamage,
    int waveNumber, int totalWaves, int skillLevel)
{
    float forwardVec[3], right[3], up[3];
    GetAngleVectors(eyeAngles, forwardVec, right, up);

    bool finale = RS_MA2_CB_HasFinale(skillLevel) && waveNumber == totalWaves;
    int count = finale ? 1 : RS_MA2_CB_GetSubmunitions(skillLevel);
    if (count > RS_MA2_CB_MAX_SUBS)
        count = RS_MA2_CB_MAX_SUBS;

    bool indoor = RS_MA2_CB_HasCeiling(client, impact);
    float positions[RS_MA2_CB_MAX_SUBS][3];
    for (int i = 0; i < RS_MA2_CB_MAX_SUBS; i++)
    {
        positions[i][0] = 0.0;
        positions[i][1] = 0.0;
        positions[i][2] = 0.0;
    }
    if (finale)
    {
        positions[0][0] = impact[0];
        positions[0][1] = impact[1];
        positions[0][2] = impact[2];
        RS_MA2_CB_SnapGround(client, positions[0]);
    }
    else
    {
        float spread = RS_MA2_CB_SpreadRadiusForWave(waveNumber);
        float baseAngle = float(waveNumber - 1) * RS_MA2_CB_WAVE_TURN;
        float step = 360.0 / float(count);
        for (int i = 0; i < count; i++)
        {
            float angle = DegToRad(baseAngle + step * float(i));
            positions[i][0] = impact[0] + right[0] * Cosine(angle) * spread
                + forwardVec[0] * Sine(angle) * spread;
            positions[i][1] = impact[1] + right[1] * Cosine(angle) * spread
                + forwardVec[1] * Sine(angle) * spread;
            positions[i][2] = impact[2];
            RS_MA2_CB_SnapGround(client, positions[i]);
        }
    }

    int waveId = ++g_iMA2_CBWaveSerial[client];
    if (waveId <= 0)
    {
        waveId = 1;
        g_iMA2_CBWaveSerial[client] = waveId;
    }

    for (int i = 0; i < count; i++)
    {
        RS_MA2_CBLaunchSubmunition(client, positions[i], forwardVec, indoor,
            i == 0, finale);
    }

    DataPack pack;
    CreateDataTimer(RS_MA2_CB_MISSILE_TRAVEL, RS_MA2_CB_ImpactTimer, pack,
        TIMER_FLAG_NO_MAPCHANGE);
    pack.WriteCell(GetClientUserId(client));
    pack.WriteFloat(baseDamage);
    pack.WriteCell(waveId);
    pack.WriteCell(count);
    pack.WriteCell(finale ? 1 : 0);
    pack.WriteCell(RS_MA2_CB_HasHeat(skillLevel) ? 1 : 0);
    pack.WriteCell(waveNumber == totalWaves ? 1 : 0);
    pack.WriteFloat(finale ? RS_MA2_CB_FINALE_RADIUS : RS_MA2_CB_BLAST_RADIUS);
    pack.WriteFloat(impact[0]);
    pack.WriteFloat(impact[1]);
    pack.WriteFloat(impact[2]);
    for (int i = 0; i < RS_MA2_CB_MAX_SUBS; i++)
    {
        pack.WriteFloat(positions[i][0]);
        pack.WriteFloat(positions[i][1]);
        pack.WriteFloat(positions[i][2]);
    }
}

public bool RS_MA2_TraceFilter(int entity, int contentsMask, any data)
{
    return entity != data;
}

public bool RS_MA2_WorldTraceFilter(int entity, int contentsMask, any data)
{
    return entity < 1 || entity > MaxClients;
}

void RS_MA2_CB_TraceImpact(int client, float impact[3])
{
    float eyePos[3], eyeAngles[3], forwardVec[3], right[3], up[3], rangeEnd[3];
    GetClientEyePosition(client, eyePos);
    GetClientEyeAngles(client, eyeAngles);
    GetAngleVectors(eyeAngles, forwardVec, right, up);
    rangeEnd[0] = eyePos[0] + forwardVec[0] * RS_MA2_CB_RANGE;
    rangeEnd[1] = eyePos[1] + forwardVec[1] * RS_MA2_CB_RANGE;
    rangeEnd[2] = eyePos[2] + forwardVec[2] * RS_MA2_CB_RANGE;

    TR_TraceRayFilter(eyePos, rangeEnd, MASK_SHOT, RayType_EndPoint,
        RS_MA2_TraceFilter, client);
    if (TR_DidHit())
        TR_GetEndPosition(impact);
    else
    {
        impact[0] = rangeEnd[0];
        impact[1] = rangeEnd[1];
        impact[2] = rangeEnd[2];
    }
}

bool RS_MA2_CB_HasCeiling(int client, const float pos[3])
{
    float start[3], end[3];
    start[0] = pos[0];
    start[1] = pos[1];
    start[2] = pos[2] + 16.0;
    end[0] = pos[0];
    end[1] = pos[1];
    end[2] = pos[2] + RS_MA2_CB_CEILING_CHECK;
    TR_TraceRayFilter(start, end, MASK_SOLID, RayType_EndPoint,
        RS_MA2_WorldTraceFilter, client);
    return TR_DidHit();
}

void RS_MA2_CB_SnapGround(int client, float pos[3])
{
    float start[3], end[3];
    start[0] = pos[0];
    start[1] = pos[1];
    start[2] = pos[2] + 72.0;
    end[0] = pos[0];
    end[1] = pos[1];
    end[2] = pos[2] - 512.0;
    TR_TraceRayFilter(start, end, MASK_SOLID, RayType_EndPoint,
        RS_MA2_WorldTraceFilter, client);
    if (TR_DidHit())
        TR_GetEndPosition(pos);
}

void RS_MA2_CBLaunchSubmunition(
    int owner,
    const float target[3],
    const float forwardVec[3],
    bool indoor,
    bool smoke,
    bool finale
)
{
    int missile = CreateEntityByName("prop_dynamic_override");
    if (missile == -1)
    {
        RS_MA2_CBCreateExplosion(target, smoke, finale);
        return;
    }

    float start[3], control[3], angles[3], direction[3];
    if (indoor)
    {
        float flat[3];
        flat[0] = forwardVec[0];
        flat[1] = forwardVec[1];
        flat[2] = 0.0;
        if (GetVectorLength(flat, true) < 0.001)
        {
            flat[0] = 1.0;
            flat[1] = 0.0;
        }
        else
            NormalizeVector(flat, flat);

        start[0] = target[0] - flat[0] * RS_MA2_CB_INDOOR_OFFSET;
        start[1] = target[1] - flat[1] * RS_MA2_CB_INDOOR_OFFSET;
        start[2] = target[2] + 48.0;
    }
    else
    {
        start[0] = target[0] - forwardVec[0] * RS_MA2_CB_APPROACH_OFFSET;
        start[1] = target[1] - forwardVec[1] * RS_MA2_CB_APPROACH_OFFSET;
        start[2] = target[2] + RS_MA2_CB_DROP_HEIGHT;
    }

    for (int axis = 0; axis < 3; axis++)
        control[axis] = (start[axis] + target[axis]) * 0.5;
    control[2] += indoor ? RS_MA2_CB_INDOOR_ARC : RS_MA2_CB_ARC_HEIGHT;

    MakeVectorFromPoints(start, control, direction);
    GetVectorAngles(direction, angles);

    DispatchKeyValue(missile, "model", RS_MA2_CB_MISSILE_MODEL);
    DispatchKeyValue(missile, "disableshadows", "1");
    DispatchSpawn(missile);
    SetEntityModel(missile, RS_MA2_CB_MISSILE_MODEL);
    SetEntPropFloat(missile, Prop_Send, "m_flModelScale", 0.28);
    SetEntityMoveType(missile, MOVETYPE_NOCLIP);
    TeleportEntity(missile, start, angles, NULL_VECTOR);
    if (g_BeamSprite)
    {
        int trailColor[4] = {255, 140, 40, 180};
        TE_SetupBeamFollow(missile, g_BeamSprite, 0,
            RS_MA2_CB_MISSILE_TRAVEL + 0.05, 2.0, 0.4, 1, trailColor);
        TE_SendToAll();
    }

    DataPack pack = new DataPack();
    pack.WriteCell(GetClientUserId(owner));
    pack.WriteCell(EntIndexToEntRef(missile));
    pack.WriteCell(0);
    pack.WriteFloat(start[0]);
    pack.WriteFloat(start[1]);
    pack.WriteFloat(start[2]);
    pack.WriteFloat(control[0]);
    pack.WriteFloat(control[1]);
    pack.WriteFloat(control[2]);
    pack.WriteFloat(target[0]);
    pack.WriteFloat(target[1]);
    pack.WriteFloat(target[2]);
    pack.WriteCell(smoke ? 1 : 0);
    pack.WriteCell(finale ? 1 : 0);

    CreateTimer(RS_MA2_CB_MISSILE_TRAVEL / float(RS_MA2_CB_MISSILE_TICKS),
        RS_MA2_CB_MissileTimer, pack,
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

void RS_MA2_CB_Bezier(const float start[3], const float control[3],
    const float target[3], float progress, float pos[3], float direction[3])
{
    if (progress < 0.0)
        progress = 0.0;
    else if (progress > 1.0)
        progress = 1.0;

    float inverseProgress = 1.0 - progress;
    for (int axis = 0; axis < 3; axis++)
    {
        pos[axis] = inverseProgress * inverseProgress * start[axis]
            + 2.0 * inverseProgress * progress * control[axis]
            + progress * progress * target[axis];
        direction[axis] = 2.0 * inverseProgress * (control[axis] - start[axis])
            + 2.0 * progress * (target[axis] - control[axis]);
    }
}

public Action RS_MA2_CB_MissileTimer(Handle timer, DataPack pack)
{
    pack.Reset();
    int ownerUserId = pack.ReadCell();
    int missileRef = pack.ReadCell();
    int tick = pack.ReadCell();

    float start[3], control[3], target[3];
    start[0] = pack.ReadFloat();
    start[1] = pack.ReadFloat();
    start[2] = pack.ReadFloat();
    control[0] = pack.ReadFloat();
    control[1] = pack.ReadFloat();
    control[2] = pack.ReadFloat();
    target[0] = pack.ReadFloat();
    target[1] = pack.ReadFloat();
    target[2] = pack.ReadFloat();
    bool smoke = pack.ReadCell() != 0;
    bool finale = pack.ReadCell() != 0;

    int missile = EntRefToEntIndex(missileRef);
    if (missile == INVALID_ENT_REFERENCE || !IsValidEntity(missile))
    {
        delete pack;
        return Plugin_Stop;
    }

    int owner = GetClientOfUserId(ownerUserId);
    if (owner < 1 || owner > MaxClients || !IsClientInGame(owner))
    {
        AcceptEntityInput(missile, "Kill");
        delete pack;
        return Plugin_Stop;
    }

    tick++;
    float progress = float(tick) / float(RS_MA2_CB_MISSILE_TICKS);
    float pos[3], direction[3], angles[3];
    RS_MA2_CB_Bezier(start, control, target, progress, pos, direction);
    GetVectorAngles(direction, angles);
    TeleportEntity(missile, pos, angles, NULL_VECTOR);

    if (tick >= RS_MA2_CB_MISSILE_TICKS)
    {
        AcceptEntityInput(missile, "Kill");
        RS_MA2_CBCreateExplosion(target, smoke, finale);
        delete pack;
        return Plugin_Stop;
    }

    pack.Reset();
    pack.WriteCell(ownerUserId);
    pack.WriteCell(missileRef);
    pack.WriteCell(tick);
    pack.WriteFloat(start[0]);
    pack.WriteFloat(start[1]);
    pack.WriteFloat(start[2]);
    pack.WriteFloat(control[0]);
    pack.WriteFloat(control[1]);
    pack.WriteFloat(control[2]);
    pack.WriteFloat(target[0]);
    pack.WriteFloat(target[1]);
    pack.WriteFloat(target[2]);
    pack.WriteCell(smoke ? 1 : 0);
    pack.WriteCell(finale ? 1 : 0);
    return Plugin_Continue;
}

bool RS_MA2_CB_CanSpawnEntity()
{
    return GetEntityCount() < (GetMaxEntities() - 32);
}

void RS_MA2_CB_SpawnParticle(const float pos[3], const char[] effect, float life)
{
    if (!RS_MA2_CB_CanSpawnEntity())
        return;

    int particle = CreateEntityByName("info_particle_system");
    if (particle == -1)
        return;

    DispatchKeyValue(particle, "effect_name", effect);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    TeleportEntity(particle, pos, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(particle, "start");

    if (life < 0.05)
        life = 0.05;
    CreateTimer(life, RS_MA2_CB_KillParticle, EntIndexToEntRef(particle),
        TIMER_FLAG_NO_MAPCHANGE);
}

public Action RS_MA2_CB_KillParticle(Handle timer, int entRef)
{
    int particle = EntRefToEntIndex(entRef);
    if (particle != INVALID_ENT_REFERENCE && IsValidEntity(particle))
        AcceptEntityInput(particle, "Kill");
    return Plugin_Stop;
}

void RS_MA2_CBCreateExplosion(const float pos[3], bool primary, bool finale)
{
    if (finale)
        RS_MA2_CB_SpawnParticle(pos, RS_MA2_CB_PARTICLE_FINALE, RS_MA2_CB_FINALE_LIFE);
    else if (primary)
    {
        RS_MA2_CB_SpawnParticle(pos, RS_MA2_CB_PARTICLE_HIT1, RS_MA2_CB_HIT_LIFE);
        RS_MA2_CB_SpawnParticle(pos, RS_MA2_CB_PARTICLE_SMOKE, RS_MA2_CB_SMOKE_LIFE);
    }

    if (g_BeamSprite && g_HaloSprite)
    {
        int color[4];
        if (finale)
        {
            color[0] = 255;
            color[1] = 120;
            color[2] = 40;
            color[3] = 220;
            TE_SetupBeamRingPoint(pos, 24.0, RS_MA2_CB_FINALE_RADIUS,
                g_BeamSprite, g_HaloSprite, 0, 8, 0.45, 6.0, 0.0, color, 0, 0);
        }
        else
        {
            color[0] = 255;
            color[1] = 170;
            color[2] = 70;
            color[3] = 180;
            TE_SetupBeamRingPoint(pos, 12.0, primary ? 105.0 : 72.0,
                g_BeamSprite, g_HaloSprite, 0, 6, 0.2, primary ? 2.0 : 1.2, 0.0, color, 0, 0);
        }
        TE_SendToAll();
    }

    if (finale || primary)
    {
        TE_SetupSparks(pos, NULL_VECTOR, finale ? 4 : 2, finale ? 3 : 1);
        TE_SendToAll();
    }
}

public Action RS_MA2_CB_ImpactTimer(Handle timer, DataPack pack)
{
    pack.Reset();
    int client = GetClientOfUserId(pack.ReadCell());
    float baseDamage = pack.ReadFloat();
    int waveId = pack.ReadCell();
    int count = pack.ReadCell();
    bool finale = pack.ReadCell() != 0;
    bool heat = pack.ReadCell() != 0;
    bool lastWave = pack.ReadCell() != 0;
    float radius = pack.ReadFloat();
    float center[3], positions[RS_MA2_CB_MAX_SUBS][3];
    center[0] = pack.ReadFloat();
    center[1] = pack.ReadFloat();
    center[2] = pack.ReadFloat();
    for (int i = 0; i < RS_MA2_CB_MAX_SUBS; i++)
    {
        positions[i][0] = pack.ReadFloat();
        positions[i][1] = pack.ReadFloat();
        positions[i][2] = pack.ReadFloat();
    }

    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Stop;
    if (count < 1)
        count = 1;
    else if (count > RS_MA2_CB_MAX_SUBS)
        count = RS_MA2_CB_MAX_SUBS;

    if (finale)
    {
        EmitSoundToAll(SOUND_EXPLODE4, SOUND_FROM_WORLD, SNDCHAN_AUTO,
            SNDLEVEL_GUNFIRE, _, 1.0, _, _, center);
    }
    else
    {
        int soundChoice = GetRandomInt(1, 3);
        if (soundChoice == 1)
            EmitSoundToAll(SOUND_EXPLODE3, SOUND_FROM_WORLD, SNDCHAN_AUTO,
                SNDLEVEL_NORMAL, _, 0.8, _, _, center);
        else if (soundChoice == 2)
            EmitSoundToAll(SOUND_EXPLODE4, SOUND_FROM_WORLD, SNDCHAN_AUTO,
                SNDLEVEL_NORMAL, _, 0.8, _, _, center);
        else
            EmitSoundToAll(SOUND_EXPLODE5, SOUND_FROM_WORLD, SNDCHAN_AUTO,
                SNDLEVEL_NORMAL, _, 0.8, _, _, center);
    }

    RS_MA2_CBDamageTargets(client, positions, count, baseDamage,
        waveId, radius, finale, true, true);

    if (heat)
    {
        for (int i = 0; i < count; i++)
            RS_MA2_CB_SpawnParticle(positions[i], RS_MA2_CB_PARTICLE_HEAT, RS_MA2_CB_HEAT_LIFE);
        RS_MA2_CB_ScheduleHeat(client, positions, count,
            baseDamage * RS_MA2_CB_HEAT_FRACTION, radius);
    }

    if (lastWave)
    {
        RS_MA2_CB_StopMarker(client, true);
        g_bMA2_CBCommitted[client] = false;
        PrintToChat(client, "\x04[RS] \x03확산탄이 종료되었습니다.");
    }
    return Plugin_Stop;
}

void RS_MA2_CB_ScheduleHeat(int client, const float positions[][3], int count,
    float damage, float radius)
{
    for (int tick = 1; tick <= RS_MA2_CB_HEAT_TICKS; tick++)
        RS_MA2_CB_WriteHeatTimer(client, positions, count, damage, radius,
            RS_MA2_CB_HEAT_INTERVAL * float(tick));
}

void RS_MA2_CB_WriteHeatTimer(int client, const float positions[][3], int count,
    float damage, float radius, float delay)
{
    DataPack pack;
    CreateDataTimer(delay, RS_MA2_CB_HeatTimer, pack, TIMER_FLAG_NO_MAPCHANGE);
    pack.WriteCell(GetClientUserId(client));
    pack.WriteFloat(damage);
    pack.WriteCell(count);
    pack.WriteFloat(radius);
    for (int i = 0; i < RS_MA2_CB_MAX_SUBS; i++)
    {
        pack.WriteFloat(positions[i][0]);
        pack.WriteFloat(positions[i][1]);
        pack.WriteFloat(positions[i][2]);
    }
}

public Action RS_MA2_CB_HeatTimer(Handle timer, DataPack pack)
{
    pack.Reset();
    int client = GetClientOfUserId(pack.ReadCell());
    float damage = pack.ReadFloat();
    int count = pack.ReadCell();
    float radius = pack.ReadFloat();
    float positions[RS_MA2_CB_MAX_SUBS][3];
    for (int i = 0; i < RS_MA2_CB_MAX_SUBS; i++)
    {
        positions[i][0] = pack.ReadFloat();
        positions[i][1] = pack.ReadFloat();
        positions[i][2] = pack.ReadFloat();
    }

    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Stop;
    if (count < 1)
        count = 1;
    else if (count > RS_MA2_CB_MAX_SUBS)
        count = RS_MA2_CB_MAX_SUBS;

    RS_MA2_CBDamageTargets(client, positions, count, damage,
        0, radius, false, false, false);
    return Plugin_Stop;
}

bool RS_MA2_CB_BestMultiplier(const float positions[][3], int count,
    const float targetPos[3], float radius, bool finale, float &multiplier)
{
    float radiusSquared = radius * radius;
    float best = 0.0;
    for (int i = 0; i < count; i++)
    {
        float distanceSquared = GetVectorDistance(positions[i], targetPos, true);
        if (distanceSquared > radiusSquared)
            continue;

        float next = finale
            ? RS_MA2_CB_FINALE_MULTIPLIER
            : RS_MA2_CBGetDamageMultiplier(SquareRoot(distanceSquared));
        if (next > best)
            best = next;
    }

    multiplier = best;
    return best > 0.0;
}

void RS_MA2_CBDamageTargets(int attacker, const float positions[][3], int count,
    float damage, int waveId, float radius, bool finale, bool scaleByDistance, bool guardWave)
{
    float targetPos[3];
    for (int target = 1; target <= MaxClients; target++)
    {
        if (!IsClientInGame(target) || !IsPlayerAlive(target)
            || GetClientTeam(target) != TEAM_INFECTED || IsPlayerGhost(target))
            continue;
        if (guardWave && waveId > 0 && g_iMA2_CBHitWave[attacker][target] == waveId)
            continue;

        GetClientAbsOrigin(target, targetPos);
        targetPos[2] += 36.0;
        float multiplier;
        if (!RS_MA2_CB_BestMultiplier(positions, count, targetPos, radius, finale, multiplier))
            continue;

        if (guardWave && waveId > 0)
            g_iMA2_CBHitWave[attacker][target] = waveId;
        float targetDamage = scaleByDistance ? damage * multiplier : damage;
        SDKHooks_TakeDamage(target, attacker, attacker, targetDamage, DMG_BLAST);
    }

    RS_MA2_CBDamageClass(attacker, positions, count, damage, waveId, radius,
        finale, scaleByDistance, guardWave, "infected", 24.0);
    RS_MA2_CBDamageClass(attacker, positions, count, damage, waveId, radius,
        finale, scaleByDistance, guardWave, "witch", 36.0);
}

void RS_MA2_CBDamageClass(int attacker, const float positions[][3], int count,
    float damage, int waveId, float radius, bool finale, bool scaleByDistance,
    bool guardWave, const char[] classname, float height)
{
    int entity = -1;
    while ((entity = FindEntityByClassname(entity, classname)) != -1)
    {
        if (entity <= 0 || entity >= sizeof(g_iMA2_CBHitWave[]) || !IsValidEntity(entity)
            || GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
            continue;
        if (guardWave && waveId > 0 && g_iMA2_CBHitWave[attacker][entity] == waveId)
            continue;

        float targetPos[3];
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", targetPos);
        targetPos[2] += height;
        float multiplier;
        if (!RS_MA2_CB_BestMultiplier(positions, count, targetPos, radius, finale, multiplier))
            continue;

        if (guardWave && waveId > 0)
            g_iMA2_CBHitWave[attacker][entity] = waveId;
        float targetDamage = scaleByDistance ? damage * multiplier : damage;
        SDKHooks_TakeDamage(entity, attacker, attacker, targetDamage, DMG_BLAST);
    }
}

float RS_MA2_CBGetDamageMultiplier(float distance)
{
    if (distance <= RS_MA2_CB_CORE_RADIUS)
        return RS_MA2_CB_CORE_MULTIPLIER;

    float falloffRange = RS_MA2_CB_BLAST_RADIUS - RS_MA2_CB_CORE_RADIUS;
    if (falloffRange <= 0.0)
        return RS_MA2_CB_EDGE_MULTIPLIER;

    float span = (distance - RS_MA2_CB_CORE_RADIUS) / falloffRange;
    if (span > 1.0)
        span = 1.0;
    else if (span < 0.0)
        span = 0.0;
    return RS_MA2_CB_CORE_MULTIPLIER
        + (RS_MA2_CB_EDGE_MULTIPLIER - RS_MA2_CB_CORE_MULTIPLIER) * span;
}

void RS_MA2_CB_DrawZoneRing(const float pos[3], float radius)
{
    if (!g_BeamSprite || !g_HaloSprite || radius <= 0.0)
        return;

    int color[4] = {220, 40, 40, 190};
    float inner = radius * 0.2;
    if (inner < 12.0)
        inner = 12.0;
    TE_SetupBeamRingPoint(pos, inner, radius,
        g_BeamSprite, g_HaloSprite, 0, 10, RS_MA2_CB_RING_INTERVAL, 2.5, 0.0, color, 0, 0);
    TE_SendToAll();
}

void RS_MA2_CB_StartMarker(int client, const float pos[3], float radius)
{
    g_bMA2_CBMarkerActive[client] = true;
    g_flMA2_CBMarkerRadius[client] = radius;
    g_vMA2_CBMarkerPos[client][0] = pos[0];
    g_vMA2_CBMarkerPos[client][1] = pos[1];
    g_vMA2_CBMarkerPos[client][2] = pos[2];
    KillSkillTimer(g_hMA2_CBMarkerTimer[client]);
    g_hMA2_CBMarkerTimer[client] = CreateTimer(RS_MA2_CB_RING_INTERVAL,
        RS_MA2_CB_MarkerTimer, GetClientUserId(client),
        TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
    RS_MA2_CB_DrawZoneRing(pos, radius);
}

public Action RS_MA2_CB_MarkerTimer(Handle timer, int userid)
{
    int client = GetClientOfUserId(userid);
    if (client < 1 || client > MaxClients || !g_bMA2_CBMarkerActive[client])
    {
        if (client >= 1 && client <= MaxClients)
            g_hMA2_CBMarkerTimer[client] = INVALID_HANDLE;
        return Plugin_Stop;
    }

    RS_MA2_CB_DrawZoneRing(g_vMA2_CBMarkerPos[client], g_flMA2_CBMarkerRadius[client]);
    return Plugin_Continue;
}

void RS_MA2_CB_StopMarker(int client, bool clearFlare)
{
    if (client < 1 || client > MaxClients)
        return;

    g_bMA2_CBMarkerActive[client] = false;
    KillSkillTimer(g_hMA2_CBMarkerTimer[client]);
    if (clearFlare)
        RS_AirStrike_ClearFlare(client);
}
