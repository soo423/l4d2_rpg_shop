#if defined _RS_MACHINE_GUN_INCLUDED
    // Prevent duplicate inclusion.
#else
#define _RS_MACHINE_GUN_INCLUDED

//============================================================
// RS_MachineGun.sp
// RPG_SHOP_Su_In.sp 전용 지능형 머신건 모듈
// SourceMod 1.12 / L4D2
//============================================================
// 이 파일은 RPG_SHOP_Su_In.sp에서 #include 하여 사용합니다.
// 실제 RPG 스탯 배열(Intelligence, Health, Str, TC1_MALv,
// TC2_SMLv)은 메인 플러그인에 존재해야 합니다.
//------------------------------------------------------------
// 감시 포탑
// - 설치 수: Lv.30에 1대, 5레벨마다 1대, 최대 5대
// - 연사 15발/초. 피해는 DPS를 15로 나눈 값이며 DPS 상한은 450입니다.
// - 탄약이 0발이 되면 발사를 멈추고 5초 뒤에 파괴합니다.
// - 특수 감염자(제압 중 우선) → 위치 해라스 → 그 외 특수 → 마녀 → 일반 감염자
//============================================================

//-------------------- 사용자 설정 ----------------------------
#define RSMG_MAX_COUNT             24
#define RSMG_MAX_PER_PLAYER RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_PER_PLAYER_MAX)
#define RSMG_REQUIRED_LEVEL RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_REQUIRED_LEVEL)
#define RSMG_DAMAGE_LEVEL RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_DAMAGE_LEVEL)
#define RSMG_DPS_BASE RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_DPS_BASE)
#define RSMG_DPS_PER_LEVEL RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_DPS_PER_LEVEL)
#define RSMG_DPS_PER_STR RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_DPS_PER_STR)
#define RSMG_MAX_DPS RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_MAX_DPS)
#define RSMG_DEFAULT_HEALTH RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_HEALTH_BASE)
#define RSMG_HEALTH_PER_LEVEL RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_HEALTH_PER_LEVEL)
#define RSMG_HEALTH_PER_INT RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_HEALTH_PER_INT)
#define RSMG_HEALTH_PER_REBIRTH RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_HEALTH_PER_REBIRTH)
#define RSMG_DEFAULT_AMMO RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_AMMO_BASE)
#define RSMG_AMMO_PER_SKILL RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_AMMO_PER_SKILL)
#define RSMG_AMMO_PER_CRAFT RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_AMMO_PER_CRAFT)
#define RSMG_AMMO_PER_REBIRTH RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_AMMO_PER_REBIRTH)
#define RSMG_SCAN_RANGE RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_SCAN_RANGE)
#define RSMG_FIRE_RATE RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_FIRE_RATE)
#define RSMG_LASER_INTERVAL        0.15
#define RSMG_LASER_LIFE            0.12
#define RSMG_LASER_WIDTH           0.35
#define RSMG_LASER_ALPHA           140
#define RSMG_EMPTY_LIFETIME RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_EMPTY_LIFETIME)
#define RSMG_COOLDOWN_BASE RS_Balance_Skill(RS_SK_TACTICIAN_TC2_SM_COOLDOWN_BASE)
#define RSMG_COMMON_LIMIT          100
#define RSMG_WITCH_LIMIT           4
#define RSMG_COMMON_TRACE_LIMIT    8

#define RSMG_SPAWN_OK              0
#define RSMG_SPAWN_DEAD            1
#define RSMG_SPAWN_LEVEL           2
#define RSMG_SPAWN_LIMIT           4
#define RSMG_SPAWN_GLOBAL          5
#define RSMG_SPAWN_POSITION        6

// L4D1 prop_minigun_l4d1 총구 위치 보정값
// 엔티티 Origin이 하부 기준점에 있어 실제 총구보다 낮게 표시되는 문제를 보정합니다.
#define RSMG_MUZZLE_FORWARD        25.0
#define RSMG_MUZZLE_UP             40.0

// 휴대와 탄약 보충은 사용하지 않습니다.
#define RSMG_AMMO_TYPE             0
#define RSMG_ALLOW_CARRY           0
#define RSMG_ALLOW_AMMO_REFILL     0

#define RSMG_STATE_NONE             0
#define RSMG_STATE_SCAN             1
#define RSMG_STATE_CARRY            2

#define RSMG_PARTICLE_MUZZLE_FLASH "weapon_muzzle_flash_autoshotgun"
#define RSMG_PARTICLE_WEAPON_TRACER "weapon_tracers_50cal"
#define RSMG_PARTICLE_BLOOD         "blood_impact_headshot_01"
#define RSMG_SOUND_IMPACT1          "physics/flesh/flesh_impact_bullet1.wav"
#define RSMG_SOUND_IMPACT2          "physics/concrete/concrete_impact_bullet1.wav"
#define RSMG_SOUND_FIRE             "weapons/50cal/50cal_shoot.wav"
#define RSMG_SOUND_DESTROY          "ambient/explosions/explode_1.wav"
#define RSMG_MODEL_GUN              "models/w_models/weapons/w_minigun.mdl"
#define RSMG_MODEL_GUN2             "models/w_models/weapons/w_minigun.mdl"

new RSMG_MachineCount;
new RSMG_SiList[MAXPLAYERS + 1];
new RSMG_SiCount;
new RSMG_CommonList[RSMG_COMMON_LIMIT];
new RSMG_CommonCount;
new RSMG_WitchList[RSMG_WITCH_LIMIT];
new RSMG_WitchCount;
new RSMG_PriorityWitch;
new RSMG_GunState[RSMG_MAX_COUNT];
new RSMG_Gun[RSMG_MAX_COUNT];
new RSMG_GunOwner[RSMG_MAX_COUNT];
new RSMG_GunUser[RSMG_MAX_COUNT];
new RSMG_GunEnemy[RSMG_MAX_COUNT];
new RSMG_GunTeam[RSMG_MAX_COUNT];
new RSMG_GunAmmo[RSMG_MAX_COUNT];
new RSMG_GunMaxAmmo[RSMG_MAX_COUNT];
new RSMG_GunCarrier[RSMG_MAX_COUNT];
new Float:RSMG_GunCarrierOrigin[RSMG_MAX_COUNT][3];
new Float:RSMG_GunCarrierAngle[RSMG_MAX_COUNT][3];
new Float:RSMG_GunFireTime[RSMG_MAX_COUNT];
new Float:RSMG_NextScanTime[RSMG_MAX_COUNT];
new Float:RSMG_NextLaserTime[RSMG_MAX_COUNT];
new Float:RSMG_NextStatusTime[RSMG_MAX_COUNT];
new Float:RSMG_GunEmptyAt[RSMG_MAX_COUNT];
new RSMG_GunScanIndex[RSMG_MAX_COUNT];
new Float:RSMG_GunHealth[RSMG_MAX_COUNT];
new Float:RSMG_GunDamage[RSMG_MAX_COUNT];
new RSMG_GunAmmoType[RSMG_MAX_COUNT];
new RSMG_GunType[RSMG_MAX_COUNT];
new bool:RSMG_Broken[RSMG_MAX_COUNT];
new Float:RSMG_LastTime[RSMG_MAX_COUNT];
new Float:RSMG_ScanTime;
new RSMG_Sprite;
new bool:RSMG_L4D2Version = true;
new Float:RSMG_FireInterval;
new Float:RSMG_PressTime[RSMG_MAX_COUNT];

