#if defined _RS_SWORDMASTER_INCLUDED
    #endinput
#endif
#define _RS_SWORDMASTER_INCLUDED

// ============================================================
// RS_SwordMaster.inc
// 소드마스터 2차 - 번개검 (SM2_LSLv) 리워크
//
// 구조:
//   실제 근접 명중
//      -> ON/OFF 및 쿨타임 확인
//      -> 명중 대상을 시작으로 가까운 감염자에게 최대 2회 연쇄
//      -> 대상 파티클 및 무작위 전기 사운드
//
// 주의:
//   이 모듈은 메인 플러그인의 JD2 / SM2_LSLv / Str /
//   Intelligence / reincarnation 변수를 사용한다.
// ============================================================

#define RS_SM2_LS_MAX_TARGETS          3
#define RS_SM2_LS_MAX_LEVEL RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM2_LS_MAX_LEVEL)
#define RS_SM2_LS_CHAIN_RANGE RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_CHAIN_RANGE)
#define RS_SM2_LS_CHAIN_DAMAGE_MULT RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_CHAIN_FALLOFF)
#define RS_SM2_LS_COOLDOWN_BASE RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_COOLDOWN_BASE)
#define RS_SM2_LS_COOLDOWN_LV30 RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_COOLDOWN_AT_MAX)
#define RS_SM2_LS_HIT_EFFECT_DURATION  1.0
#define RS_SM2_LS_HAND_EFFECT_INTERVAL 0.20
#define RS_SM2_LS_HIT_PARTICLE         "electrical_arc_01_system"

#define RS_SM2_LS_COMMON_MULT RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_COMMON_MULT)
#define RS_SM2_LS_SPECIAL_MULT RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_SPECIAL_MULT)
#define RS_SM2_LS_TANK_MULT RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_TANK_MULT)

#define RS_SM2_LS_SUPPRESS_TIME        0.25
#define RS_SM_KATANA_SOUND             "rpgshop/clamed_katana.wav"

bool  g_RS_SM2_LSActive[MAXPLAYERS + 1];
float g_RS_SM2_LSNextTime[MAXPLAYERS + 1];
int   g_RS_SM2_LSHandParticleRef[MAXPLAYERS + 1];
float g_RS_SM2_LSHandEffectNextCheck[MAXPLAYERS + 1];

// SDKHooks_TakeDamage()로 발생한 번개검 피해가
// 기존 Event_Player_Hurt / Event_Infected_Hurt의
// 일반 무기 스탯 보정을 다시 받지 않도록 억제한다.
bool  g_RS_SM2_LSSuppressCommon[2049];
float g_RS_SM2_LSSuppressCommonUntil[2049];

bool  g_RS_SM2_LSSuppressPlayer[MAXPLAYERS + 1];
float g_RS_SM2_LSSuppressPlayerUntil[MAXPLAYERS + 1];
int   g_RS_SM2_LSSuppressPlayerAttacker[MAXPLAYERS + 1];

int   g_RS_SM2_LSSuppressCommonAttacker[2049];
bool  g_bRS_SMKatanaSoundReady;

void RS_SwordMaster_Init()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        g_RS_SM2_LSActive[i] = true;
        g_RS_SM2_LSNextTime[i] = 0.0;
        g_RS_SM2_LSHandParticleRef[i] = INVALID_ENT_REFERENCE;
        g_RS_SM2_LSHandEffectNextCheck[i] = 0.0;
        g_RS_SM2_LSSuppressPlayer[i] = false;
        g_RS_SM2_LSSuppressPlayerUntil[i] = 0.0;
        g_RS_SM2_LSSuppressPlayerAttacker[i] = 0;
    }

    for (int i = 0; i < sizeof(g_RS_SM2_LSSuppressCommon); i++)
    {
        g_RS_SM2_LSSuppressCommon[i] = false;
        g_RS_SM2_LSSuppressCommonUntil[i] = 0.0;
        g_RS_SM2_LSSuppressCommonAttacker[i] = 0;
    }

    RegConsoleCmd("lightningsword", RS_SwordMaster_CommandToggle);
    RegConsoleCmd("lsword", RS_SwordMaster_CommandToggle);
}

