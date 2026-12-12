/*
* =============================================================================
*  RPG_SHOP - F-18 AirStrike (미사일 폭격 / 기총소사)
*  전술가 2차  |  줌으로 준비, 공격키로 플레어 배치, 3초 후 발사
*  변수: TC2_F18BL / TC2_F18Lv
* =============================================================================
*/

#if defined _RS_AIRSTRIKE_INCLUDED
 #endinput
#endif
#define _RS_AIRSTRIKE_INCLUDED

// 실제 L4D2 Molotov -> Inferno 생성/폭발 경로 사용
#include <left4dhooks>

// ---------------------------------------------------------------------------
// 리소스 경로 및 설정
// ---------------------------------------------------------------------------
#define MODEL_AGM65			"models/missiles/f18_agm65maverick.mdl"	// 미사일 모델
#define MODEL_F18			"models/f18/f18_sb.mdl"					// F-18 기체
#define MODEL_FLARE			"models/props_lighting/light_flares.mdl"	// 지면 플레어
#define PARTICLE_FLARE		"flare_burning"							// 플레어 불꽃
#define PARTICLE_FUSE		"weapon_pipebomb_fuse"					// 플레어 퓨즈
#define SOUND_FLARE_LOOP	"ambient/fire/fire_small_loop2.wav"		// 플레어 루프음

#define SOUND_PASS1			"animation/jets/jet_by_01_mono.wav"		// 제트 통과음 1~8
#define SOUND_PASS2			"animation/jets/jet_by_02_mono.wav"
#define SOUND_PASS3			"animation/jets/jet_by_01_lr.wav"
#define SOUND_PASS4			"animation/jets/jet_by_02_lr.wav"
#define SOUND_PASS5			"animation/jets/jet_by_03_lr.wav"
#define SOUND_PASS6			"animation/jets/jet_by_04_lr.wav"
#define SOUND_PASS7			"animation/jets/jet_by_05_lr.wav"
#define SOUND_PASS8			"animation/jets/jet_by_05_rl.wav"
#define SOUND_EXPLODE3		"weapons/hegrenade/explode3.wav"		// 폭발음
#define SOUND_EXPLODE4		"weapons/hegrenade/explode4.wav"
#define SOUND_EXPLODE5		"weapons/hegrenade/explode5.wav"
#define SOUND_GUNFIRE		"weapons/rifle/gunfire/rifle_fire_1.wav"	// 기총 총성

// 플레어 배치(공격키 클릭) 시 무작위 재생되는 사운드 1~9
#define SOUND_SHOOT01		"npc/soldier1/misc17.wav"
#define SOUND_SHOOT02		"npc/soldier1/misc19.wav"
#define SOUND_SHOOT03		"npc/soldier1/misc20.wav"
#define SOUND_SHOOT04		"npc/soldier1/misc21.wav"
#define SOUND_SHOOT05		"npc/soldier1/misc22.wav"
#define SOUND_SHOOT06		"npc/soldier1/misc23.wav"
#define SOUND_SHOOT07		"npc/soldier1/misc08.wav"
#define SOUND_SHOOT08		"npc/soldier1/misc02.wav"
#define SOUND_SHOOT09		"npc/soldier1/misc07.wav"

#define PARTICLE_BOMB2		"missile_hit1"			// 미사일 폭발 파티클 후보
#define PARTICLE_BOMB3		"gas_explosion_main"
#define PARTICLE_BOMB4		"explosion_huge"
#define PARTICLE_SMOKE		"rpg_smoke"				// 미사일 연기

// ---------------------------------------------------------------------------
// 공통 / 슬롯 및 음성 출력 설정
// ---------------------------------------------------------------------------
#define AS_MAX_ENTITIES		6		// 동시 F-18 본체(슬롯) 상한
#define AS_SLOTS_PER_OWNER	3		// 시전자 한 명당 기체 슬롯
#define AS_HAMMER_ID		1078682	// 미사일 HammerID 식별용
#define AS_MODE_MISSILE		0		// 펄스 모드: 미사일
#define AS_MODE_GUN			1		// 펄스 모드: 기총
#define AS_AIM_OK			0
#define AS_AIM_NOHIT		1
#define AS_AIM_RANGE		2
#define AS_GUN_HIT_MAX		64		// 기총 1회 소사에서 기억하는 대상 수

// ---------------------------------------------------------------------------
// 기총소사 (직선 타격 + 편대 연출)
// ---------------------------------------------------------------------------
#define AS_GUN_SEGMENTS		8		
#define AS_GUN_LENGTH		700.0	
#define AS_GUN_WIDTH		320.0	
#define AS_GUN_STEP_TIME	0.07	
#define AS_FORM_COUNT		3		// 리더 + 양옆 1대
#define AS_FORM_SPACING		140.0	
#define AS_FORM_DUMMY_LIFE	5.0		
#define AS_GUN_LASER		1		
#define AS_GUN_SPARK		1		

// ---------------------------------------------------------------------------
// 플레어 (시전 지점 표시)
// ---------------------------------------------------------------------------
#define AS_FLARE_LIFE		10.0			
#define AS_FLARE_LIGHT_DIST	220			
// 플레어 불빛 색상 (RGB, 0~255)	
#define AS_FLARE_COLOR		"200 20 15"

static int g_iASEntities[AS_MAX_ENTITIES];
static int g_iASEntityOwner[AS_MAX_ENTITIES];
static float g_fASLastStrike[MAXPLAYERS+1];	

static bool g_bF18ZoomDown[MAXPLAYERS+1];
static bool g_bF18AttackDown[MAXPLAYERS+1];
static bool g_bF18Armed[MAXPLAYERS+1];
static int g_iASFlareProp[MAXPLAYERS+1];
static int g_iASFlareLight[MAXPLAYERS+1];
static int g_iASFlareParticle[MAXPLAYERS+1];

static int g_iASPulseIndex[MAXPLAYERS+1];
static int g_iASMaxPulses[MAXPLAYERS+1];
static int g_iASMode[MAXPLAYERS+1];
static float g_vASTargetPos[MAXPLAYERS+1][3];
static float g_fASTargetAng[MAXPLAYERS+1];
static Handle g_hASSequenceTimer[MAXPLAYERS+1];
static Handle g_hASWindupTimer[MAXPLAYERS+1];
static bool g_bASWindup[MAXPLAYERS+1];
static bool g_bASBarrageActive[MAXPLAYERS+1];
static bool g_bASVocalized[MAXPLAYERS+1];
static int g_iASRetargetsLeft[MAXPLAYERS+1];
static int g_iASGunHits[MAXPLAYERS+1][AS_GUN_HIT_MAX];
static int g_iASGunHitCount[MAXPLAYERS+1];

static int g_iASMissileOwner[2049];
static int g_iASMissileTicks[2049];

static float g_vASGunCoins[MAXPLAYERS+1][AS_GUN_SEGMENTS][3];
static int g_iASGunStep[MAXPLAYERS+1];
static Handle g_hASGunTimer[MAXPLAYERS+1];