//============================================================
// 초기화 / 외부에서 호출하는 함수
//============================================================
void RS_MachineGun_Init()
{
    RSMG_ResetAllState();

    HookEvent("player_bot_replace", RSMG_PlayerBotReplace);
    HookEvent("witch_harasser_set", RSMG_WitchHarasserSet);
    HookEvent("entity_shoved", RSMG_EntityShoved);
    HookEvent("player_use", RSMG_PlayerUse);
    HookEvent("round_start", RSMG_RoundReset);
    HookEvent("round_end", RSMG_RoundReset);
    HookEvent("finale_win", RSMG_RoundReset);
    HookEvent("mission_lost", RSMG_RoundReset);
    HookEvent("map_transition", RSMG_RoundReset);
}

// 0이면 설치 성공. 그 외에는 RSMG_SPAWN_* 사유입니다.
int RS_MachineGun_Spawn(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
        return RSMG_SPAWN_DEAD;

    if (TC2_SMLv[client] < RSMG_REQUIRED_LEVEL)
        return RSMG_SPAWN_LEVEL;

    if (RSMG_GetPlayerMachineCount(client) >= RSMG_GetTurretLimit(client))
        return RSMG_SPAWN_LIMIT;

    if (RSMG_MachineCount >= RSMG_MAX_COUNT)
        return RSMG_SPAWN_GLOBAL;

    if (!RSMG_CreateMachine(client, RSMG_GetDamage(client), RSMG_GetHealth(client), RSMG_GetAmmo(client)))
        return RSMG_SPAWN_POSITION;

    return RSMG_SPAWN_OK;
}

void RS_MachineGun_OnClientDisconnect(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    for (int i = RSMG_MachineCount - 1; i >= 0; i--)
    {
        if (RSMG_GunOwner[i] == client || RSMG_GunCarrier[i] == client)
            RSMG_DestroyMachine(i, false);
    }
}

//============================================================
// 이벤트
//============================================================

public Action RSMG_EntityShoved(Handle:event, const String:event_name[], bool:dontBroadcast)
{
    if (!RSMG_ALLOW_CARRY)
        return Plugin_Continue;

    new attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
    if (attacker > 0 && IsClientInGame(attacker) && GetClientTeam(attacker) == 2)
    {
        if (GetClientButtons(attacker) & IN_DUCK)
        {
            new gun = RSMG_GetMinigun(attacker);
            if (gun > 0)
                RSMG_StartCarry(attacker, gun);
        }
    }
    return Plugin_Continue;
}

public Action RSMG_PlayerUse(Handle:event, const String:event_name[], bool:dontBroadcast)
{
    if (!RSMG_ALLOW_AMMO_REFILL)
        return Plugin_Continue;

    new client = GetClientOfUserId(GetEventInt(event, "userid"));
    new ent = GetEventInt(event, "targetid");
    if (ent <= 0 || !IsValidEntity(ent))
        return Plugin_Continue;

    decl String:classname[64];
    GetEdictClassname(ent, classname, sizeof(classname));
    if (StrContains(classname, "ammo", false) >= 0)
    {
        new index = RSMG_FindCarryIndex(client);
        if (index >= 0)
        {
            new owner = RSMG_GunOwner[index];
            if (owner < 1 || !IsClientInGame(owner)) owner = client;
            RSMG_GunMaxAmmo[index] = RSMG_GetAmmo(owner);
            RSMG_GunAmmo[index] = RSMG_GunMaxAmmo[index];
            PrintHintText(client, "Machine gun ammo refilled: %d", RSMG_GunAmmo[index]);
        }
    }
    return Plugin_Continue;
}

public RSMG_PlayerBotReplace(Handle:event, const String:name[], bool:dontBroadcast)
{
    new client = GetClientOfUserId(GetEventInt(event, "player"));
    new bot = GetClientOfUserId(GetEventInt(event, "bot"));
    RSMG_StopClientCarry(client);
    RSMG_StopClientCarry(bot);
}

public RSMG_WitchHarasserSet(Handle:event, const String:name[], bool:dontBroadcast)
{
    new witch = GetEventInt(event, "witchid");
    if (RSMG_IsWitch(witch))
        RSMG_PriorityWitch = witch;
}

public RSMG_RoundReset(Handle:event, const String:name[], bool:dontBroadcast)
{
    RSMG_ResetAllState();
}

void RS_MachineGun_OnMapStart()
{
    PrecacheModel(RSMG_MODEL_GUN, true);
    PrecacheModel(RSMG_MODEL_GUN2, true);
    PrecacheSound(RSMG_SOUND_FIRE, true);
    PrecacheSound(RSMG_SOUND_DESTROY, true);
    PrecacheSound(RSMG_SOUND_IMPACT1, true);
    PrecacheSound(RSMG_SOUND_IMPACT2, true);
    RSMG_PrecacheParticle(RSMG_PARTICLE_MUZZLE_FLASH);
    RSMG_PrecacheParticle(RSMG_PARTICLE_WEAPON_TRACER);
    RSMG_PrecacheParticle(RSMG_PARTICLE_BLOOD);
    RSMG_Sprite = PrecacheModel("materials/sprites/laserbeam.vmt", true);
}

//============================================================
// 스탯 계산
//============================================================

int RSMG_GetTurretLimit(int client)
{
    if (client < 1 || client > MaxClients || TC2_SMLv[client] < RSMG_REQUIRED_LEVEL)
        return 0;

    int step = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_SM_LEVELS_PER_TURRET);
    if (step < 1)
        step = 1;
    int limit = 1 + ((TC2_SMLv[client] - RSMG_REQUIRED_LEVEL) / step);
    if (limit > RSMG_MAX_PER_PLAYER)
        limit = RSMG_MAX_PER_PLAYER;
    return limit;
}

float RSMG_GetCooldown(int client)
{
    int level = 0;
    if (client >= 1 && client <= MaxClients)
        level = TC2_SMLv[client];

    float cooldown = RSMG_COOLDOWN_BASE - float(level);
    if (cooldown < 0.0)
        cooldown = 0.0;
    return cooldown;
}

// 탄약. 포탑 레벨이 기본이고 탄약 제작과 환생은 보너스입니다.
int RSMG_GetAmmo(int client)
{
    if (client < 1 || client > MaxClients)
        return RSMG_DEFAULT_AMMO;

    int skillLevels = TC2_SMLv[client] - RSMG_REQUIRED_LEVEL;
    if (skillLevels < 0)
        skillLevels = 0;

    int ammo = RSMG_DEFAULT_AMMO
        + (skillLevels * RSMG_AMMO_PER_SKILL)
        + (TC1_MALv[client] * RSMG_AMMO_PER_CRAFT)
        + (reincarnation[client] * RSMG_AMMO_PER_REBIRTH);
    return (ammo < 1) ? 1 : ammo;
}

// 체력. 포탑 레벨이 기본이고 지능과 환생은 보너스입니다.
float RSMG_GetHealth(int client)
{
    float hp = RSMG_DEFAULT_HEALTH;
    if (client >= 1 && client <= MaxClients)
    {
        int skillLevels = TC2_SMLv[client] - RSMG_REQUIRED_LEVEL;
        if (skillLevels < 0)
            skillLevels = 0;
        hp += float(skillLevels) * RSMG_HEALTH_PER_LEVEL;
        hp += float(Intelligence[client]) * RSMG_HEALTH_PER_INT;
        hp += float(reincarnation[client]) * RSMG_HEALTH_PER_REBIRTH;
    }
    return (hp < 1.0) ? 1.0 : hp;
}