void RS_SwordMaster_Precache()
{
    PrecacheParticle(RS_SM2_LS_HIT_PARTICLE);

    PrecacheSound("buttons/blip2.wav", true);
    PrecacheSound("buttons/arena_switch_press_01.wav", true);
    PrecacheSound("buttons/arena_switch_press_02.wav", true);

    char sound[PLATFORM_MAX_PATH];
    for (int i = 1; i <= 9; i++)
    {
        Format(sound, sizeof(sound), "ambient/energy/zap%d.wav", i);
        PrecacheSound(sound, true);
    }

    PrecacheSound(RS_SM_KATANA_SOUND, true);
    g_bRS_SMKatanaSoundReady = IsSoundPrecached(RS_SM_KATANA_SOUND);
    if (!g_bRS_SMKatanaSoundReady)
    {
        LogError(
            "[RS] 카타나 지급 사운드 precache 실패: %s. 서버에 VPK가 마운트되어 있고 내부 경로를 확인하세요.",
            RS_SM_KATANA_SOUND
        );
    }
}

void RS_SwordMaster_ResetMap()
{
    for (int i = 1; i <= MaxClients; i++)
    {
        // 스킬 ON/OFF는 세션 상태로 취급한다.
        // 맵이 바뀌면 다시 기본값 ON으로 시작한다.
        g_RS_SM2_LSActive[i] = true;
        g_RS_SM2_LSNextTime[i] = 0.0;
        g_RS_SM2_LSHandParticleRef[i] = INVALID_ENT_REFERENCE;
        g_RS_SM2_LSHandEffectNextCheck[i] = 0.0;
    }

    for (int i = 0; i < sizeof(g_RS_SM2_LSSuppressCommon); i++)
    {
        g_RS_SM2_LSSuppressCommon[i] = false;
        g_RS_SM2_LSSuppressCommonUntil[i] = 0.0;
        g_RS_SM2_LSSuppressCommonAttacker[i] = 0;
    }

    for (int i = 1; i <= MaxClients; i++)
    {
        g_RS_SM2_LSSuppressPlayer[i] = false;
        g_RS_SM2_LSSuppressPlayerUntil[i] = 0.0;
        g_RS_SM2_LSSuppressPlayerAttacker[i] = 0;
    }
}

void RS_SwordMaster_GiveKatanaOnRoundStart()
{
    CreateTimer(
        1.5,
        RS_SwordMaster_RoundKatanaTimer,
        _,
        TIMER_FLAG_NO_MAPCHANGE
    );
}

public Action RS_SwordMaster_RoundKatanaTimer(Handle timer)
{
    for (int client = 1; client <= MaxClients; client++)
        RS_SwordMaster_TryGiveKatana(client);

    return Plugin_Stop;
}

void RS_SwordMaster_ScheduleKatana(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    CreateTimer(
        0.5,
        RS_SwordMaster_KatanaTimer,
        GetClientUserId(client),
        TIMER_FLAG_NO_MAPCHANGE
    );
}

public Action RS_SwordMaster_KatanaTimer(Handle timer, any userid)
{
    int client = GetClientOfUserId(userid);
    if (client > 0)
        RS_SwordMaster_TryGiveKatana(client);

    return Plugin_Stop;
}

void RS_SwordMaster_TryGiveKatana(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return;

    if (IsFakeClient(client) || !IsPlayerAlive(client))
        return;

    if (GetClientTeam(client) != TEAM_SURVIVOR || JD2[client] != 5)
        return;

    if (RS_SwordMaster_HasKatana(client))
        return;

    CheatCommand(client, "give", "katana");
    if (!g_bRS_SMKatanaSoundReady)
        return;

    EmitSoundToAll(RS_SM_KATANA_SOUND, client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);
}