stock void RS_AirStrike_Precache()
{
	PrecacheModel(MODEL_AGM65, true);
	PrecacheModel(MODEL_F18, true);
	PrecacheModel(MODEL_FLARE, true);
	PrecacheSound(SOUND_FLARE_LOOP, true);
	RS_AirStrike_PrecacheParticle(PARTICLE_FLARE);
	RS_AirStrike_PrecacheParticle(PARTICLE_FUSE);

	PrecacheSound(SOUND_PASS1, true);
	PrecacheSound(SOUND_PASS2, true);
	PrecacheSound(SOUND_PASS3, true);
	PrecacheSound(SOUND_PASS4, true);
	PrecacheSound(SOUND_PASS5, true);
	PrecacheSound(SOUND_PASS6, true);
	PrecacheSound(SOUND_PASS7, true);
	PrecacheSound(SOUND_PASS8, true);
	PrecacheSound(SOUND_EXPLODE3, true);
	PrecacheSound(SOUND_EXPLODE4, true);
	PrecacheSound(SOUND_EXPLODE5, true);
	PrecacheSound(SOUND_GUNFIRE, true);

	PrecacheSound(SOUND_SHOOT01, true);
	PrecacheSound(SOUND_SHOOT02, true);
	PrecacheSound(SOUND_SHOOT03, true);
	PrecacheSound(SOUND_SHOOT04, true);
	PrecacheSound(SOUND_SHOOT05, true);
	PrecacheSound(SOUND_SHOOT06, true);
	PrecacheSound(SOUND_SHOOT07, true);
	PrecacheSound(SOUND_SHOOT08, true);
	PrecacheSound(SOUND_SHOOT09, true);

	RS_AirStrike_PrecacheParticle(PARTICLE_BOMB2);
	RS_AirStrike_PrecacheParticle(PARTICLE_BOMB3);
	RS_AirStrike_PrecacheParticle(PARTICLE_BOMB4);
	RS_AirStrike_PrecacheParticle(PARTICLE_SMOKE);

	int shake = CreateEntityByName("env_shake");
	if (shake != -1)
	{
		DispatchKeyValue(shake, "spawnflags", "8");
		DispatchKeyValue(shake, "amplitude", "16.0");
		DispatchKeyValue(shake, "frequency", "1.5");
		DispatchKeyValue(shake, "duration", "0.9");
		DispatchKeyValue(shake, "radius", "50");
		TeleportEntity(shake, view_as<float>({0.0, 0.0, -1000.0}), NULL_VECTOR, NULL_VECTOR);
		DispatchSpawn(shake);
		ActivateEntity(shake);
		AcceptEntityInput(shake, "Enable");
		AcceptEntityInput(shake, "StartShake");
		RemoveEdict(shake);
	}
}

static void RS_AirStrike_PrecacheParticle(const char[] sEffectName)
{
	static int table = INVALID_STRING_TABLE;
	if (table == INVALID_STRING_TABLE)
		table = FindStringTable("ParticleEffectNames");

	if (FindStringIndex(table, sEffectName) == INVALID_STRING_INDEX)
	{
		bool save = LockStringTables(false);
		AddToStringTable(table, sEffectName);
		LockStringTables(save);
	}
}

stock bool RS_AirStrike_Use(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
		return false;

	if (GetClientTeam(client) != TEAM_SURVIVOR)
		return false;

	if (g_bASWindup[client] || g_bASBarrageActive[client])
		return false;

	if (TC2_F18Lv[client] < 10)
	{
		PrintToChat(client, "\x04[RS] \x03F-18 공습은 \x0410레벨 이상\x03부터 사용할 수 있습니다.");
		return false;
	}

	float vEye[3], vAng[3], vDir[3], vHit[3];
	int aim = RS_AirStrike_TraceGround(client, vEye, vAng, vDir, vHit);
	if (aim != AS_AIM_OK)
	{
		RS_AirStrike_PrintAimFail(client, aim);
		return false;
	}

	g_bF18Armed[client] = false;
	RS_AirStrike_BeginCooldown(client);

	int pulses = RS_F18_GetPulses(client);
	float duration = float(RS_F18_GetDuration(client));
	g_iASPulseIndex[client] = 0;
	g_iASMaxPulses[client] = pulses;
	g_iASMode[client] = AS_MODE_MISSILE;
	g_vASTargetPos[client] = vHit;
	g_fASTargetAng[client] = vAng[1];
	g_bASVocalized[client] = false;
	g_iASRetargetsLeft[client] = 1;
	g_bASWindup[client] = true;
	g_bASBarrageActive[client] = false;

	float flareLife = RS_F18_WINDUP_TIME + duration + 2.0;
	RS_AirStrike_SpawnFlare(client, vHit, flareLife, RS_F18_WINDUP_TIME);
	RS_AirStrike_PlayShootSound(client);

	KillSkillTimer(g_hASSequenceTimer[client]);
	KillSkillTimer(g_hASWindupTimer[client]);
	g_hASWindupTimer[client] = CreateTimer(RS_F18_WINDUP_TIME, Timer_AS_Windup, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
	float cooldown = RS_Rebirth_ModifyCooldown(client, RS_F18_GetCooldown(client));
	PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", cooldown);
	if (g_hASWindupTimer[client] == INVALID_HANDLE)
		RS_AirStrike_BeginBarrage(client);
	else
	{
		PrintToChat(client, "\x04[RS] \x03플레어를 배치했습니다. \x04%.0f초\x03 후 발사됩니다.", RS_F18_WINDUP_TIME);
		PrintHintText(client, "3초 후 F-18 공습이 시작됩니다");
	}
	return true;
}

stock void RS_AirStrike_OnRunCmd(int client, int &buttons)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
		return;
	if (GetClientTeam(client) != TEAM_SURVIVOR)
		return;
	if (TC2_F18Lv[client] < 10)
		return;

	bool zoomDown = ((buttons & IN_ZOOM) != 0);
	bool zoomPressed = (zoomDown && !g_bF18ZoomDown[client]);
	g_bF18ZoomDown[client] = zoomDown;

	bool attackDown = ((buttons & IN_ATTACK) != 0);
	bool attackPressed = (attackDown && !g_bF18AttackDown[client]);
	g_bF18AttackDown[client] = attackDown;

	bool slotOk = (SkillConfirm[client] == RS_SKILL_CONFIRM_F18);
	bool wasArmed = g_bF18Armed[client];
	bool busy = g_bASWindup[client] || g_bASBarrageActive[client];

	if (zoomPressed && slotOk && busy && g_iASRetargetsLeft[client] > 0)
	{
		RS_AirStrike_TryRetarget(client);
	}
	else if (zoomPressed && slotOk && !wasArmed && !busy)
	{
		bool onCooldown = (TC2_F18CoolTime[client] > GetGameTime());
		if (!TC2_F18BL[client] && onCooldown)
		{
			PrintToChat(client, "\x04[RS] \x03F-18 공습 재사용 대기시간: \x04%.0f\x03초", TC2_F18CoolTime[client] - GetGameTime());
		}
		else if (TC2_F18BL[client])
		{
			g_bF18Armed[client] = true;
			PrintToChat(client, "\x04[RS] \x03공격키\x03로 플레어를 배치합니다. \x04%.0f초\x03 후 공습이 시작됩니다.", RS_F18_WINDUP_TIME);
			PrintHintText(client, "공격키로 호출 지점을 지정하세요");
		}
	}

	if (attackPressed && wasArmed && !busy)
		RS_AirStrike_Use(client);
}