// Lv.30은 150 DPS. 이후 레벨당 10, 힘 1당 0.5. 상한 450.
// 실제 탄환 피해는 DPS / 연사(15)입니다.
float RSMG_GetDps(int client)
{
    float dps = RSMG_DPS_BASE;
    if (client >= 1 && client <= MaxClients)
    {
        int skillBonusLevels = TC2_SMLv[client] - RSMG_DAMAGE_LEVEL;
        if (skillBonusLevels > 0)
            dps += float(skillBonusLevels) * RSMG_DPS_PER_LEVEL;
        dps += float(Str[client]) * RSMG_DPS_PER_STR;
    }
    if (dps > RSMG_MAX_DPS)
        dps = RSMG_MAX_DPS;
    if (dps < RSMG_FIRE_RATE)
        dps = RSMG_FIRE_RATE;
    return dps;
}

float RSMG_GetDamage(int client)
{
    return RSMG_GetDps(client) / RSMG_FIRE_RATE;
}

//============================================================
// 기존 l4d_machine 핵심 코드
//============================================================
public bool:RSMG_TraceRayDontHitSelf(entity, mask, any:data)
{
    if (entity == data)
        return false;
    return true;
}

RSMG_SetVector(Float:target[3], Float:x, Float:y, Float:z)
{
    target[0] = x;
    target[1] = y;
    target[2] = z;
}

//============================================================
// 총구 좌표와 빔. 파티클 엔티티 대신 TE 빔만 사용합니다.
//============================================================
void RSMG_GetMuzzlePosition(int gun, Float:pos[3])
{
    if (gun <= 0 || !IsValidEntity(gun))
        return;

    decl Float:origin[3];
    decl Float:angles[3];
    decl Float:vecForward[3];
    decl Float:vecUp[3];

    GetEntPropVector(gun, Prop_Send, "m_vecOrigin", origin);
    GetEntPropVector(gun, Prop_Send, "m_angRotation", angles);
    GetAngleVectors(angles, vecForward, NULL_VECTOR, vecUp);

    // prop_minigun_l4d1의 Origin은 총구가 아니라 하부 기준점에 가까우므로
    // 포신 방향으로 전진 + 위쪽으로 이동하여 실제 총구 위치를 근사합니다.
    pos[0] = origin[0]
        + vecForward[0] * RSMG_MUZZLE_FORWARD
        + vecUp[0] * RSMG_MUZZLE_UP;

    pos[1] = origin[1]
        + vecForward[1] * RSMG_MUZZLE_FORWARD
        + vecUp[1] * RSMG_MUZZLE_UP;

    pos[2] = origin[2]
        + vecForward[2] * RSMG_MUZZLE_FORWARD
        + vecUp[2] * RSMG_MUZZLE_UP;
}

void RSMG_DrawBeam(const float start[3], const float end[3], const int color[4], float life, float width)
{
    if (RSMG_Sprite <= 0)
        return;

    TE_SetupBeamPoints(start, end, RSMG_Sprite, 0, 0, 0, life, width, width, 1, 0.0, color, 0);
    TE_SendToAll();
}

void RSMG_CreateLaserEffect(int gun, int enemy)
{
    if (gun <= 0 || enemy <= 0)
        return;

    if (!IsValidEntity(gun) || !IsValidEntity(enemy))
        return;

    float start[3];
    float end[3];
    int color[4];

    RSMG_GetMuzzlePosition(gun, start);
    GetEntPropVector(enemy, Prop_Send, "m_vecOrigin", end);
    end[2] += 35.0;

    color[0] = 50;
    color[1] = 205;
    color[2] = 50;
    color[3] = RSMG_LASER_ALPHA;
    RSMG_DrawBeam(start, end, color, RSMG_LASER_LIFE, RSMG_LASER_WIDTH);
}

void RSMG_PrecacheParticle(const char[] particlename)
{
    int particle = CreateEntityByName("info_particle_system");
    if (particle > 0 && IsValidEdict(particle))
    {
        DispatchKeyValue(particle, "effect_name", particlename);
        DispatchSpawn(particle);
        ActivateEntity(particle);
        AcceptEntityInput(particle, "start");
        RS_ScheduleDeleteParticle(particle, 0.01);
    }
}

void RSMG_ShowParticle(const float pos[3], const float ang[3], const char[] particlename, float time)
{
    int particle = CreateEntityByName("info_particle_system");
    if (particle <= 0 || !IsValidEdict(particle))
        return;

    DispatchKeyValue(particle, "effect_name", particlename);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    TeleportEntity(particle, pos, ang, NULL_VECTOR);
    AcceptEntityInput(particle, "start");
    RS_ScheduleDeleteParticle(particle, time);
}

void RSMG_ShowMuzzleFlash(const float pos[3], const float angle[3])
{
    int particle = CreateEntityByName("info_particle_system");
    if (particle <= 0 || !IsValidEdict(particle))
        return;

    DispatchKeyValue(particle, "effect_name", RSMG_PARTICLE_MUZZLE_FLASH);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    TeleportEntity(particle, pos, angle, NULL_VECTOR);
    AcceptEntityInput(particle, "start");
    RS_ScheduleDeleteParticle(particle, 0.01);
}

public Action RSMG_DeleteParticleTarget(Handle timer, any ref)
{
    int target = EntRefToEntIndex(ref);
    if (target == INVALID_ENT_REFERENCE || !IsValidEntity(target))
        return Plugin_Stop;

    char classname[64];
    GetEdictClassname(target, classname, sizeof(classname));
    if (StrEqual(classname, "info_particle_target", false) || StrEqual(classname, "info_target", false))
    {
        AcceptEntityInput(target, "stop");
        AcceptEntityInput(target, "kill");
        RemoveEdict(target);
    }
    return Plugin_Stop;
}

void RSMG_ShowTrack(const float pos[3], const float endpos[3])
{
    int target = CreateEntityByName(RSMG_L4D2Version ? "info_particle_target" : "info_target");
    if (target <= 0 || !IsValidEntity(target))
        return;

    char temp[32];
    Format(temp, sizeof(temp), "cptarget%d", target);
    DispatchKeyValue(target, "targetname", temp);
    TeleportEntity(target, endpos, NULL_VECTOR, NULL_VECTOR);
    ActivateEntity(target);

    int particle = CreateEntityByName("info_particle_system");
    if (particle <= 0 || !IsValidEdict(particle))
    {
        AcceptEntityInput(target, "kill");
        return;
    }

    DispatchKeyValue(particle, "effect_name", RSMG_PARTICLE_WEAPON_TRACER);
    DispatchKeyValue(particle, "cpoint1", temp);
    DispatchSpawn(particle);
    ActivateEntity(particle);
    TeleportEntity(particle, pos, NULL_VECTOR, NULL_VECTOR);
    AcceptEntityInput(particle, "start");
    CreateTimer(0.01, RSMG_DeleteParticleTarget, EntIndexToEntRef(target), TIMER_FLAG_NO_MAPCHANGE);
    RS_ScheduleDeleteParticle(particle, 0.01);
}