bool RS_SwordMaster_HasKatana(int client)
{
    int weapon = GetPlayerWeaponSlot(client, 1);
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    if (!StrEqual(classname, "weapon_melee", false))
        return false;

    if (!HasEntProp(weapon, Prop_Data, "m_strMapSetScriptName"))
        return false;

    char scriptName[64];
    GetEntPropString(weapon, Prop_Data, "m_strMapSetScriptName", scriptName, sizeof(scriptName));
    return StrEqual(scriptName, "katana", false);
}

void RS_SwordMaster_ResetClient(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    RS_SwordMaster_ClearHandParticle(client);
    // 기본값: ON.
    // 스킬 레벨이 0이면 실제 발동하지 않는다.
    g_RS_SM2_LSActive[client] = true;
    g_RS_SM2_LSNextTime[client] = 0.0;
    g_RS_SM2_LSHandEffectNextCheck[client] = 0.0;
    g_RS_SM2_LSSuppressPlayer[client] = false;
    g_RS_SM2_LSSuppressPlayerUntil[client] = 0.0;
    g_RS_SM2_LSSuppressPlayerAttacker[client] = 0;
}

Action RS_SwordMaster_CommandToggle(int client, int args)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return Plugin_Handled;

    if (GetClientTeam(client) != TEAM_SURVIVOR || IsFakeClient(client))
        return Plugin_Handled;

    if (JD2[client] != 5)
    {
        PrintToChat(client, "\x04[RS]\x01 번개검은 소드마스터 2차 직업에서만 사용할 수 있습니다.");
        EmitSoundToClient(client,"buttons/blip2.wav");
        return Plugin_Handled;
    }

    if (SM2_LSLv[client] <= 0)
    {
        PrintToChat(client, "\x04[RS]\x01 번개검을 사용하려면 최소 1 레벨 이상이 필요합니다.");
        EmitSoundToClient(client,"buttons/blip2.wav");
        return Plugin_Handled;
    }

    g_RS_SM2_LSActive[client] = !g_RS_SM2_LSActive[client];
    RS_SwordMaster_UpdateHandParticle(client);

    if (g_RS_SM2_LSActive[client])
    {
        PrintToChat(client, "\x04[RS]\x03 번개검을 활성화하였습니다.");
        EmitSoundToClient(client,"buttons/arena_switch_press_01.wav");
    }
    else
    {
        PrintToChat(client, "\x04[RS]\x03 번개검을 비활성화하였습니다.");
        EmitSoundToClient(client,"buttons/arena_switch_press_02.wav");
    }

    return Plugin_Handled;
}

// 메인 플러그인의 weapon_fire에서 각성 번개검 전용으로 호출한다.
void RS_SwordMaster_OnWeaponFire(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    if (!IsClientInGame(client) || IsFakeClient(client))
        return;

    if (GetClientTeam(client) != TEAM_SURVIVOR)
        return;

    if (!IsPlayerAlive(client) || IsPlayerIncap(client))
        return;

    if (JD2[client] != 5)
        return;

    int level = SM2_LSLv[client];

    if (level <= 0)
        return;

    if (!g_RS_SM2_LSActive[client])
        return;

    if (!RS_SwordMaster_AttackerHoldsMelee(client))
        return;

    if (RS_Pride_IsLightningAwakened(client))
        RS_Pride_OnLightningSwordFire(client);
}