public Action Timer_AS_Windup(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	g_hASWindupTimer[client] = INVALID_HANDLE;
	if (!IsClientInGame(client) || !g_bASWindup[client])
	{
		RS_AirStrike_EndBarrage(client);
		return Plugin_Stop;
	}

	RS_AirStrike_BeginBarrage(client);
	return Plugin_Stop;
}

static void RS_AirStrike_BeginBarrage(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
	{
		if (client >= 1 && client <= MaxClients)
			RS_AirStrike_EndBarrage(client);
		return;
	}

	g_bASBarrageActive[client] = true;
	g_bASWindup[client] = false;

	float duration = float(RS_F18_GetDuration(client));
	RS_AirStrike_CreateFireZone(client, g_vASTargetPos[client]);
	RS_AirStrike_VocalizeOnce(client);
	RS_AirStrike_DoPulse(client);

	KillSkillTimer(g_hASSequenceTimer[client]);
	if (g_iASMaxPulses[client] > 1)
	{
		g_hASSequenceTimer[client] = CreateTimer(RS_F18_PULSE_INTERVAL, Timer_AS_Sequence, GetClientUserId(client), TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
		if (g_hASSequenceTimer[client] == INVALID_HANDLE)
			RS_AirStrike_EndBarrage(client);
	}
	else
		RS_AirStrike_EndBarrage(client);

	PrintToChatAll("\x04[RS] \x03%N님의 \x04F-18 공습\x03이 시작되었습니다. (지속 \x04%.0f\x03초)", client, duration);
}

public Action Timer_AS_Sequence(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	g_iASPulseIndex[client]++;
	if (g_iASPulseIndex[client] >= g_iASMaxPulses[client])
	{
		g_hASSequenceTimer[client] = INVALID_HANDLE;
		RS_AirStrike_EndBarrage(client);
		PrintToChat(client, "\x04[RS] F-18 공습\x03 지속 시간이 끝났습니다.");
		return Plugin_Stop;
	}

	g_iASMode[client] = (g_iASPulseIndex[client] % 2 == 0) ? AS_MODE_MISSILE : AS_MODE_GUN;
	RS_AirStrike_DoPulse(client);
	return Plugin_Continue;
}

public Action TC2_F18Delay(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients)
		return Plugin_Stop;
	TC2_F18Handle[client] = INVALID_HANDLE;
	if (client >= 1 && client <= MaxClients)
	{
		TC2_F18BL[client] = true;
		if (IsClientInGame(client) && !IsFakeClient(client))
			PrintToChat(client, "\x04[RS] \x03F-18 공습 \x04재사용 가능\x03합니다.");
	}
	return Plugin_Stop;
}

static void RS_AirStrike_EndBarrage(int client)
{
	if (client < 1 || client > MaxClients)
		return;
	g_bASWindup[client] = false;
	g_bASBarrageActive[client] = false;
	g_iASRetargetsLeft[client] = 0;
}

static void RS_AirStrike_BeginCooldown(int client)
{
	float cooltime = RS_F18_GetCooldown(client);
	KillSkillTimer(TC2_F18Handle[client]);
	float adjustedCooldown = RS_Rebirth_ModifyCooldown(client, cooltime);
	TC2_F18BL[client] = false;
	TC2_F18Handle[client] = RS_CreateCooldownTimer(adjustedCooldown, TC2_F18Delay, GetClientUserId(client));
	if (TC2_F18Handle[client] == INVALID_HANDLE)
		TC2_F18BL[client] = true;
	SetSkillCooldown(client, cooltime, TC2_F18CoolTime[client]);
}

static void RS_AirStrike_PrintAimFail(int client, int reason)
{
	if (reason == AS_AIM_RANGE)
		PrintToChat(client, "\x04[RS] \x03조준 거리가 너무 멉니다. 최대 \x042500\x03입니다.");
	else
		PrintToChat(client, "\x04[RS] \x03그 위치에는 공습할 바닥이 없습니다.");
}

static int RS_AirStrike_TraceGround(int client, float vEye[3], float vAng[3], float vDir[3], float vHit[3])
{
	GetClientEyePosition(client, vEye);
	GetClientEyeAngles(client, vAng);
	GetAngleVectors(vAng, vDir, NULL_VECTOR, NULL_VECTOR);

	float vAim[3];
	bool aimed = false;
	Handle trace = TR_TraceRayFilterEx(vEye, vAng, MASK_SHOT, RayType_Infinite, RS_AirStrike_TraceFilter, client);
	if (trace != INVALID_HANDLE)
	{
		if (TR_DidHit(trace) && !(TR_GetSurfaceFlags(trace) & SURF_SKY))
		{
			TR_GetEndPosition(vAim, trace);
			aimed = true;
		}
		CloseHandle(trace);
	}
	if (!aimed)
		return AS_AIM_NOHIT;
	if (GetVectorDistance(vEye, vAim) > RS_F18_MAX_RANGE)
		return AS_AIM_RANGE;

	float vStart[3], vEnd[3];
	vStart[0] = vAim[0] - vDir[0] * 16.0;
	vStart[1] = vAim[1] - vDir[1] * 16.0;
	vStart[2] = vAim[2] + 32.0;
	vEnd[0] = vStart[0];
	vEnd[1] = vStart[1];
	vEnd[2] = vAim[2] - 2048.0;

	bool grounded = false;
	Handle down = TR_TraceRayFilterEx(vStart, vEnd, MASK_SOLID, RayType_EndPoint, RS_AirStrike_TraceFilter, client);
	if (down != INVALID_HANDLE)
	{
		if (TR_DidHit(down) && !(TR_GetSurfaceFlags(down) & SURF_SKY))
		{
			TR_GetEndPosition(vHit, down);
			grounded = true;
		}
		CloseHandle(down);
	}
	if (!grounded)
		return AS_AIM_NOHIT;
	if (GetVectorDistance(vEye, vHit) > RS_F18_MAX_RANGE)
		return AS_AIM_RANGE;
	return AS_AIM_OK;
}