RSMG_ResetAllState()
{
    RSMG_MachineCount = 0;
    RSMG_ScanTime = 0.0;
    RSMG_PriorityWitch = 0;

    for (new i = 0; i < RSMG_MAX_COUNT; i++)
    {
        if (RSMG_Gun[i] > 0 && IsValidEntity(RSMG_Gun[i]))
        {
            SDKUnhook(RSMG_Gun[i], SDKHook_Think, RSMG_PreThinkGun);
            SDKUnhook(RSMG_Gun[i], SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);
            AcceptEntityInput(RSMG_Gun[i], "Kill");
        }

        RSMG_GunState[i] = RSMG_STATE_NONE;
        RSMG_GunOwner[i] = 0;
        RSMG_GunUser[i] = 0;
        RSMG_GunCarrier[i] = 0;
        RSMG_Gun[i] = 0;
        RSMG_GunEnemy[i] = 0;
        RSMG_NextScanTime[i] = 0.0;
        RSMG_NextLaserTime[i] = 0.0;
        RSMG_NextStatusTime[i] = 0.0;
        RSMG_GunEmptyAt[i] = 0.0;
        RSMG_GunAmmo[i] = 0;
        RSMG_GunMaxAmmo[i] = 0;
        RSMG_GunHealth[i] = 0.0;
        RSMG_GunDamage[i] = 0.0;
        RSMG_GunAmmoType[i] = 0;
        RSMG_GunType[i] = 0;
        RSMG_GunTeam[i] = 0;
        RSMG_GunScanIndex[i] = 0;
        RSMG_Broken[i] = false;
        RSMG_LastTime[i] = 0.0;
        RSMG_GunFireTime[i] = 0.0;
        RSMG_PressTime[i] = 0.0;
    }

    RSMG_ClearEnemys();
    RSMG_FireInterval = 1.0 / RSMG_FIRE_RATE;
}

bool RSMG_HasHealth(int entity)
{
    return entity > MaxClients
        && IsValidEntity(entity)
        && HasEntProp(entity, Prop_Data, "m_iHealth")
        && GetEntProp(entity, Prop_Data, "m_iHealth") > 0;
}

void RSMG_ScanEnemys()
{
    RSMG_SiCount = 0;
    for (int i = 1; i <= MaxClients; i++)
    {
        if (IsClientInGame(i) && IsPlayerAlive(i) && GetClientTeam(i) == 3)
            RSMG_SiList[RSMG_SiCount++] = i;
    }

    RSMG_CommonCount = 0;
    int ent = -1;
    while ((ent = FindEntityByClassname(ent, "infected")) != -1 && RSMG_CommonCount < RSMG_COMMON_LIMIT)
    {
        if (RSMG_HasHealth(ent))
            RSMG_CommonList[RSMG_CommonCount++] = ent;
    }

    RSMG_WitchCount = 0;
    ent = -1;
    while ((ent = FindEntityByClassname(ent, "witch")) != -1 && RSMG_WitchCount < RSMG_WITCH_LIMIT)
    {
        if (RSMG_HasHealth(ent))
            RSMG_WitchList[RSMG_WitchCount++] = ent;
    }

    if (!RSMG_IsWitch(RSMG_PriorityWitch) || !RSMG_HasHealth(RSMG_PriorityWitch))
        RSMG_PriorityWitch = 0;
}

void RSMG_ClearEnemys()
{
    RSMG_SiCount = 0;
    RSMG_CommonCount = 0;
    RSMG_WitchCount = 0;
    RSMG_PriorityWitch = 0;
}

RSMG_IsWitch(witch)
{
    if (witch > 0 && IsValidEdict(witch) && IsValidEntity(witch))
    {
        decl String:classname[32];
        GetEdictClassname(witch, classname, sizeof(classname));
        if (StrEqual(classname, "witch"))
        {
            return true;
        }
    }
    return false;
}

int RSMG_GetPlayerMachineCount(int client)
{
    int count = 0;
    if (client < 1 || client > MaxClients)
        return 0;

    for (int i = 0; i < RSMG_MachineCount; i++)
    {
        if (RSMG_GunState[i] != RSMG_STATE_NONE && RSMG_GunOwner[i] == client)
            count++;
    }
    return count;
}