// 실제 근접 명중을 연쇄의 시작으로 삼아 허공 발동을 막는다.
void RS_SwordMaster_OnMeleeHit(int client, int firstTarget)
{
    if (client < 1 || client > MaxClients
        || !IsClientInGame(client) || IsFakeClient(client)
        || GetClientTeam(client) != TEAM_SURVIVOR
        || !IsPlayerAlive(client) || IsPlayerIncap(client)
        || JD2[client] != 5 || SM2_LSLv[client] <= 0
        || !g_RS_SM2_LSActive[client]
        || RS_Pride_IsLightningAwakened(client)
        || !RS_SwordMaster_IsMeleeHitTarget(firstTarget))
    {
        return;
    }

    if (!RS_SwordMaster_AttackerHoldsMelee(client))
        return;

    float now = GetGameTime();
    if (now < g_RS_SM2_LSNextTime[client])
        return;

    int level = SM2_LSLv[client];
    if (level > RS_SM2_LS_MAX_LEVEL)
        level = RS_SM2_LS_MAX_LEVEL;

    int targets[RS_SM2_LS_MAX_TARGETS];
    int targetCount = 1;
    targets[0] = firstTarget;
    int maxTargets = RS_SwordMaster_GetMaxTargets(level);
    int previousTarget = firstTarget;
    float previousPos[3];
    RS_SwordMaster_GetTargetPosition(previousTarget, previousPos);

    while (targetCount < maxTargets)
    {
        int nextTarget = RS_SwordMaster_FindNextChainTarget(
            client,
            previousTarget,
            previousPos,
            targets,
            targetCount
        );
        if (nextTarget == -1)
            break;

        targets[targetCount++] = nextTarget;
        previousTarget = nextTarget;
        RS_SwordMaster_GetTargetPosition(previousTarget, previousPos);
    }

    float cooldown = RS_Rebirth_ModifyCooldown(client, RS_SwordMaster_GetCooldown(level));
    g_RS_SM2_LSNextTime[client] = now + cooldown;
    float damage = RS_SwordMaster_GetBaseDamage(client, level);
    float chainMultiplier = 1.0;

    for (int i = 0; i < targetCount; i++)
    {
        float targetDamageMultiplier = chainMultiplier;
        chainMultiplier *= RS_SM2_LS_CHAIN_DAMAGE_MULT;

        RS_SwordMaster_CreateHitEffect(targets[i]);

        if (!RS_SwordMaster_IsValidTarget(targets[i]))
            continue;

        float finalDamage = damage;

        if (targets[i] <= MaxClients)
        {
            int zombieClass = GetEntProp(targets[i], Prop_Send, "m_zombieClass");

            if (zombieClass == ZC_TANK)
                finalDamage *= RS_SM2_LS_TANK_MULT;
            else
                finalDamage *= RS_SM2_LS_SPECIAL_MULT;
        }
        else
        {
            finalDamage *= RS_SM2_LS_COMMON_MULT;
        }

        finalDamage *= targetDamageMultiplier;
        int finalDamageInt = RoundToNearest(finalDamage);

        if (finalDamageInt < 1)
            finalDamageInt = 1;

        RS_SwordMaster_MarkSuppression(targets[i], client);

        // 피해와 시각효과를 완전히 분리한다.
        // DMG_GENERIC(0)만 쓰면 일부 대상에서 hurt 후속 처리가 빠질 수 있어
        // 전기+타격 타입으로 적용한다.
        int weapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);
        SDKHooks_TakeDamage(
            targets[i],
            client,
            client,
            float(finalDamageInt),
            DMG_SHOCK | DMG_CLUB,
            weapon,
            NULL_VECTOR,
            NULL_VECTOR
        );
    }

}

float RS_SwordMaster_GetBaseDamage(int client, int level)
{
    // 각성 전 번개검은 라인 클리어 용도로 사용
    //
    // 기본:
    //   스킬레벨 * 1
    float damage =
        float(level) * RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_DAMAGE_PER_LEVEL);

    if (damage < 1.0)
        damage = 1.0;

    return damage;
}

float RS_SwordMaster_GetCooldown(int level)
{
    if (level <= 0)
        return RS_SM2_LS_COOLDOWN_BASE;

    if (level >= RS_SM2_LS_MAX_LEVEL)
        return RS_SM2_LS_COOLDOWN_LV30;

    // Lv1 = 0.20 / Lv30 = 0.12에 가깝게 감소
    float cooldown =
        RS_SM2_LS_COOLDOWN_BASE
        - (float(level - 1) * RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_COOLDOWN_STEP));

    if (cooldown < RS_SM2_LS_COOLDOWN_LV30)
        cooldown = RS_SM2_LS_COOLDOWN_LV30;

    return cooldown;
}