static void RS_AirStrike_TryRetarget(int client)
{
	float vEye[3], vAng[3], vDir[3], vHit[3];
	int aim = RS_AirStrike_TraceGround(client, vEye, vAng, vDir, vHit);
	if (aim != AS_AIM_OK)
	{
		RS_AirStrike_PrintAimFail(client, aim);
		return;
	}

	g_vASTargetPos[client] = vHit;
	g_fASTargetAng[client] = vAng[1];
	g_iASRetargetsLeft[client]--;

	float life;
	if (g_bASWindup[client])
		life = RS_F18_WINDUP_TIME + float(RS_F18_GetDuration(client)) + 2.0;
	else
	{
		int left = g_iASMaxPulses[client] - g_iASPulseIndex[client];
		if (left < 1)
			left = 1;
		life = float(left) * RS_F18_PULSE_INTERVAL + 2.0;
	}
	RS_AirStrike_SpawnFlare(client, vHit, life, RS_F18_WINDUP_TIME);

	if (g_bASWindup[client])
	{
		KillSkillTimer(g_hASWindupTimer[client]);
		g_hASWindupTimer[client] = CreateTimer(RS_F18_WINDUP_TIME, Timer_AS_Windup, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
		if (g_hASWindupTimer[client] == INVALID_HANDLE)
			RS_AirStrike_BeginBarrage(client);
		else
			PrintToChat(client, "\x04[RS] \x03표식을 다시 지정했습니다. 발사가 \x04%.0f초\x03 뒤로 밀립니다.", RS_F18_WINDUP_TIME);
	}
	else
		PrintToChat(client, "\x04[RS] \x03표식을 다시 지정했습니다.");
}

static void RS_AirStrike_VocalizeOnce(int client)
{
	if (g_bASVocalized[client])
		return;
	g_bASVocalized[client] = true;

	int speaker = -1;
	float best = 1500.0;
	float marker[3];
	marker = g_vASTargetPos[client];
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || !IsPlayerAlive(i) || GetClientTeam(i) != TEAM_SURVIVOR || IsFakeClient(i))
			continue;
		float pos[3];
		GetClientAbsOrigin(i, pos);
		float dist = GetVectorDistance(marker, pos);
		if (dist < best)
		{
			best = dist;
			speaker = i;
		}
	}
	if (speaker == -1 && IsClientInGame(client) && !IsFakeClient(client))
		speaker = client;
	if (speaker != -1)
		FakeClientCommand(speaker, "vocalize PlayerLookOut");
}

static bool RS_AirStrike_ClaimGunHit(int owner, int entity)
{
	if (owner < 1 || owner > MaxClients || entity <= 0)
		return true;

	int count = g_iASGunHitCount[owner];
	for (int i = 0; i < count && i < AS_GUN_HIT_MAX; i++)
	{
		if (g_iASGunHits[owner][i] == entity)
			return false;
	}
	if (count < AS_GUN_HIT_MAX)
	{
		g_iASGunHits[owner][count] = entity;
		g_iASGunHitCount[owner] = count + 1;
	}
	return true;
}

static void RS_AirStrike_DoPulse(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	if (g_iASMode[client] == AS_MODE_MISSILE)
		RS_AirStrike_FireMissile(client);
	else
		RS_AirStrike_FireGun(client);
}

static void RS_AirStrike_FireMissile(int client)
{
	float vPos[3];
	vPos = g_vASTargetPos[client];

	float direction = RS_AirStrike_RandomSkyYaw(g_fASTargetAng[client]);

	int tiers = TC2_F18Lv[client] / 10;
	if (tiers < 1) tiers = 1;
	if (tiers > 3) tiers = 3;

	int missileCount = (g_iASMaxPulses[client] + 1) / 2;
	if (missileCount < 1)
		missileCount = 1;

	int missileIndex = g_iASPulseIndex[client] / 2;
	float angle = DegToRad(float(missileIndex) * 360.0 / float(missileCount));
	float radius = 100.0 + float(tiers) * 30.0;
	vPos[0] += Cosine(angle) * radius;
	vPos[1] += Sine(angle) * radius;

	RS_ShowAirstrike(client, vPos, direction, true);
}

static float RS_AirStrike_RandomSkyYaw(float baseYaw)
{
	int roll = GetRandomInt(0, 5);
	float yaw;
	switch (roll)
	{
		case 0: yaw = baseYaw;
		case 1: yaw = baseYaw + 180.0;			
		case 2: yaw = baseYaw + 90.0;
		case 3: yaw = baseYaw - 90.0;
		case 4: yaw = baseYaw + GetRandomFloat(120.0, 160.0);
		default: yaw = baseYaw - GetRandomFloat(120.0, 160.0);
	}
	while (yaw > 180.0) yaw -= 360.0;
	while (yaw < -180.0) yaw += 360.0;
	return yaw;
}