void RSMG_DestroyMachine(int index, bool announce = true)
{
    if (index < 0 || index >= RSMG_MachineCount)
        return;
    if (RSMG_GunState[index] == RSMG_STATE_NONE || RSMG_Broken[index])
        return;

    int gun = RSMG_Gun[index];
    int owner = RSMG_GunOwner[index];
    RSMG_Broken[index] = true;

    if (gun > 0 && IsValidEntity(gun))
    {
        float pos[3];
        GetEntPropVector(gun, Prop_Send, "m_vecOrigin", pos);
        EmitSoundToAll(RSMG_SOUND_DESTROY, gun, SNDCHAN_AUTO, SNDLEVEL_NORMAL);
        TE_SetupExplosion(pos, RSMG_Sprite, 0.0, 1, 0, 100, 100);
        TE_SendToAll();
        SDKUnhook(gun, SDKHook_Think, RSMG_PreThinkGun);
        SDKUnhook(gun, SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);
        AcceptEntityInput(gun, "Kill");
    }

    if (announce && owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
        PrintToChat(owner, "\x04[RS]\x03 감시 포탑이 파괴되었습니다.");

    RSMG_RemoveMachine(index);
}

bool RSMG_CreateMachine(client, Float:damage, Float:health, ammo)
{
    if (RSMG_MachineCount >= RSMG_MAX_COUNT)
        return false;
    if (RSMG_GetPlayerMachineCount(client) >= RSMG_GetTurretLimit(client))
        return false;
    if (!IsClientInGame(client) || !IsPlayerAlive(client))
        return false;

    float placeOrigin[3];
    float placeAngles[3];
    if (!RSMG_FindPlacement(client, placeOrigin, placeAngles))
        return false;

    new index = RSMG_MachineCount;
    new gunType = 0; // L4D1 미니건만 사용. L4D2 50cal은 사용하지 않습니다.
    new gun = RSMG_SpawnMiniGun(index, gunType, placeOrigin, placeAngles);
    if (gun <= 0 || !IsValidEntity(gun))
        return false;

    RSMG_Gun[index] = gun;
    RSMG_GunState[index] = RSMG_STATE_SCAN;
    RSMG_LastTime[index] = GetEngineTime();
    RSMG_Broken[index] = false;
    RSMG_GunScanIndex[index] = 0;
    RSMG_GunEnemy[index] = 0;
    RSMG_GunFireTime[index] = 0.0;
    RSMG_NextScanTime[index] = 0.0;
    RSMG_NextLaserTime[index] = 0.0;
    RSMG_NextStatusTime[index] = 0.0;
    RSMG_GunEmptyAt[index] = 0.0;
    RSMG_GunOwner[index] = client;
    RSMG_GunUser[index] = client;
    RSMG_GunCarrier[index] = 0;
    RSMG_GunTeam[index] = 2;
    RSMG_GunAmmo[index] = ammo;
    RSMG_GunMaxAmmo[index] = ammo;
    RSMG_GunAmmoType[index] = RSMG_AMMO_TYPE;
    RSMG_GunDamage[index] = damage;
    RSMG_GunHealth[index] = health;
    RSMG_GunType[index] = gunType;
    RSMG_PressTime[index] = 0.0;

    SDKUnhook(gun, SDKHook_Think, RSMG_PreThinkGun);
    SDKHook(gun, SDKHook_Think, RSMG_PreThinkGun);
    SDKUnhook(gun, SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);
    SDKHook(gun, SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);

    if (RSMG_MachineCount == 0)
        RSMG_ScanEnemys();

    RSMG_MachineCount++;
    return true;
}

RSMG_RemoveMachine(index)
{
    if (RSMG_GunState[index] == RSMG_STATE_NONE)
        return;

    RSMG_GunState[index] = RSMG_STATE_NONE;
    SDKUnhook(RSMG_Gun[index], SDKHook_Think, RSMG_PreThinkGun);
    SDKUnhook(RSMG_Gun[index], SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);

    if (RSMG_Gun[index] > 0 && IsValidEdict(RSMG_Gun[index]) && IsValidEntity(RSMG_Gun[index]))
        AcceptEntityInput(RSMG_Gun[index], "Kill");

    RSMG_Gun[index] = 0;

    // 마지막 슬롯을 현재 인덱스로 이동 (O(1) 제거).
    if (RSMG_MachineCount > 1 && index != RSMG_MachineCount - 1)
    {
        new last = RSMG_MachineCount - 1;

        RSMG_Gun[index] = RSMG_Gun[last];
        RSMG_GunState[index] = RSMG_GunState[last];
        RSMG_LastTime[index] = RSMG_LastTime[last];
        RSMG_Broken[index] = RSMG_Broken[last];
        RSMG_GunScanIndex[index] = RSMG_GunScanIndex[last];
        RSMG_NextScanTime[index] = RSMG_NextScanTime[last];
        RSMG_NextLaserTime[index] = RSMG_NextLaserTime[last];
        RSMG_NextStatusTime[index] = RSMG_NextStatusTime[last];
        RSMG_GunEmptyAt[index] = RSMG_GunEmptyAt[last];
        RSMG_GunEnemy[index] = RSMG_GunEnemy[last];
        RSMG_GunFireTime[index] = RSMG_GunFireTime[last];
        RSMG_GunOwner[index] = RSMG_GunOwner[last];
        RSMG_GunUser[index] = RSMG_GunUser[last];
        RSMG_GunCarrier[index] = RSMG_GunCarrier[last];
        RSMG_GunAmmo[index] = RSMG_GunAmmo[last];
        RSMG_GunMaxAmmo[index] = RSMG_GunMaxAmmo[last];
        RSMG_GunHealth[index] = RSMG_GunHealth[last];
        RSMG_GunDamage[index] = RSMG_GunDamage[last];
        RSMG_GunAmmoType[index] = RSMG_GunAmmoType[last];
        RSMG_GunTeam[index] = RSMG_GunTeam[last];
        RSMG_GunType[index] = RSMG_GunType[last];
        RSMG_PressTime[index] = RSMG_PressTime[last];
    }

    RSMG_MachineCount--;
    if (RSMG_MachineCount < 0)
        RSMG_MachineCount = 0;
}

bool RSMG_FindPlacement(int client, float origin[3], float angles[3])
{
    float direction[3];
    GetClientAbsOrigin(client, origin);
    GetClientEyeAngles(client, angles);
    GetAngleVectors(angles, direction, NULL_VECTOR, NULL_VECTOR);
    origin[0] += direction[0] * 45.0;
    origin[1] += direction[1] * 45.0;
    origin[2] += direction[2] * 1.0;
    angles[0] = 0.0;
    angles[2] = 0.0;
    return true;
}

/* code from  "Movable Machine Gun", author = "hihi1210" */
int RSMG_SpawnMiniGun(int index, int type, const float placeOrigin[3], const float placeAngles[3])
{
    int gun = 0;

    if (RSMG_L4D2Version)
    {
        if (type == 0)
        {
            gun = CreateEntityByName("prop_minigun_l4d1");
            if (gun <= 0)
                return 0;
            SetEntityModel(gun, RSMG_MODEL_GUN);
            RSMG_GunType[index] = 0;
        }
        else if (type == 1)
        {
            gun = CreateEntityByName("prop_minigun");
            if (gun <= 0)
                return 0;
            SetEntityModel(gun, RSMG_MODEL_GUN2);
            RSMG_GunType[index] = 1;
        }
    }
    else
    {
        gun = CreateEntityByName("prop_minigun");
        if (gun <= 0)
            return 0;
        SetEntityModel(gun, RSMG_MODEL_GUN);
        RSMG_GunType[index] = 0;
    }

    DispatchSpawn(gun);
    DispatchKeyValueVector(gun, "Angles", placeAngles);
    TeleportEntity(gun, placeOrigin, placeAngles, NULL_VECTOR);

    SetEntProp(gun, Prop_Send, "m_iTeamNum", 2);
    RSMG_SetColor(gun, 2);

    return gun;
}

RSMG_SetColor(gun, team)
{
    if (!RSMG_L4D2Version)
        return;

    SetEntProp(gun, Prop_Send, "m_iGlowType", 3);
    SetEntProp(gun, Prop_Send, "m_nGlowRange", 0);
    SetEntProp(gun, Prop_Send, "m_nGlowRangeMin", 1);

    new red = 0;
    new gree = 0;
    new blue = 0;
    if (team == 3)
    {
        red = 200;
        gree = 0;
        blue = 0;
    }
    else
    {
        red = 0;
        gree = 100;
        blue = 0;
    }
    SetEntProp(gun, Prop_Send, "m_glowColorOverride", red + (gree * 256) + (blue * 65536));
}

RSMG_PutMiniGun(gun, Float:VecOrigin[3], Float:VecAngles[3])
{
    new Float:VecDirection[3];

    GetAngleVectors(VecAngles, VecDirection, NULL_VECTOR, NULL_VECTOR);
    VecOrigin[0] += VecDirection[0] * 45;
    VecOrigin[1] += VecDirection[1] * 45;
    VecOrigin[2] += VecDirection[2] * 1;
    VecAngles[0] = 0.0;
    VecAngles[2] = 0.0;
    DispatchKeyValueVector(gun, "Angles", VecAngles);
    TeleportEntity(gun, VecOrigin, NULL_VECTOR, NULL_VECTOR);

    if (RSMG_L4D2Version)
    {
        SetEntProp(gun, Prop_Send, "m_iGlowType", 3);
        SetEntProp(gun, Prop_Send, "m_nGlowRange", 0);
        SetEntProp(gun, Prop_Send, "m_glowColorOverride", 1);
    }
    return gun;
}

RSMG_FindGunIndex(gun)
{
    new index = -1;
    for (new i = 0; i < RSMG_MachineCount; i++)
    {
        if (RSMG_Gun[i] == gun)
        {
            index = i;
            break;
        }
    }
    return index;
}

RSMG_GetMinigun(client)
{
    for (new i = 0; i < RSMG_MachineCount; i++)
    {
        if ((RSMG_GunOwner[i] == client || RSMG_GunCarrier[i] == client)
            && RSMG_Gun[i] > 0 && IsValidEntity(RSMG_Gun[i]))
            return RSMG_Gun[i];
    }
    return 0;
}

RSMG_FindCarryIndex(client)
{
    new index = -1;
    for (new i = 0; i < RSMG_MachineCount; i++)
    {
        if (RSMG_GunCarrier[i] == client)
        {
            index = i;
            break;
        }
    }
    return index;
}

RSMG_StartCarry(client, gun)
{
    if (RSMG_FindCarryIndex(client) >= 0)
        return;

    new index = RSMG_FindGunIndex(gun);
    if (index >= 0)
    {
        if (RSMG_GunCarrier[index] > 0)
            return;

        // ALLOW_CARRY == 2 일 때만 소유자 제한 (현재 설정은 0이므로 미사용)
        if (RSMG_ALLOW_CARRY == 2)
        {
            new owner = RSMG_GunOwner[index];
            if (owner > 0 && IsClientInGame(owner) && IsPlayerAlive(owner))
            {
                if (owner != client)
                {
                    PrintHintText(client, "You can not pick up %N 's machine", owner);
                    return;
                }
            }
            else
            {
                RSMG_GunOwner[index] = client;
            }
        }

        RSMG_GunCarrier[index] = client;
        SetEntProp(gun, Prop_Send, "m_CollisionGroup", 2);
        SetEntProp(gun, Prop_Send, "m_firing", 0);

        new Float:ang[3];
        RSMG_SetVector(ang, 0.0, 0.0, 90.0);
        new Float:pos[3];
        RSMG_SetVector(pos, -5.0, 20.0, 0.0);

        if (GetClientTeam(client) == 2)
            RSMG_AttachEnt(client, gun, "medkit", pos, ang);
        else
            RSMG_AttachEnt(client, gun, "medkit", pos, ang);

        RSMG_PressTime[index] = 0.0;
        RSMG_GunState[index] = RSMG_STATE_CARRY;
        RSMG_GunUser[index] = client;
        RSMG_GunHealth[index] = RSMG_GetHealth(client);

        SDKUnhook(RSMG_Gun[index], SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);

        RSMG_GunTeam[index] = 2;
        RSMG_SetColor(RSMG_Gun[index], 2);

        if (RSMG_GunAmmo[index] > 0)
            PrintHintText(client, "Machine gun's ammo: %d ", RSMG_GunAmmo[index]);
        else
            PrintHintText(client, "Your machine is out of ammo, please refill");
    }
}

RSMG_StopClientCarry(client)
{
    if (client <= 0)
        return;

    new index = RSMG_FindCarryIndex(client);
    if (index >= 0)
        RSMG_StopCarry(index);
}

RSMG_StopCarry(index)
{
    if (RSMG_GunCarrier[index] > 0)
    {
        RSMG_GunCarrier[index] = 0;
        AcceptEntityInput(RSMG_Gun[index], "ClearParent");
        RSMG_PutMiniGun(RSMG_Gun[index], RSMG_GunCarrierOrigin[index], RSMG_GunCarrierAngle[index]);
        SetEntProp(RSMG_Gun[index], Prop_Send, "m_CollisionGroup", 0);

        RSMG_GunState[index] = RSMG_STATE_SCAN;
        RSMG_Broken[index] = false;
        RSMG_GunEnemy[index] = 0;
        RSMG_GunScanIndex[index] = 0;
        RSMG_GunTeam[index] = 2;
        SDKHook(RSMG_Gun[index], SDKHook_OnTakeDamagePost, RSMG_OnTakeDamagePost);
        RSMG_SetColor(RSMG_Gun[index], 2);
    }
}

RSMG_Carrying(index, Float:intervual)
{
    new client = RSMG_GunCarrier[index];
    new button = GetClientButtons(client);
    GetClientAbsOrigin(client, RSMG_GunCarrierOrigin[index]);
    GetClientEyeAngles(client, RSMG_GunCarrierAngle[index]);

    if (button & IN_USE)
    {
        RSMG_PressTime[index] += intervual;
        if (RSMG_PressTime[index] > 0.5)
        {
            if (GetEntityFlags(client) & FL_ONGROUND)
                RSMG_StopCarry(index);
        }
    }
    else
    {
        RSMG_PressTime[index] = 0.0;
    }
}

RSMG_AttachEnt(owner, ent, String:positon[] = "medkit", Float:pos[3] = NULL_VECTOR, Float:ang[3] = NULL_VECTOR)
{
    decl String:tname[60];
    Format(tname, sizeof(tname), "target%d", owner);
    DispatchKeyValue(owner, "targetname", tname);
    DispatchKeyValue(ent, "parentname", tname);

    SetVariantString(tname);
    AcceptEntityInput(ent, "SetParent", ent, ent, 0);

    if (strlen(positon) != 0)
    {
        SetVariantString(positon);
        AcceptEntityInput(ent, "SetParentAttachment");
    }
    TeleportEntity(ent, pos, ang, NULL_VECTOR);
}

public RSMG_PreThinkGun(gun)
{
    new index = RSMG_FindGunIndex(gun);
    if (index != -1)
    {
        new Float:time = GetEngineTime();
        new Float:intervual = time - RSMG_LastTime[index];
        RSMG_LastTime[index] = time;

        if (RSMG_GunState[index] == RSMG_STATE_SCAN)
        {
            RSMG_TryShowStatus(index, time);
            RSMG_ScanAndShotEnemy(index, time, intervual);
        }
        else if (RSMG_GunState[index] == RSMG_STATE_CARRY)
        {
            new carrier = RSMG_GunCarrier[index];
            if (IsClientInGame(carrier) && IsPlayerAlive(carrier) && !IsFakeClient(carrier))
            {
                RSMG_Carrying(index, intervual);
            }
            else
            {
                RSMG_StopCarry(index);
            }
        }
    }
}

public RSMG_OnTakeDamagePost(victim, attacker, inflictor, Float:damage, damagetype)
{
    new index = RSMG_FindGunIndex(victim);
    if (index < 0 || RSMG_GunState[index] == RSMG_STATE_CARRY || damage <= 0.0)
        return;

    // 화염 및 화상 지속 피해는 포탑 내구도에서 제외합니다.
    if (damagetype & (DMG_BURN | DMG_SLOWBURN))
        return;

    // Friendly fire no longer changes the machine's allegiance.
    // The old betray-chance mechanic has been completely removed.
    RSMG_GunHealth[index] -= damage;
    if (RSMG_GunHealth[index] < 0.0)
        RSMG_GunHealth[index] = 0.0;

    if (RSMG_GunHealth[index] <= 0.0)
        RSMG_DestroyMachine(index, true);
}

void RSMG_TryShowStatus(int index, float time)
{
    int owner = RSMG_GunOwner[index];
    if (owner < 1 || owner > MaxClients || !IsClientInGame(owner) || !IsPlayerAlive(owner))
        return;
    if (time < RSMG_NextStatusTime[index])
        return;

    int gun = RSMG_Gun[index];
    if (gun <= 0 || !IsValidEntity(gun))
        return;

    float eye[3];
    float eyeAngles[3];
    float aimDirection[3];
    float gunPos[3];
    float toGun[3];
    GetClientEyePosition(owner, eye);
    GetClientEyeAngles(owner, eyeAngles);
    GetAngleVectors(eyeAngles, aimDirection, NULL_VECTOR, NULL_VECTOR);
    GetEntPropVector(gun, Prop_Send, "m_vecOrigin", gunPos);
    SubtractVectors(gunPos, eye, toGun);
    float distance = GetVectorLength(toGun);
    if (distance > 280.0 || distance < 1.0)
        return;

    NormalizeVector(toGun, toGun);
    if (GetVectorDotProduct(aimDirection, toGun) < 0.90)
        return;

    RSMG_NextStatusTime[index] = time + 0.50;
    if (RSMG_GunEmptyAt[index] > 0.0)
    {
        int remain = RoundToCeil(RSMG_GunEmptyAt[index] - time);
        if (remain < 0)
            remain = 0;
        //PrintHintText(owner, "%N의 감시 포탑 %d초 후 파괴됩니다.", owner, remain);
        return;
    }

    PrintHintText(owner, "%N님의 감시 포탑: 체력 %d | 탄약 %d",
        owner, RoundFloat(RSMG_GunHealth[index]), RSMG_GunAmmo[index]);
}

void RSMG_BeginEmpty(int index, float time)
{
    if (RSMG_GunEmptyAt[index] > 0.0)
        return;

    RSMG_GunEmptyAt[index] = time + RSMG_EMPTY_LIFETIME;
    int owner = RSMG_GunOwner[index];
    if (owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
        PrintToChat(owner, "\x04[RS]\x03 감시 포탑의 탄약이 떨어졌습니다. 5초 후 파괴됩니다.");
}

bool RSMG_IsPinnedSpecial(int client)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client))
        return false;

    if (HasEntProp(client, Prop_Send, "m_tongueVictim")
        && GetEntPropEnt(client, Prop_Send, "m_tongueVictim") > 0)
        return true;
    if (HasEntProp(client, Prop_Send, "m_pounceVictim")
        && GetEntPropEnt(client, Prop_Send, "m_pounceVictim") > 0)
        return true;
    if (HasEntProp(client, Prop_Send, "m_jockeyVictim")
        && GetEntPropEnt(client, Prop_Send, "m_jockeyVictim") > 0)
        return true;
    if (HasEntProp(client, Prop_Send, "m_pummelVictim")
        && GetEntPropEnt(client, Prop_Send, "m_pummelVictim") > 0)
        return true;
    if (HasEntProp(client, Prop_Send, "m_carryVictim")
        && GetEntPropEnt(client, Prop_Send, "m_carryVictim") > 0)
        return true;
    return false;
}