int RS_SwordMaster_GetMaxTargets(int level)
{
    if (level <= 0)
        return 0;

    if (level > RS_SM2_LS_MAX_LEVEL)
        level = RS_SM2_LS_MAX_LEVEL;

    // Lv1~19: 명중 대상 + 1회 연쇄, Lv20~30: 최대 2회 연쇄.
    int cap = RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM2_LS_CHAIN_CAP);
    if (cap > RS_SM2_LS_MAX_TARGETS)
        cap = RS_SM2_LS_MAX_TARGETS;
    if (cap < 1)
        cap = 1;
    int low = RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM2_LS_CHAIN_LOW);
    if (low > cap)
        low = cap;
    return (level >= RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM2_LS_CHAIN_LEVEL)) ? cap : low;
}

// GetClientWeapon 문자열("weapon_melee")은 hurt 시점에 비어 있거나
// "melee"로만 들어오는 경우가 있어, 활성 무기 엔티티로 판정한다.
bool RS_SwordMaster_AttackerHoldsMelee(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;

    int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;

    char netclass[64];
    if (GetEntityNetClass(weapon, netclass, sizeof(netclass))
        && StrEqual(netclass, "CTerrorMeleeWeapon", false))
    {
        return true;
    }

    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "weapon_melee", false)
        || StrEqual(classname, "weapon_chainsaw", false);
}

// 근접 명중을 hurt 이벤트에 의존하지 않고 TakeDamage에서 처리한다.
// 화염/폭발만 있는 지속 피해는 제외한다.
void RS_SwordMaster_HandleDirectMeleeHit(int attacker, int target, bool isCommon, int damageType)
{
    if (attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker))
        return;

    if (IsFakeClient(attacker) || GetClientTeam(attacker) != TEAM_SURVIVOR)
        return;

    if (!RS_SwordMaster_AttackerHoldsMelee(attacker))
        return;

    if ((damageType & (DMG_BURN | DMG_SLOWBURN | DMG_BLAST)) != 0
        && (damageType & (DMG_CLUB | DMG_SLASH)) == 0)
    {
        return;
    }

    if (RS_SwordMaster_IsDamageSuppressed(target, attacker))
        return;

    // hurt 이벤트가 억제 경로에서 먼저 반환해도, 실제 근접 타격이면 피바라기를 적용한다.
    RS_SwordMaster_ApplyLifesteal(attacker, target, damageType, "");

    RS_SwordMaster_OnMeleeHit(attacker, target);

    if (RS_Pride_IsSwordMaster(attacker) && RS_Pride_IsEnabled(attacker))
        RS_Pride_RegisterMeleeSuccess(attacker, target, isCommon, false);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "infected", false) || StrEqual(classname, "witch", false))
        SDKHook(entity, SDKHook_OnTakeDamagePost, RS_SwordMaster_OnInfectedTakeDamagePost);
}

public void RS_SwordMaster_OnPlayerTakeDamagePost(
    int victim,
    int attacker,
    int inflictor,
    float damage,
    int damagetype
)
{
    if (damage <= 0.0 || victim < 1 || victim > MaxClients
        || RPG_IsBonusDamageActive(victim))
        return;

    if (!IsClientInGame(victim) || GetClientTeam(victim) != TEAM_INFECTED)
        return;

    RS_SwordMaster_HandleDirectMeleeHit(attacker, victim, false, damagetype);
}

public void RS_SwordMaster_OnInfectedTakeDamagePost(
    int victim,
    int attacker,
    int inflictor,
    float damage,
    int damagetype
)
{
    if (damage <= 0.0 || RPG_IsBonusDamageActive(victim)
        || RPG_IsBonusEntityDamageActive(victim))
        return;

    bool isCommon = true;
    if (victim > MaxClients && IsValidEntity(victim))
    {
        char classname[32];
        GetEntityClassname(victim, classname, sizeof(classname));
        isCommon = StrEqual(classname, "infected", false);
    }

    RS_SwordMaster_HandleDirectMeleeHit(attacker, victim, isCommon, damagetype);
}