static void RS_AirStrike_FireGun(int client)
{
	float direction = RS_AirStrike_RandomSkyYaw(g_fASTargetAng[client]);
	float vAng[3], vFwd[3];
	vAng[0] = 0.0;
	vAng[1] = direction;
	vAng[2] = 0.0;
	GetAngleVectors(vAng, vFwd, NULL_VECTOR, NULL_VECTOR);

	float vTarget[3];
	vTarget = g_vASTargetPos[client];
	float half = AS_GUN_LENGTH * 0.5;

	for (int i = 0; i < AS_GUN_SEGMENTS; i++)
	{
		float t = (float(i) + 0.5) / float(AS_GUN_SEGMENTS);
		float along = -half + AS_GUN_LENGTH * t;
		g_vASGunCoins[client][i][0] = vTarget[0] + vFwd[0] * along;
		g_vASGunCoins[client][i][1] = vTarget[1] + vFwd[1] * along;
		g_vASGunCoins[client][i][2] = vTarget[2];
	}

	RS_ShowGunFormation(client, vTarget, direction);
	g_iASGunHitCount[client] = 0;
	EmitSoundToAll(SOUND_GUNFIRE, SOUND_FROM_WORLD, SNDCHAN_WEAPON, SNDLEVEL_GUNFIRE, _, 1.00, _, _, vTarget);

	g_iASGunStep[client] = 0;
	KillSkillTimer(g_hASGunTimer[client]);
	g_hASGunTimer[client] = CreateTimer(AS_GUN_STEP_TIME, Timer_AS_GunStep, GetClientUserId(client), TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
}

static void RS_ShowGunFormation(int owner, const float vPos[3], float direction)
{
	float vAng[3], vFwd[3], vRight[3], vSkybox[3];
	vAng[0] = 0.0;
	vAng[1] = direction;
	vAng[2] = 0.0;
	GetAngleVectors(vAng, vFwd, vRight, NULL_VECTOR);
	GetEntPropVector(0, Prop_Data, "m_WorldMaxs", vSkybox);

	float height = vPos[2] + 850.0;
	if (height > vSkybox[2] - 200.0)
		height = vSkybox[2] - 200.0;

	int anim = GetRandomInt(1, 5);

	for (int i = 0; i < AS_FORM_COUNT; i++)
	{
		float lateral = float(i - (AS_FORM_COUNT / 2)) * AS_FORM_SPACING;
		float stagger = float(i - (AS_FORM_COUNT / 2)) * -30.0;

		float spawnPos[3];
		spawnPos[0] = vPos[0] + vRight[0] * lateral + vFwd[0] * stagger;
		spawnPos[1] = vPos[1] + vRight[1] * lateral + vFwd[1] * stagger;
		spawnPos[2] = height;

		bool isLeader = (i == AS_FORM_COUNT / 2);

		if (isLeader)
		{
			float leaderPos[3];
			leaderPos[0] = vPos[0] + vRight[0] * lateral + vFwd[0] * stagger;
			leaderPos[1] = vPos[1] + vRight[1] * lateral + vFwd[1] * stagger;
			leaderPos[2] = vPos[2];
			RS_ShowAirstrike(owner, leaderPos, direction, false);
			continue;
		}

		int entity = CreateEntityByName("prop_dynamic_override");
		if (entity == -1)
			continue;

		DispatchKeyValue(entity, "targetname", "rs_f18_dummy");
		DispatchKeyValue(entity, "disableshadows", "1");
		DispatchKeyValue(entity, "model", MODEL_F18);
		DispatchSpawn(entity);

		TeleportEntity(entity, spawnPos, vAng, NULL_VECTOR);
		SetEntPropFloat(entity, Prop_Send, "m_flModelScale", 5.0);

		switch (anim)
		{
			case 1: SetVariantString("flyby1");
			case 2: SetVariantString("flyby2");
			case 3: SetVariantString("flyby3");
			case 4: SetVariantString("flyby4");
			case 5: SetVariantString("flyby5");
		}
		AcceptEntityInput(entity, "SetAnimation");
		AcceptEntityInput(entity, "Enable");

		char out[64];
		Format(out, sizeof(out), "OnUser1 !self:Kill::%.1f:1", AS_FORM_DUMMY_LIFE);
		SetVariantString(out);
		AcceptEntityInput(entity, "AddOutput");
		AcceptEntityInput(entity, "FireUser1");
	}
}

public Action Timer_AS_GunStep(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	int step = g_iASGunStep[client];
	if (step >= AS_GUN_SEGMENTS)
	{
		g_hASGunTimer[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	float vPos[3];
	vPos = g_vASGunCoins[client][step];
	g_iASGunStep[client]++;

	float damage = RS_F18_GetGunDamage(client);
	RS_AirStrike_DamageAt(client, vPos, AS_GUN_WIDTH, damage, false, true);
	RS_AirStrike_GunImpactFX(client, vPos);
	return Plugin_Continue;
}

static void RS_AirStrike_GunImpactFX(int client, const float vPos[3])
{
	if (g_BeamSprite)
	{
		float vStart[3];
		vStart[0] = vPos[0] + GetRandomFloat(-40.0, 40.0);
		vStart[1] = vPos[1] + GetRandomFloat(-40.0, 40.0);
		vStart[2] = vPos[2] + 420.0;
		TE_SetupBeamPoints(vStart, vPos, g_BeamSprite, 0, 0, 0, 0.08, 1.2, 0.4, 0, 0.0, {255, 220, 120, 90}, 0);
		TE_SendToAll();
	}

	if (g_GlowSprite)
	{
		TE_SetupGlowSprite(vPos, g_GlowSprite, 0.18, 0.55, 140);
		TE_SendToAll();
	}

	if (client >= 1 && client <= MaxClients)
	{
		trsPos[client][0] = vPos[0];
		trsPos[client][1] = vPos[1];
		trsPos[client][2] = vPos[2];
#if AS_GUN_LASER
		CreateLaserEffect(client, 255, 200, 80, 100, 0.12, 0.2, 0);
#endif
#if AS_GUN_SPARK
		CreateSparkEffect(client, 25, 1);
#endif
	}
}

static void RS_AirStrike_CreateFireZone(int owner, const float vPos[3])
{
	if (GetFeatureStatus(FeatureType_Native, "L4D_MolotovPrj") != FeatureStatus_Available ||
		GetFeatureStatus(FeatureType_Native, "L4D_DetonateProjectile") != FeatureStatus_Available)
	{
		LogError("[RS_AirStrike] Left4DHooks Molotov/Detonate native is unavailable; Inferno was not created.");
		return;
	}

	int attacker = 0;
	if (owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
		attacker = owner;

	float origin[3];
	origin[0] = vPos[0];
	origin[1] = vPos[1];
	origin[2] = vPos[2] + 1.0;

	float angles[3] = {0.0, 0.0, 0.0};

	int projectile = L4D_MolotovPrj(attacker, origin, angles, NULL_VECTOR, NULL_VECTOR);
	if (projectile == -1 || !IsValidEntity(projectile))
	{
		LogError("[RS_AirStrike] Failed to create real Molotov projectile at %.1f %.1f %.1f.",
			origin[0], origin[1], origin[2]);
		return;
	}

	CreateTimer(0.1, Timer_AS_DetonateMolotov,
		EntIndexToEntRef(projectile), TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_AS_DetonateMolotov(Handle timer, any projectileRef)
{
	if (!RS_IsValidEntRef(projectileRef))
		return Plugin_Stop;

	int projectile = EntRefToEntIndex(projectileRef);
	L4D_DetonateProjectile(projectile);
	return Plugin_Stop;
}

//피해량 옵션
static float RS_AirStrike_CalcDamage(int owner)
{
	if (owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
		return RS_F18_GetDamage(owner);
	return 100.0;
}

static void RS_AirStrike_DamageAt(int owner, const float vPos[3], float radius, float damage, bool falloff, bool oncePerStrafe)
{
	for (int i = 1; i <= MaxClients; i++)
	{
		if (!IsClientInGame(i) || !IsPlayerAlive(i))
			continue;
		if (GetClientTeam(i) == TEAM_SURVIVOR)
			continue;

		float vPos2[3];
		GetClientAbsOrigin(i, vPos2);
		float dist = GetVectorDistance(vPos, vPos2);
		if (dist > radius)
			continue;
		if (oncePerStrafe && !RS_AirStrike_ClaimGunHit(owner, i))
			continue;

		float dmg = damage;
		if (falloff)
		{
			dmg = damage * (1.0 - (dist / radius));
			if (dmg < 1.0) dmg = 1.0;
		}
		SDKHooks_TakeDamage(i, owner, owner, dmg, falloff ? DMG_BLAST : DMG_BULLET);
	}

	RS_AirStrike_DamageEntitiesAt(owner, vPos, radius, damage, falloff, oncePerStrafe, "infected");
	RS_AirStrike_DamageEntitiesAt(owner, vPos, radius, damage, falloff, oncePerStrafe, "witch");
}

static void RS_AirStrike_DamageEntitiesAt(int owner, const float vPos[3], float radius,
	float damage, bool falloff, bool oncePerStrafe, const char[] classname)
{
	int entity = -1;
	while ((entity = FindEntityByClassname(entity, classname)) != -1)
	{
		if (!IsValidEntity(entity) || !HasEntProp(entity, Prop_Data, "m_iHealth")
			|| GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
			continue;

		float entPos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entPos);
		float dist = GetVectorDistance(vPos, entPos);
		if (dist > radius)
			continue;
		if (oncePerStrafe && !RS_AirStrike_ClaimGunHit(owner, entity))
			continue;

		float dmg = damage;
		if (falloff)
		{
			dmg = damage * (1.0 - (dist / radius));
			if (dmg < 1.0)
				dmg = 1.0;
		}

		SDKHooks_TakeDamage(entity, owner, owner, dmg, falloff ? DMG_BLAST : DMG_BULLET);
	}
}

static bool RS_AirStrike_TraceFilter(int entity, int contentsMask, any data)
{
	if (entity <= 0)
		return true;
	if (entity <= MaxClients)
		return false;

	char cls[32];
	if (!GetEdictClassname(entity, cls, sizeof(cls)))
		return true;
	if (StrEqual(cls, "infected") || StrEqual(cls, "witch"))
		return false;
	return true;
}

static void RS_AirStrike_PlayShootSound(int client)
{
	char sSound[64];
	switch (GetRandomInt(1, 9))
	{
		case 1: strcopy(sSound, sizeof(sSound), SOUND_SHOOT01);
		case 2: strcopy(sSound, sizeof(sSound), SOUND_SHOOT02);
		case 3: strcopy(sSound, sizeof(sSound), SOUND_SHOOT03);
		case 4: strcopy(sSound, sizeof(sSound), SOUND_SHOOT04);
		case 5: strcopy(sSound, sizeof(sSound), SOUND_SHOOT05);
		case 6: strcopy(sSound, sizeof(sSound), SOUND_SHOOT06);
		case 7: strcopy(sSound, sizeof(sSound), SOUND_SHOOT07);
		case 8: strcopy(sSound, sizeof(sSound), SOUND_SHOOT08);
		default: strcopy(sSound, sizeof(sSound), SOUND_SHOOT09);
	}

	EmitSoundToAll(sSound, client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);
}

void RS_AirStrike_SpawnFlare(int client, const float vPos[3], float life = AS_FLARE_LIFE, float fuseLife = 3.0)
{
	RS_AirStrike_ClearFlare(client);

	float origin[3], angles[3];
	origin[0] = vPos[0];
	origin[1] = vPos[1];
	origin[2] = vPos[2] + 1.0;
	angles[0] = 0.0;
	angles[1] = GetRandomFloat(0.0, 360.0);
	angles[2] = 0.0;

	int prop = CreateEntityByName("prop_dynamic");
	if (prop != -1)
	{
		SetEntityModel(prop, MODEL_FLARE);
		DispatchSpawn(prop);
		TeleportEntity(prop, origin, angles, NULL_VECTOR);

		char killOut[64];
		Format(killOut, sizeof(killOut), "OnUser1 !self:Kill::%.1f:1", life);
		SetVariantString(killOut);
		AcceptEntityInput(prop, "AddOutput");
		AcceptEntityInput(prop, "FireUser1");

		g_iASFlareProp[client] = EntIndexToEntRef(prop);
		EmitSoundToAll(SOUND_FLARE_LOOP, prop, SNDCHAN_AUTO, SNDLEVEL_DISHWASHER, SND_SHOULDPAUSE, SNDVOL_NORMAL, SNDPITCH_HIGH, -1, NULL_VECTOR, NULL_VECTOR);
	}

	float lightPos[3];
	lightPos[0] = origin[0];
	lightPos[1] = origin[1];
	lightPos[2] = origin[2] + 15.0;

	int light = CreateEntityByName("light_dynamic");
	if (light != -1)
	{
		char lightCol[24];
		Format(lightCol, sizeof(lightCol), "%s 255", AS_FLARE_COLOR);
		DispatchKeyValue(light, "style", "6");
		DispatchKeyValue(light, "_light", lightCol);
		DispatchKeyValue(light, "brightness", "1");
		DispatchKeyValueFloat(light, "spotlight_radius", 32.0);
		DispatchKeyValueFloat(light, "distance", float(AS_FLARE_LIGHT_DIST));
		DispatchSpawn(light);
		AcceptEntityInput(light, "TurnOn");
		TeleportEntity(light, lightPos, view_as<float>({90.0, 0.0, 0.0}), NULL_VECTOR);

		char killOut2[64];
		Format(killOut2, sizeof(killOut2), "OnUser1 !self:Kill::%.1f:1", life);
		SetVariantString(killOut2);
		AcceptEntityInput(light, "AddOutput");
		AcceptEntityInput(light, "FireUser1");

		g_iASFlareLight[client] = EntIndexToEntRef(light);
	}

	float pAng[3], pPos[3];
	pAng[0] = -80.0;
	pAng[1] = angles[1];
	pAng[2] = 0.0;
	pPos[0] = origin[0];
	pPos[1] = origin[1];
	pPos[2] = origin[2] + 1.0;

	int particle = CreateEntityByName("info_particle_system");
	if (particle != -1)
	{
		DispatchKeyValue(particle, "effect_name", PARTICLE_FLARE);
		DispatchSpawn(particle);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		TeleportEntity(particle, pPos, pAng, NULL_VECTOR);

		char killOut3[64];
		Format(killOut3, sizeof(killOut3), "OnUser1 !self:Kill::%.1f:1", life);
		SetVariantString(killOut3);
		AcceptEntityInput(particle, "AddOutput");
		AcceptEntityInput(particle, "FireUser1");

		g_iASFlareParticle[client] = EntIndexToEntRef(particle);
	}

	int fuse = CreateEntityByName("info_particle_system");
	if (fuse != -1)
	{
		DispatchKeyValue(fuse, "effect_name", PARTICLE_FUSE);
		DispatchSpawn(fuse);
		ActivateEntity(fuse);
		AcceptEntityInput(fuse, "start");
		TeleportEntity(fuse, pPos, pAng, NULL_VECTOR);
		char killFuse[64];
		Format(killFuse, sizeof(killFuse), "OnUser1 !self:Kill::%.1f:1", fuseLife);
		SetVariantString(killFuse);
		AcceptEntityInput(fuse, "AddOutput");
		AcceptEntityInput(fuse, "FireUser1");
	}
}

void RS_AirStrike_ClearFlare(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	int refs[3];
	refs[0] = g_iASFlareProp[client];
	refs[1] = g_iASFlareLight[client];
	refs[2] = g_iASFlareParticle[client];

	for (int i = 0; i < 3; i++)
	{
		if (refs[i] && EntRefToEntIndex(refs[i]) != INVALID_ENT_REFERENCE)
		{
			int ent = EntRefToEntIndex(refs[i]);
			if (i == 0)
				StopSound(ent, SNDCHAN_AUTO, SOUND_FLARE_LOOP);
			RemoveEntity(refs[i]);
		}
	}

	g_iASFlareProp[client] = 0;
	g_iASFlareLight[client] = 0;
	g_iASFlareParticle[client] = 0;
}

stock void RS_ShowAirstrike(int owner, const float vPos[3], float direction, bool dropMissile = true)
{
	int index = -1;
	for (int i = 0; i < AS_MAX_ENTITIES; i++)
	{
		if (!RS_IsValidEntRef(g_iASEntities[i]))
		{
			index = i;
			break;
		}
	}
	if (index == -1)
		return;

	if (owner >= 1 && owner <= MaxClients)
	{
		int owned = 0;
		for (int i = 0; i < AS_MAX_ENTITIES; i++)
		{
			if (g_iASEntityOwner[i] == owner && RS_IsValidEntRef(g_iASEntities[i]))
				owned++;
		}
		if (owned >= AS_SLOTS_PER_OWNER)
			return;
	}

	float now = GetGameTime();
	int throttleOwner = owner;
	if (throttleOwner < 1 || throttleOwner > MaxClients)
		throttleOwner = 0;
	if (throttleOwner && now - g_fASLastStrike[throttleOwner] < 0.15)
		return;
	if (throttleOwner)
		g_fASLastStrike[throttleOwner] = now;

	float vAng[3], vSkybox[3];
	vAng[0] = 0.0;
	vAng[1] = direction;
	vAng[2] = 0.0;
	GetEntPropVector(0, Prop_Data, "m_WorldMaxs", vSkybox);

	int entity = CreateEntityByName("prop_dynamic_override");
	if (entity == -1)
		return;

	g_iASEntities[index] = EntIndexToEntRef(entity);
	g_iASEntityOwner[index] = owner;
	DispatchKeyValue(entity, "targetname", "rs_f18_model");
	DispatchKeyValue(entity, "disableshadows", "1");
	DispatchKeyValue(entity, "model", MODEL_F18);
	DispatchSpawn(entity);
	SetEntProp(entity, Prop_Data, "m_iHammerID", RoundToNearest(vPos[2]));

	float heightAdd = dropMissile ? 1150.0 : 850.0;
	float height = vPos[2] + heightAdd;
	float spawnPos[3];
	spawnPos = vPos;
	if (height > vSkybox[2] - 200.0)
		spawnPos[2] = vSkybox[2] - 200.0;
	else
		spawnPos[2] = height;

	TeleportEntity(entity, spawnPos, vAng, NULL_VECTOR);
	SetEntPropFloat(entity, Prop_Send, "m_flModelScale", 5.0);

	int random = GetRandomInt(1, 5);
	switch (random)
	{
		case 1: SetVariantString("flyby1");
		case 2: SetVariantString("flyby2");
		case 3: SetVariantString("flyby3");
		case 4: SetVariantString("flyby4");
		case 5: SetVariantString("flyby5");
	}
	AcceptEntityInput(entity, "SetAnimation");
	AcceptEntityInput(entity, "Enable");

	SetVariantString("OnUser1 !self:Kill::5.0:1");
	AcceptEntityInput(entity, "AddOutput");
	AcceptEntityInput(entity, "FireUser1");

	int snd = GetRandomInt(1, 8);
	switch (snd)
	{
		case 1: EmitSoundToAll(SOUND_PASS1, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 2: EmitSoundToAll(SOUND_PASS2, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 3: EmitSoundToAll(SOUND_PASS3, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 4: EmitSoundToAll(SOUND_PASS4, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 5: EmitSoundToAll(SOUND_PASS5, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 6: EmitSoundToAll(SOUND_PASS6, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 7: EmitSoundToAll(SOUND_PASS7, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
		case 8: EmitSoundToAll(SOUND_PASS8, entity, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER);
	}

	if (dropMissile)
	{
		DataPack pack = new DataPack();
		pack.WriteCell(owner);
		pack.WriteCell(EntIndexToEntRef(entity));
		CreateTimer(0.5, Timer_AS_Drop, pack, TIMER_FLAG_NO_MAPCHANGE);
	}
}

public Action Timer_AS_Drop(Handle timer, DataPack pack)
{
	pack.Reset();
	int owner = pack.ReadCell();
	int f18 = pack.ReadCell();
	delete pack;

	if (!RS_IsValidEntRef(f18))
		return Plugin_Stop;

	float vPos[3], vAng[3], vVec[3];
	GetEntPropVector(f18, Prop_Data, "m_vecAbsOrigin", vPos);
	GetEntPropVector(f18, Prop_Data, "m_angRotation", vAng);

	int entity = CreateEntityByName("grenade_launcher_projectile");
	if (entity == -1)
		return Plugin_Stop;

	DispatchSpawn(entity);
	SetEntityModel(entity, MODEL_AGM65);
	SetEntityMoveType(entity, MOVETYPE_NOCLIP);
	CreateTimer(1.2, Timer_AS_Grav, EntIndexToEntRef(entity), TIMER_FLAG_NO_MAPCHANGE);

	GetAngleVectors(vAng, vVec, NULL_VECTOR, NULL_VECTOR);
	NormalizeVector(vVec, vVec);
	ScaleVector(vVec, -700.0);

	int height = GetEntProp(f18, Prop_Data, "m_iHammerID");
	int target = RoundToNearest(vPos[2]);
	float diff = float(target - height + 1600);
	diff -= (diff / 10.0);
	RS_MoveForward(vPos, vAng, vPos, diff);

	vPos[0] += GetRandomFloat(-35.0, 35.0);
	vPos[1] += GetRandomFloat(-35.0, 35.0);

	TeleportEntity(entity, vPos, vAng, vVec);
	SetEntPropFloat(entity, Prop_Send, "m_flModelScale", 0.3);

	SetVariantString("OnUser1 !self:Kill::10.0:1");
	AcceptEntityInput(entity, "AddOutput");
	AcceptEntityInput(entity, "FireUser1");
	SetEntProp(entity, Prop_Data, "m_iHammerID", AS_HAMMER_ID);

	if (entity > 0 && entity < sizeof(g_iASMissileOwner))
	{
		g_iASMissileOwner[entity] = owner;
		g_iASMissileTicks[entity] = 0;
	}

	RS_AttachSmoke(entity, vPos, vAng);
	return Plugin_Stop;
}

public Action Timer_AS_Grav(Handle timer, any entity)
{
	if (RS_IsValidEntRef(entity))
		CreateTimer(0.1, Timer_AS_Gravity, entity, TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);
	return Plugin_Stop;
}

public Action Timer_AS_Gravity(Handle timer, any entity)
{
	if (!RS_IsValidEntRef(entity))
		return Plugin_Stop;

	int idx = EntRefToEntIndex(entity);
	if (idx <= 0 || idx >= sizeof(g_iASMissileTicks))
		return Plugin_Stop;

	g_iASMissileTicks[idx]++;
	if (g_iASMissileTicks[idx] > 15)
	{
		SDKHook(idx, SDKHook_Touch, OnASBombTouch);
		SetEntityMoveType(idx, MOVETYPE_FLYGRAVITY);
		g_iASMissileTicks[idx] = 0;
		return Plugin_Stop;
	}

	float vVel[3];
	GetEntPropVector(idx, Prop_Data, "m_vecVelocity", vVel);
	vVel[2] -= 50.0;
	TeleportEntity(idx, NULL_VECTOR, NULL_VECTOR, vVel);
	return Plugin_Continue;
}

public void OnASBombTouch(int entity, int activator)
{
	if (activator > 0)
	{
		char sTemp[16];
		GetEdictClassname(activator, sTemp, sizeof(sTemp));
		if (strncmp(sTemp, "trigger_", 8) == 0)
			return;
	}

	SDKUnhook(entity, SDKHook_Touch, OnASBombTouch);
	CreateTimer(0.1, Timer_AS_BombTouch, EntIndexToEntRef(entity), TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_AS_BombTouch(Handle timer, any entity)
{
	int idx = EntRefToEntIndex(entity);
	if (idx == INVALID_ENT_REFERENCE)
		return Plugin_Stop;

	float vPos[3];
	GetEntPropVector(idx, Prop_Data, "m_vecAbsOrigin", vPos);

	int owner = 0;
	if (idx > 0 && idx < sizeof(g_iASMissileOwner))
	{
		owner = g_iASMissileOwner[idx];
		g_iASMissileOwner[idx] = 0;
		g_iASMissileTicks[idx] = 0;
	}

	RemoveEntity(idx);

	float damage = RS_AirStrike_CalcDamage(owner);
	float radius = 500.0;
	if (owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
		radius = RS_F18_GetRadius(owner);

	RS_AirStrike_DamageAt(owner, vPos, radius, damage, true, false);
	RS_AirStrike_CreateFireZone(owner, vPos);

	int shake = CreateEntityByName("env_shake");
	if (shake != -1)
	{
		char sRadius[16];
		IntToString(RoundToNearest(radius * 1.2), sRadius, sizeof(sRadius));
		DispatchKeyValue(shake, "spawnflags", "8");
		DispatchKeyValue(shake, "amplitude", "14.0");
		DispatchKeyValue(shake, "frequency", "1.5");
		DispatchKeyValue(shake, "duration", "0.7");
		DispatchKeyValue(shake, "radius", sRadius);
		DispatchSpawn(shake);
		ActivateEntity(shake);
		AcceptEntityInput(shake, "Enable");
		TeleportEntity(shake, vPos, NULL_VECTOR, NULL_VECTOR);
		AcceptEntityInput(shake, "StartShake");
		RemoveEdict(shake);
	}

	int particle = CreateEntityByName("info_particle_system");
	if (particle != -1)
	{
		int random = GetRandomInt(2, 4);
		switch (random)
		{
			case 2: DispatchKeyValue(particle, "effect_name", PARTICLE_BOMB2);
			case 3: DispatchKeyValue(particle, "effect_name", PARTICLE_BOMB3);
			case 4: DispatchKeyValue(particle, "effect_name", PARTICLE_BOMB4);
		}
		if (random == 2) vPos[2] += 100.0;
		else if (random == 4) vPos[2] += 25.0;

		DispatchSpawn(particle);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		TeleportEntity(particle, vPos, NULL_VECTOR, NULL_VECTOR);
		SetVariantString("OnUser1 !self:Kill::1.0:1");
		AcceptEntityInput(particle, "AddOutput");
		AcceptEntityInput(particle, "FireUser1");
	}

	int r = GetRandomInt(0, 2);
	if (r == 0)
		EmitSoundToAll(SOUND_EXPLODE3, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER, _, _, _, _, vPos);
	else if (r == 1)
		EmitSoundToAll(SOUND_EXPLODE4, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER, _, _, _, _, vPos);
	else
		EmitSoundToAll(SOUND_EXPLODE5, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_HELICOPTER, _, _, _, _, vPos);

	return Plugin_Stop;
}

void RS_AttachSmoke(int projectile, const float vPos[3], const float vAng[3])
{
	int entity = CreateEntityByName("info_particle_system");
	if (entity == -1)
		return;

	DispatchKeyValue(entity, "effect_name", PARTICLE_SMOKE);
	DispatchSpawn(entity);
	ActivateEntity(entity);
	AcceptEntityInput(entity, "start");
	TeleportEntity(entity, vPos, vAng, NULL_VECTOR);
	SetVariantString("!activator");
	AcceptEntityInput(entity, "SetParent", projectile);
	SetVariantString("OnUser3 !self:Kill::10.0:1");
	AcceptEntityInput(entity, "AddOutput");
	AcceptEntityInput(entity, "FireUser3");

	SetVariantString("OnUser1 !self:Stop::0.65:-1");
	AcceptEntityInput(entity, "AddOutput");
	SetVariantString("OnUser1 !self:FireUser2::0.7:-1");
	AcceptEntityInput(entity, "AddOutput");
	AcceptEntityInput(entity, "FireUser1");
	SetVariantString("OnUser2 !self:Start::0:-1");
	AcceptEntityInput(entity, "AddOutput");
	SetVariantString("OnUser2 !self:FireUser1::0:-1");
	AcceptEntityInput(entity, "AddOutput");
}

static void RS_MoveForward(const float vPos[3], const float vAng[3], float vReturn[3], float fDistance)
{
	float vDir[3];
	GetAngleVectors(vAng, vDir, NULL_VECTOR, NULL_VECTOR);
	vReturn = vPos;
	vReturn[0] += vDir[0] * fDistance;
	vReturn[1] += vDir[1] * fDistance;
	vReturn[2] += vDir[2] * fDistance;
}

static bool RS_IsValidEntRef(int entity)
{
	if (entity && EntRefToEntIndex(entity) != INVALID_ENT_REFERENCE)
		return true;
	return false;
}

stock void RS_AirStrike_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	KillSkillTimer(g_hASWindupTimer[client]);
	g_hASWindupTimer[client] = INVALID_HANDLE;
	KillSkillTimer(g_hASSequenceTimer[client]);
	g_hASSequenceTimer[client] = INVALID_HANDLE;
	KillSkillTimer(g_hASGunTimer[client]);
	g_hASGunTimer[client] = INVALID_HANDLE;
	g_iASPulseIndex[client] = 0;
	g_iASMaxPulses[client] = 0;
	g_iASGunStep[client] = 0;
	g_iASGunHitCount[client] = 0;
	g_bF18Armed[client] = false;
	g_bF18ZoomDown[client] = false;
	g_bF18AttackDown[client] = false;
	g_bASVocalized[client] = false;
	RS_AirStrike_EndBarrage(client);
	RS_AirStrike_ClearFlare(client);
}

stock void RS_AirStrike_ResetAllState()
{
	for (int i = 0; i < AS_MAX_ENTITIES; i++)
	{
		g_iASEntities[i] = 0;
		g_iASEntityOwner[i] = 0;
	}

	for (int client = 1; client <= MaxClients; client++)
	{
		RS_AirStrike_ResetClient(client);
		g_fASLastStrike[client] = 0.0;
		g_iASMode[client] = AS_MODE_MISSILE;
	}
}