int RSMG_ConsiderVisible(int gun, const float gunPos[3], int entity, int team, float &bestDistance, bool requirePin, bool rejectPin)
{
    if (entity <= 0 || !RSMG_IsValidEnemy(entity, team))
        return 0;
    if (entity <= MaxClients)
    {
        bool pinned = RSMG_IsPinnedSpecial(entity);
        if (requirePin && !pinned)
            return 0;
        if (rejectPin && pinned)
            return 0;
    }

    float entityPos[3];
    GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entityPos);
    entityPos[2] += 35.0;
    float distance = GetVectorDistance(gunPos, entityPos);
    if (distance > RSMG_SCAN_RANGE || distance >= bestDistance)
        return 0;

    float hitPos[3];
    float angle[3];
    int visible = RSMG_IsEnemyVisible(gun, entity, gunPos, hitPos, angle, team);
    if (visible <= 0)
        return 0;

    bestDistance = distance;
    return visible;
}

int RSMG_PickFromList(int gun, const float gunPos[3], const int[] list, int count, int team, bool requirePin, bool rejectPin)
{
    int best = 0;
    float bestDistance = RSMG_SCAN_RANGE + 1.0;
    for (int i = 0; i < count; i++)
    {
        int visible = RSMG_ConsiderVisible(gun, gunPos, list[i], team, bestDistance, requirePin, rejectPin);
        if (visible > 0)
            best = visible;
    }
    return best;
}