bool RS_SwordMaster_IsValidTarget(int target)
{
    if (target < 1)
        return false;

    if (target <= MaxClients)
    {
        if (!IsClientInGame(target) || !IsPlayerAlive(target))
            return false;

        if (GetClientTeam(target) != TEAM_INFECTED)
            return false;

        if (GetEntProp(target, Prop_Send, "m_isGhost", 1))
            return false;

        return true;
    }

    if (!IsValidEntity(target))
        return false;

    char classname[32];
    GetEntityClassname(target, classname, sizeof(classname));

    return StrEqual(classname, "infected", false)
        && (!HasEntProp(target, Prop_Data, "m_iHealth")
            || GetEntProp(target, Prop_Data, "m_iHealth") > 0);
}

bool RS_SwordMaster_IsMeleeHitTarget(int target)
{
    if (target < 1)
        return false;

    if (target <= MaxClients)
    {
        return IsClientInGame(target)
            && GetClientTeam(target) == TEAM_INFECTED
            && !GetEntProp(target, Prop_Send, "m_isGhost", 1);
    }

    if (!IsValidEntity(target))
        return false;

    char classname[32];
    GetEntityClassname(target, classname, sizeof(classname));
    return StrEqual(classname, "infected", false);
}

void RS_SwordMaster_GetTargetPosition(int target, float position[3])
{
    if (target <= MaxClients)
    {
        GetClientAbsOrigin(target, position);
        position[2] += 40.0;
    }
    else
    {
        GetEntPropVector(target, Prop_Send, "m_vecOrigin", position);
        position[2] += 35.0;
    }
}

int RS_SwordMaster_FindNextChainTarget(
    int client,
    int sourceTarget,
    const float origin[3],
    int targets[RS_SM2_LS_MAX_TARGETS],
    int targetCount
)
{
    float maxDistanceSquared = RS_SM2_LS_CHAIN_RANGE * RS_SM2_LS_CHAIN_RANGE;
    float closestDistanceSquared = maxDistanceSquared;
    int closestTarget = -1;

    for (int candidate = 1; candidate <= MaxClients; candidate++)
    {
        if (candidate == client || !RS_SwordMaster_IsValidTarget(candidate))
            continue;

        bool alreadyHit = false;
        for (int i = 0; i < targetCount; i++)
        {
            if (targets[i] == candidate)
            {
                alreadyHit = true;
                break;
            }
        }
        if (alreadyHit)
            continue;

        float candidatePos[3];
        RS_SwordMaster_GetTargetPosition(candidate, candidatePos);
        float distanceSquared = GetVectorDistance(origin, candidatePos, true);
        if (distanceSquared < closestDistanceSquared)
        {
            if (!RS_SwordMaster_HasChainLineOfSight(
                sourceTarget,
                candidate,
                origin,
                candidatePos
            ))
            {
                continue;
            }

            closestDistanceSquared = distanceSquared;
            closestTarget = candidate;
        }
    }

    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "infected")) != -1)
    {
        if (!RS_SwordMaster_IsValidTarget(entity))
            continue;

        bool alreadyHit = false;
        for (int i = 0; i < targetCount; i++)
        {
            if (targets[i] == entity)
            {
                alreadyHit = true;
                break;
            }
        }
        if (alreadyHit)
            continue;

        float candidatePos[3];
        RS_SwordMaster_GetTargetPosition(entity, candidatePos);
        float distanceSquared = GetVectorDistance(origin, candidatePos, true);
        if (distanceSquared < closestDistanceSquared)
        {
            if (!RS_SwordMaster_HasChainLineOfSight(
                sourceTarget,
                entity,
                origin,
                candidatePos
            ))
            {
                continue;
            }

            closestDistanceSquared = distanceSquared;
            closestTarget = entity;
        }
    }

    return closestTarget;
}