int RSMG_PickNearestCommon(int gun, const float gunPos[3], int team)
{
    int picked[RSMG_COMMON_TRACE_LIMIT];
    float pickedDistance[RSMG_COMMON_TRACE_LIMIT];
    int pickedCount = 0;

    for (int i = 0; i < RSMG_CommonCount; i++)
    {
        int entity = RSMG_CommonList[i];
        if (!RSMG_HasHealth(entity))
            continue;

        float entityPos[3];
        GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entityPos);
        float distance = GetVectorDistance(gunPos, entityPos);
        if (distance > RSMG_SCAN_RANGE)
            continue;

        if (pickedCount < RSMG_COMMON_TRACE_LIMIT)
        {
            int slot = pickedCount;
            while (slot > 0 && distance < pickedDistance[slot - 1])
            {
                picked[slot] = picked[slot - 1];
                pickedDistance[slot] = pickedDistance[slot - 1];
                slot--;
            }
            picked[slot] = entity;
            pickedDistance[slot] = distance;
            pickedCount++;
            continue;
        }

        if (distance >= pickedDistance[RSMG_COMMON_TRACE_LIMIT - 1])
            continue;

        int slot = RSMG_COMMON_TRACE_LIMIT - 1;
        while (slot > 0 && distance < pickedDistance[slot - 1])
        {
            picked[slot] = picked[slot - 1];
            pickedDistance[slot] = pickedDistance[slot - 1];
            slot--;
        }
        picked[slot] = entity;
        pickedDistance[slot] = distance;
    }

    for (int i = 0; i < pickedCount; i++)
    {
        float hitPos[3];
        float angle[3];
        int visible = RSMG_IsEnemyVisible(gun, picked[i], gunPos, hitPos, angle, team);
        if (visible > 0)
            return visible;
    }
    return 0;
}

int RSMG_SelectTarget(int gun, int team)
{
    float gunPos[3];
    RSMG_GetMuzzlePosition(gun, gunPos);

    int target = RSMG_PickFromList(gun, gunPos, RSMG_SiList, RSMG_SiCount, team, true, false);
    if (target > 0)
        return target;

    if (RSMG_PriorityWitch > 0)
    {
        float unused = RSMG_SCAN_RANGE + 1.0;
        target = RSMG_ConsiderVisible(gun, gunPos, RSMG_PriorityWitch, team, unused, false, false);
        if (target > 0)
            return target;
    }

    target = RSMG_PickFromList(gun, gunPos, RSMG_SiList, RSMG_SiCount, team, false, true);
    if (target > 0)
        return target;

    target = RSMG_PickFromList(gun, gunPos, RSMG_WitchList, RSMG_WitchCount, team, false, false);
    if (target > 0)
        return target;

    return RSMG_PickNearestCommon(gun, gunPos, team);
}

void RSMG_ScanAndShotEnemy(int index, float time, float interval)
{
    if (index < 0 || index >= RSMG_MachineCount)
        return;

    int gun1 = RSMG_Gun[index];
    if (gun1 <= 0 || !IsValidEdict(gun1) || !IsValidEntity(gun1))
    {
        RSMG_DestroyMachine(index, false);
        return;
    }

    if (RSMG_GunAmmo[index] <= 0)
    {
        RSMG_GunAmmo[index] = 0;
        RSMG_GunEnemy[index] = 0;
        RSMG_BeginEmpty(index, time);
        if (time >= RSMG_GunEmptyAt[index])
            RSMG_DestroyMachine(index, true);
        return;
    }

    bool lostTarget = RSMG_GunEnemy[index] != 0
        && !RSMG_IsValidEnemy(RSMG_GunEnemy[index], RSMG_GunTeam[index]);
    if (lostTarget)
        RSMG_GunEnemy[index] = 0;

    if (time >= RSMG_NextScanTime[index] || lostTarget)
    {
        RSMG_NextScanTime[index] = time + 0.75;
        if (time - RSMG_ScanTime >= 0.75)
        {
            RSMG_ScanTime = time;
            RSMG_ScanEnemys();
        }
        RSMG_GunEnemy[index] = RSMG_SelectTarget(gun1, RSMG_GunTeam[index]);
    }

    int enemy = RSMG_GunEnemy[index];
    if (!RSMG_IsValidEnemy(enemy, RSMG_GunTeam[index]))
    {
        RSMG_GunEnemy[index] = 0;
        return;
    }

    float gunPos[3];
    float gunAngle[3];
    float enemyPos[3];
    float enemyDir[3];
    float targetAngle[3];

    RSMG_GetMuzzlePosition(gun1, gunPos);
    GetEntPropVector(gun1, Prop_Send, "m_angRotation", gunAngle);
    GetEntPropVector(enemy, Prop_Send, "m_vecOrigin", enemyPos);
    enemyPos[2] += 35.0;

    if (GetVectorDistance(gunPos, enemyPos) > RSMG_SCAN_RANGE)
    {
        RSMG_GunEnemy[index] = 0;
        RSMG_NextScanTime[index] = time;
        return;
    }

    if (time >= RSMG_NextLaserTime[index])
    {
        RSMG_NextLaserTime[index] = time + RSMG_LASER_INTERVAL;
        RSMG_CreateLaserEffect(gun1, enemy);
    }

    SubtractVectors(enemyPos, gunPos, enemyDir);
    NormalizeVector(enemyDir, enemyDir);
    GetVectorAngles(enemyDir, targetAngle);

    float diff0 = RSMG_AngleDiff(targetAngle[0], gunAngle[0]);
    float diff1 = RSMG_AngleDiff(targetAngle[1], gunAngle[1]);
    float turn0 = 45.0 * RSMG_Sign(diff0) * interval;
    float turn1 = 180.0 * RSMG_Sign(diff1) * interval;

    if (FloatAbs(turn0) >= FloatAbs(diff0))
        turn0 = diff0;
    if (FloatAbs(turn1) >= FloatAbs(diff1))
        turn1 = diff1;

    float newGunAngle[3];
    newGunAngle[0] = gunAngle[0] + turn0;
    newGunAngle[1] = gunAngle[1] + turn1;
    newGunAngle[2] = 0.0;
    DispatchKeyValueVector(gun1, "Angles", newGunAngle);
    GetVectorAngles(enemyDir, targetAngle);

    if (time >= RSMG_GunFireTime[index])
    {
        int user = RSMG_GunUser[index];
        if (user < 1 || !IsClientInGame(user))
            user = 0;

        bool hitLocked = RSMG_Shot(user, index, gun1, RSMG_GunTeam[index], gunPos, targetAngle, enemy);
        if (RSMG_GunAmmo[index] > 0)
            RSMG_GunAmmo[index]--;

        if (!hitLocked)
        {
            RSMG_GunEnemy[index] = 0;
            RSMG_NextScanTime[index] = time;
        }

        if (RSMG_GunAmmo[index] <= 0)
        {
            RSMG_GunAmmo[index] = 0;
            RSMG_GunEnemy[index] = 0;
            RSMG_BeginEmpty(index, time);
            return;
        }

        RSMG_GunFireTime[index] = time + RSMG_FireInterval;
    }

    if (HasEntProp(gun1, Prop_Send, "m_firing"))
        SetEntProp(gun1, Prop_Send, "m_firing", 0);

    RSMG_Broken[index] = false;
}