bool RS_SwordMaster_HasChainLineOfSight(
    int sourceTarget,
    int candidate,
    const float startPos[3],
    const float endPos[3]
)
{
    Handle trace = TR_TraceRayFilterEx(
        startPos,
        endPos,
        MASK_SHOT,
        RayType_EndPoint,
        RS_SwordMaster_ChainTraceFilter,
        sourceTarget
    );

    if (trace == INVALID_HANDLE)
        return false;

    bool visible = !TR_DidHit(trace) || TR_GetEntityIndex(trace) == candidate;
    CloseHandle(trace);
    return visible;
}

public bool RS_SwordMaster_ChainTraceFilter(int entity, int contentsMask, any sourceTarget)
{
    return entity != sourceTarget;
}

void RS_SwordMaster_CreateHitEffect(int target)
{
    if (!RS_SwordMaster_IsMeleeHitTarget(target))
        return;

    float position[3];
    RS_SwordMaster_GetTargetPosition(target, position);

    int particle = CreateEntityByName("info_particle_system");
    if (particle > MaxClients)
    {
        DispatchKeyValue(particle, "effect_name", RS_SM2_LS_HIT_PARTICLE);
        DispatchSpawn(particle);
        ActivateEntity(particle);
        TeleportEntity(particle, position, NULL_VECTOR, NULL_VECTOR);
        AcceptEntityInput(particle, "Start");

        CreateTimer(
            RS_SM2_LS_HIT_EFFECT_DURATION,
            RS_SwordMaster_RemoveEntityTimer,
            EntIndexToEntRef(particle),
            TIMER_FLAG_NO_MAPCHANGE
        );
    }

    char sound[PLATFORM_MAX_PATH];
    Format(sound, sizeof(sound), "ambient/energy/zap%d.wav", GetRandomInt(1, 9));
    EmitAmbientSound(sound, position, target, SNDLEVEL_NORMAL);
}

void RS_SwordMaster_OnGameFrame(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    float now = GetGameTime();
    if (now < g_RS_SM2_LSHandEffectNextCheck[client])
        return;

    g_RS_SM2_LSHandEffectNextCheck[client] = now + RS_SM2_LS_HAND_EFFECT_INTERVAL;
    RS_SwordMaster_UpdateHandParticle(client);
}

void RS_SwordMaster_UpdateHandParticle(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    int particle = EntRefToEntIndex(g_RS_SM2_LSHandParticleRef[client]);
    bool shouldAttach = IsClientInGame(client)
        && IsPlayerAlive(client)
        && GetClientTeam(client) == TEAM_SURVIVOR
        && JD2[client] == 5
        && SM2_LSLv[client] > 0
        && g_RS_SM2_LSActive[client];

    if (shouldAttach)
        shouldAttach = RS_SwordMaster_AttackerHoldsMelee(client);

    if (!shouldAttach)
    {
        RS_SwordMaster_ClearHandParticle(client);
        return;
    }

    if (particle != INVALID_ENT_REFERENCE && IsValidEntity(particle))
        return;

    g_RS_SM2_LSHandParticleRef[client] = INVALID_ENT_REFERENCE;

    particle = CreateEntityByName("info_particle_system");
    if (particle <= MaxClients)
        return;

    DispatchKeyValue(particle, "effect_name", RS_SM2_LS_HIT_PARTICLE);
    DispatchSpawn(particle);
    ActivateEntity(particle);

    SetVariantString("!activator");
    AcceptEntityInput(particle, "SetParent", client, particle, 0);
    SetVariantString("weapon_hand_R");
    AcceptEntityInput(particle, "SetParentAttachment", client, particle, 0);
    AcceptEntityInput(particle, "Start");

    g_RS_SM2_LSHandParticleRef[client] = EntIndexToEntRef(particle);
}

void RS_SwordMaster_ClearHandParticle(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    int particle = EntRefToEntIndex(g_RS_SM2_LSHandParticleRef[client]);
    g_RS_SM2_LSHandParticleRef[client] = INVALID_ENT_REFERENCE;

    if (particle != INVALID_ENT_REFERENCE && IsValidEntity(particle))
    {
        AcceptEntityInput(particle, "Stop");
        AcceptEntityInput(particle, "Kill");
    }
}

public Action RS_SwordMaster_RemoveEntityTimer(Handle timer, any ref)
{
    int entity = EntRefToEntIndex(ref);
    if (entity != INVALID_ENT_REFERENCE && IsValidEntity(entity))
        RemoveEntity(entity);

    return Plugin_Stop;
}

// -----------------------------------------------------------------
// 기존 RPG 피해 이벤트에서 번개검 피해를 다시 보정하지 않도록 하는 함수.
// 메인 파일의 Event_Player_Hurt / Event_Infected_Hurt 초반에서 호출한다.
// -----------------------------------------------------------------

void RS_SwordMaster_MarkSuppression(int target, int attacker)
{
    float until = GetGameTime() + RS_SM2_LS_SUPPRESS_TIME;

    if (target <= MaxClients)
    {
        if (target >= 1)
        {
            g_RS_SM2_LSSuppressPlayer[target] = true;
            g_RS_SM2_LSSuppressPlayerUntil[target] = until;
            g_RS_SM2_LSSuppressPlayerAttacker[target] = attacker;
        }

        return;
    }

    if (target >= 1 && target < sizeof(g_RS_SM2_LSSuppressCommon))
    {
        g_RS_SM2_LSSuppressCommon[target] = true;
        g_RS_SM2_LSSuppressCommonUntil[target] = until;
        g_RS_SM2_LSSuppressCommonAttacker[target] = attacker;
    }
}

bool RS_SwordMaster_IsDamageSuppressed(int target, int attacker)
{
    if (target <= MaxClients)
    {
        return target >= 1
            && g_RS_SM2_LSSuppressPlayer[target]
            && g_RS_SM2_LSSuppressPlayerAttacker[target] == attacker
            && GetGameTime() <= g_RS_SM2_LSSuppressPlayerUntil[target];
    }

    return target >= 1
        && target < sizeof(g_RS_SM2_LSSuppressCommon)
        && g_RS_SM2_LSSuppressCommon[target]
        && g_RS_SM2_LSSuppressCommonAttacker[target] == attacker
        && GetGameTime() <= g_RS_SM2_LSSuppressCommonUntil[target];
}

bool RS_SwordMaster_ConsumePlayerSuppression(int client, int attacker)
{
    if (client < 1 || client > MaxClients)
        return false;

    if (!g_RS_SM2_LSSuppressPlayer[client])
        return false;

    if (g_RS_SM2_LSSuppressPlayerAttacker[client] != attacker)
        return false;

    if (GetGameTime() > g_RS_SM2_LSSuppressPlayerUntil[client])
    {
        g_RS_SM2_LSSuppressPlayer[client] = false;
        g_RS_SM2_LSSuppressPlayerUntil[client] = 0.0;
        g_RS_SM2_LSSuppressPlayerAttacker[client] = 0;
        return false;
    }

    g_RS_SM2_LSSuppressPlayer[client] = false;
    g_RS_SM2_LSSuppressPlayerUntil[client] = 0.0;
    g_RS_SM2_LSSuppressPlayerAttacker[client] = 0;

    return true;
}

bool RS_SwordMaster_ConsumeCommonSuppression(int entity, int attacker)
{
    if (entity < 1 || entity >= sizeof(g_RS_SM2_LSSuppressCommon))
        return false;

    if (!g_RS_SM2_LSSuppressCommon[entity])
        return false;

    if (g_RS_SM2_LSSuppressCommonAttacker[entity] != attacker)
        return false;

    if (GetGameTime() > g_RS_SM2_LSSuppressCommonUntil[entity])
    {
        g_RS_SM2_LSSuppressCommon[entity] = false;
        g_RS_SM2_LSSuppressCommonUntil[entity] = 0.0;
        g_RS_SM2_LSSuppressCommonAttacker[entity] = 0;
        return false;
    }

    g_RS_SM2_LSSuppressCommon[entity] = false;
    g_RS_SM2_LSSuppressCommonUntil[entity] = 0.0;
    g_RS_SM2_LSSuppressCommonAttacker[entity] = 0;

    return true;
}