// team: 포탑 소속 (보통 2=생존자). 내부에서 적 팀으로 반전하여 검사합니다.
int RSMG_IsEnemyVisible(int gun, int ent, const float gunpos[3], float hitpos[3], float angle[3], int team)
{
    if (ent <= 0)
        return 0;

    GetEntPropVector(ent, Prop_Send, "m_vecOrigin", hitpos);
    hitpos[2] += 35.0;

    SubtractVectors(hitpos, gunpos, angle);
    GetVectorAngles(angle, angle);

    new Handle:trace = TR_TraceRayFilterEx(gunpos, angle, MASK_SHOT, RayType_Infinite, RSMG_TraceRayDontHitSelf, gun);

    // 포탑 팀 → 적 팀으로 변환 (2↔3)
    if (team == 2)
        team = 3;
    else
        team = 2;

    new newenemy = 0;

    if (TR_DidHit(trace))
    {
        TR_GetEndPosition(hitpos, trace);
        newenemy = TR_GetEntityIndex(trace);
        if (GetVectorDistance(gunpos, hitpos) > RSMG_SCAN_RANGE)
            newenemy = 0;
    }
    else
    {
        newenemy = ent;
    }

    if (newenemy > 0)
    {
        if (newenemy <= MaxClients)
        {
            if (IsClientInGame(newenemy) && IsPlayerAlive(newenemy) && GetClientTeam(newenemy) == team)
            {
                // valid
            }
            else
                newenemy = 0;
        }
        else if (team == 3)
        {
            decl String:classname[32];
            GetEdictClassname(newenemy, classname, 32);
            if (StrEqual(classname, "infected", true) || StrEqual(classname, "witch", true))
            {
                // valid
            }
            else
                newenemy = 0;
        }
        else
            newenemy = 0;
    }

    CloseHandle(trace);
    return newenemy;
}

bool RSMG_Shot(int client, int index, int gun, int team, const float gunpos[3], const float shotangle[3], int lockedTarget)
{
    float temp[3];
    float ang[3];
    GetAngleVectors(shotangle, temp, NULL_VECTOR, NULL_VECTOR);
    GetVectorAngles(temp, ang);

    Handle trace = TR_TraceRayFilterEx(gunpos, ang, MASK_SHOT, RayType_Infinite, RSMG_TraceRayDontHitSelf, gun);
    bool hitLocked = false;
    if (TR_DidHit(trace))
    {
        float hitpos[3];
        TR_GetEndPosition(hitpos, trace);
        int enemy = TR_GetEntityIndex(trace);
        bool playerHit = enemy >= 1 && enemy <= MaxClients;
        if (enemy > 0 && !RSMG_IsValidEnemy(enemy, team))
            enemy = 0;

        if (enemy > 0)
        {
            int attacker = client;
            if (attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker))
                attacker = gun;
            SDKHooks_TakeDamage(enemy, attacker, attacker, RSMG_GunDamage[index], DMG_BULLET);
            hitLocked = (enemy == lockedTarget);

            if (!RSMG_L4D2Version || playerHit)
            {
                float direction[3];
                GetAngleVectors(ang, direction, NULL_VECTOR, NULL_VECTOR);
                ScaleVector(direction, -1.0);
                GetVectorAngles(direction, direction);
                RSMG_ShowParticle(hitpos, direction, RSMG_PARTICLE_BLOOD, 0.1);
            }
            EmitSoundToAll(RSMG_SOUND_IMPACT1, 0, SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, 1.0, SNDPITCH_NORMAL, -1, hitpos, NULL_VECTOR, true, 0.0);
        }
        else
        {
            float direction[3];
            direction[0] = GetRandomFloat(-1.0, 1.0);
            direction[1] = GetRandomFloat(-1.0, 1.0);
            direction[2] = GetRandomFloat(-1.0, 1.0);
            TE_SetupSparks(hitpos, direction, 1, 3);
            TE_SendToAll();
            EmitSoundToAll(RSMG_SOUND_IMPACT2, 0, SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, 1.0, SNDPITCH_NORMAL, -1, hitpos, NULL_VECTOR, true, 0.0);
        }

        RSMG_ShowMuzzleFlash(gunpos, ang);
        if (RSMG_L4D2Version)
            RSMG_ShowTrack(gunpos, hitpos);
        if (RSMG_GunType[index] == 1)
            EmitSoundToAll(RSMG_SOUND_FIRE, 0, SNDCHAN_WEAPON, SNDLEVEL_NORMAL, SND_NOFLAGS, 1.0, SNDPITCH_NORMAL, -1, gunpos, NULL_VECTOR, true, 0.0);
    }
    delete trace;
    return hitLocked;
}

Float:RSMG_AngleDiff(Float:a, Float:b)
{
    new Float:d = 0.0;
    if (a >= b)
    {
        d = a - b;
        if (d >= 180.0)
            d = d - 360.0;
    }
    else
    {
        d = a - b;
        if (d <= -180.0)
            d = 360.0 + d;
    }
    return d;
}

Float:RSMG_Sign(Float:v)
{
    if (v == 0.0)
        return 0.0;
    else if (v > 0.0)
        return 1.0;
    else
        return -1.0;
}

// team: 포탑 소속. 내부에서 적 팀으로 반전합니다.
bool:RSMG_IsValidEnemy(enemy, team)
{
    new bool:r = false;
    if (enemy <= 0)
        return r;

    // 포탑 팀 → 적 팀으로 변환 (2↔3)
    if (team == 2)
        team = 3;
    else
        team = 2;

    if (enemy <= MaxClients)
    {
        if (IsClientInGame(enemy) && IsPlayerAlive(enemy) && GetClientTeam(enemy) == team)
            r = true;
    }
    else if (team == 3 && IsValidEntity(enemy) && IsValidEdict(enemy))
    {
        decl String:classname[32];
        GetEdictClassname(enemy, classname, 32);
        if (StrEqual(classname, "infected", true) || StrEqual(classname, "witch", true))
            r = RSMG_HasHealth(enemy);
    }
    return r;
}

//============================================================
// RPG 스킬에서 호출할 수 있는 간단한 래퍼
//============================================================

#endif
