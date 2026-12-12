///////////////////////////
///	include 파일 모음	///
///////////////////////////
#include <sourcemod>
#include <sdktools>
#include <adminmenu>
#include <sdkhooks>
#include <left4dhooks>

///////////////////////////
///	pragma 파일 모음	///
///////////////////////////
#pragma tabsize 0
///////////////////////////
///	define 파일 모음	///
///////////////////////////
#define PLUGIN_VERSION "NEW - EX 1.0.0"

#define TEAM_SURVIVOR 2
#define TEAM_INFECTED 3

#define ZC_SMOKER 1
#define ZC_BOOMER 2
#define ZC_HUNTER 3
#define ZC_SPITTER 4
#define ZC_JOCKEY 5
#define ZC_CHARGER 6
#define ZC_TANK 8

// SkillConfirm is a shared active-skill selection ID, not a per-menu index.
#define RS_SKILL_CONFIRM_NONE             0
#define RS_SKILL_CONFIRM_AMMO             1
#define RS_SKILL_CONFIRM_SPECIAL_AMMO     10
#define RS_SKILL_CONFIRM_BIO_SHIELD       2
#define RS_SKILL_CONFIRM_BLIZZARD         3
#define RS_SKILL_CONFIRM_FIREBALL         4
#define RS_SKILL_CONFIRM_AWAKENING_AMMO   5
#define RS_SKILL_CONFIRM_HOLY_SYMBOL      6
#define RS_SKILL_CONFIRM_BLESSING         7
#define RS_SKILL_CONFIRM_F18              8
#define RS_SKILL_CONFIRM_MACHINE_GUN      9
#define RS_SKILL_CONFIRM_PHOENIX_BEAM     11
#define RS_SKILL_CONFIRM_GENESIS          14
#define RS_SKILL_CONFIRM_CHARGE_SHOT      17
#define RS_SKILL_CONFIRM_STRENGTH_TRAINING 18 // 레인저 2차 집중 공격 선택 상태
#define RS_SKILL_CONFIRM_LIGHTNING_FIELD  19

//SOUND FILE
#define SOUND_TRACING	"items/suitchargeok1.wav"
#define SOUND_IMPACT01	"animation/van_inside_hit_wall.wav"
#define SOUND_IMPACT02	"ambient/explosions/explode_3.wav"
#define SOUND_IMPACT03	"ambient/atmosphere/firewerks_burst_01.wav"
#define SOUND_FREEZE	"physics/glass/glass_pottery_break3.wav"
#define SOUND_DEFROST	"physics/glass/glass_sheet_break1.wav"
#define SOUND_BEEP01	"buttons/bell1.wav"
#define SOUND_LIGHTNIG	"weapons/defibrillator/defibrillator_use.wav"
#define SOUND_MABL_SKILL_USE	"rpgshop/MABL_Skill_Use.wav"

//CHARGESHOT SOUND//

//VFX

new Handle:Gamemode = INVALID_HANDLE;

/////////////////////////////////
///  레벨/경험치 설정 변수    ///
/////////////////////////////////
new LvUpExp[200];
new Uppoint[200];
new Handle:maxlevel;
new Handle:maxreincarnation;

new bool:playerleft = false;
new buyitem[MAXPLAYERS+1];


//스텟 포인트
//스텟 포인트 제한
new Handle:strlimit;
new Handle:agilimit;
new Handle:endurancelimit;
new Handle:intelligencelimit;
	

	

/////////////////////////////////
/// RPG or SHOP 사용유무 변수 ///
/////////////////////////////////
new bool:rpgson;
new Handle:rpgsoncvar;
new Handle:rpgsoncoop;
new Handle:rpgsonversus;
new Handle:rpgsonrealism;
new Handle:rpgsonsurvival;
new Handle:rpgsonscavenger;

new bool:pointson;
new Handle:pointsoncvar;
new Handle:pointsoncoop;
new Handle:pointsonversus;
new Handle:pointsonrealism;
new Handle:pointsonsurvival;
new Handle:pointsonscavenger;

///// 포인트 초기화 변수
new Handle:pointsresetround2;
/////////////////////////////
///	RPG 경험치 관련 변수  ///
/////////////////////////////
new Handle:ComCoin;
new Handle:ComLimitCount;
new Handle:ComShotCount;
new Handle:ComMiniCount;
new ComClientCount[MAXPLAYERS+1];
new Handle:JocCoin;
new Handle:HunCoin;
new Handle:ChaCoin;
new Handle:SmoCoin;
new Handle:SpiCoin;
new Handle:BooCoin;
new Handle:TakCoin;
new Handle:WitCoin;
new Handle:WitCoinOne;

new Handle:ComExp;
new Handle:ComExpShot;
new Handle:ComExpMini;
new Handle:JocExp;
new Handle:HunExp;
new Handle:ChaExp;
new Handle:SmoExp;
new Handle:SpiExp;
new Handle:BooExp;
new Handle:TakExp;
new Handle:WitExp;
new Handle:WitExpOne;
new Handle:HelExp;
new Handle:RevExp;
new Handle:DefExp;
	

///////////////////////////////
///	근접무기 관련 변수 모음	///
new Float:g_flMANextTime[MAXPLAYERS+1];
new g_iMAEntid[MAXPLAYERS+1];
new bool:g_bSurvivorisEnsnared[MAXPLAYERS+1];
new bool:g_bSurvivorisRidden[MAXPLAYERS+1];
new g_GameInstructor[MAXPLAYERS+1];
new Float:melee_speed[MAXPLAYERS+1];
new Float:g_fNextStatusUpdate[MAXPLAYERS+1];
new Float:g_fNextSkillReadyCheck[MAXPLAYERS+1];

//============================================================
// RPG 체력 스탯 중앙 관리
// m_iMaxHealth / m_iHealth
// Spawn 직후 L4D2가 기본 체력을 다시 설정하는 경우를 대비해 재확인한다.
//============================================================
new g_iRPGHealthOffset = -1;
new g_iRPGMaxHealthOffset = -1;
new Handle:g_hRPGHealthSpawnTimer[MAXPLAYERS+1];
new g_iRPGHealthSpawnAttempts[MAXPLAYERS+1];
#define RPG_HEALTH_SPAWN_RETRY_INTERVAL 0.10
#define RPG_HEALTH_SPAWN_MAX_ATTEMPTS 50

new g_ActiveWeaponOffset;
new g_iNextPAttO;
new g_iZombieClassOffset = -1;
new Handle:g_hSurvivorIncapHealth = INVALID_HANDLE;
StringMap g_hCraftableAmmoWeapons;
	
// 제네시스(IN_ZOOM) 입력의 상승 에지 검출용
new bool:g_bGenesisZoomDown[MAXPLAYERS+1];

// 탱크 처치 보상 기여도와 데이터 로드 중 보상 보존
new g_iTankDamage[MAXPLAYERS+1][MAXPLAYERS+1];
new g_iTankDamageUserId[MAXPLAYERS+1][MAXPLAYERS+1];
new g_iTankTotalDamage[MAXPLAYERS+1];
new g_iTankPendingCoins[MAXPLAYERS+1];
new g_iTankPendingExp[MAXPLAYERS+1];


/////////////////////////////
///		1차 직업 스킬 	  ///
/////////////////////////////
//////// 기술자 스킬
new bool:TC1_MABL[MAXPLAYERS+1];
new bool:TC1_SABL[MAXPLAYERS+1];
new m_iClip1 = -1;
new m_iClip2 = -1;
// L4D2 특수탄(업그레이드 탄) NetProp
// m_upgradeBitVec: 1=소이탄, 2=폭발탄, 4=레이저 조준기
new m_nUpgradedPrimaryAmmoLoaded = -1;
new m_upgradeBitVec = -1;
// 탄약 제작으로 생성된 탄약 추적
new g_iCraftedAmmoWeapon[MAXPLAYERS + 1] = { -1, ... };
new g_iCraftedAmmoBaseClip[MAXPLAYERS + 1] = { 0, ... };
//////// 스나이퍼 스킬
//////// 팔라딘 스킬
new	bool:WA1_BSBL[MAXPLAYERS+1];
//////// 위자드 스킬
new	bool:AM1_BZBL[MAXPLAYERS+1];
new bool:AM1_BZU[MAXPLAYERS+1] = false;
new bool:AM1_BZU2[MAXPLAYERS+1] = false;
new	bool:AM1_INBL[MAXPLAYERS+1];
new bool:AM1_INU[MAXPLAYERS+1] = false;
new bool:AM1_INU2[MAXPLAYERS+1] = false;

//////// 소드마스터 스킬
new SM_GS_Chance[MAXPLAYERS+1];
//라이프 스틸 스킬

//////// 마이스터 1차 스킬
new bool:MA1_BTBL[MAXPLAYERS+1];
// 탄약 강화(탄약 강화 연동) - 마이스터 1차 전용
// 패시브: MA1_PWLv / AmmoUP 티어 추가 피해
// 액티브: 시전 시 30초간 가공 파편탄. 고성능 각성탄은 0.5초마다 작약
new bool:MA1_PWBL[MAXPLAYERS+1];       // 액티브 사용 가능
new bool:MA1_PWActive[MAXPLAYERS+1];    // 버프 활성
new Float:MA1_PWEndTime[MAXPLAYERS+1];  // 버프 종료 시각
new Handle:MA1_PWHandle[MAXPLAYERS+1];  // 쿨타임 타이머
new Float:MA1_PWCoolTime[MAXPLAYERS+1]; // 쿨 종료 시각
new Handle:MA1_PWBuffEndHandle[MAXPLAYERS+1]; // 버프(각성탄) 지속 시간 종료 알림 타이머
// 탄약 강화 피해가 일반 infected_hurt 스탯 보정에 다시 적용되지 않도록 하는 엔티티별 억제 플래그
// L4D2 최대 edict index(2048)까지 안전하게 대응
bool g_PowerEnhanceSuppressHurt[2049];
// 탄약 강화 액티브 중 무기 발사 이펙트/광역판정 과다 호출로 인한 순간렉 방지용 스로틀
new Float:g_flPowerEnhanceNextFire[MAXPLAYERS+1];
new Float:g_flPowerEnhanceNextCharge[MAXPLAYERS+1];
#define POWERENHANCE_FIRE_INTERVAL 0.12   // 처리 최소 간격(초). 연사 무기가 매 탄환마다 광역판정을 돌리지 않도록 제한

//////// 비숍 스킬
new bool:BS1_HSBL[MAXPLAYERS+1];
new bool:BS1_BBL[MAXPLAYERS+1];
new bool:BS1_HS_Cheak[MAXPLAYERS+1] = false;
new PHSUV;
new PHSUV2;
new bool:PHSU;
new bool:g_bHolySymbolGlowApplied[MAXPLAYERS+1];
new g_iHolySymbolPrevGlowType[MAXPLAYERS+1];
new g_iHolySymbolPrevGlowColor[MAXPLAYERS+1];
new g_iHolySymbolPrevGlowRange[MAXPLAYERS+1];

/////////////////////////////
///		2차 직업 스킬 	  ///
/////////////////////////////
//////// 전술가 스킬
new bool:TC2_F18BL[MAXPLAYERS+1];	// F-18 공습 사용 가능
new bool:TC2_SMBL[MAXPLAYERS+1];
new bool:AM2_LFBL[MAXPLAYERS+1];

// 레인저 스킬
// 저장 파일의 health 키 칸. 1이면 구 힘 강화의 힘 보너스를 이미 되돌렸다.
int g_iRangerLegacyStrRefunded[MAXPLAYERS + 1];

///////撮팔라딘
new bool:WA2_PHM[MAXPLAYERS+1];

///////進소드마스터
// SM2_LSU 제거: 번개검 리워크에서 시간 기반 내부 쿨타임으로 대체

//////마이스터 1차

// 비숍
new bool:BS2_GSBL[MAXPLAYERS+1];
new bool:BS2_GSU[MAXPLAYERS+1];
new bool:BS2_GSU2[MAXPLAYERS+1];
new BS2_GSCT[MAXPLAYERS+1];


/////////////////////////////////////////////// 핸들 모음
new Handle:TC1_MAHandle[MAXPLAYERS+1];
new Handle:TC1_SAHandle[MAXPLAYERS+1];
new Handle:WA1_BSHandle[MAXPLAYERS+1];
new Handle:ResetWA1_BSHandle[MAXPLAYERS+1];
new Handle:WA1_BSHealHandle[MAXPLAYERS+1];
new Handle:WA1_BSSoundHandle[MAXPLAYERS+1];
new Handle:WA1_BSBeaconHandle[MAXPLAYERS+1];
new bool:WA1_BSActive[MAXPLAYERS+1];
new WA1_BSPrevGlowType[MAXPLAYERS+1];
new WA1_BSPrevGlowColor[MAXPLAYERS+1];
//============================================================
new Handle:MA1_BTHandle[MAXPLAYERS+1];
new MA1_PWPrevGlowType[MAXPLAYERS+1];
new MA1_PWPrevGlowColor[MAXPLAYERS+1];
new MA1_PWPrevGlowRange[MAXPLAYERS+1];
new bool:g_bMA1_PWGlowApplied[MAXPLAYERS+1];
//============================================================
new Handle:BS1_HSHandle[MAXPLAYERS+1];
new Handle:BS1_BHandle[MAXPLAYERS+1];
new Handle:ResetBS1_HSHandle[MAXPLAYERS+1];
new Handle:AM1_INHandle[MAXPLAYERS+1];
new Handle:AM1_BZHandle[MAXPLAYERS+1];
new Handle:PG_DBHandle[MAXPLAYERS+1];
new Handle:TC2_F18Handle[MAXPLAYERS+1];
new Handle:TC2_SMHandle[MAXPLAYERS+1];
new Handle:AM2_LFHandle[MAXPLAYERS+1];
new Handle:AM2_LFFieldHandle[MAXPLAYERS+1];
new Handle:g_hWA2_PHMRechargeTimer[MAXPLAYERS+1];
new Handle:BS2_GSHandle[MAXPLAYERS+1];
/////////////////////////////////////////////// 쿨타임 모음
new Float:TC1_MACoolTime[MAXPLAYERS+1];
new Float:TC1_SACoolTime[MAXPLAYERS+1];
new Float:WA1_BSCoolTime[MAXPLAYERS+1];
new Float:MA1_BTCoolTime[MAXPLAYERS+1];
new Float:BS1_HSCoolTime[MAXPLAYERS+1];
new Float:BS1_BCoolTime[MAXPLAYERS+1];
new Float:AM1_BZCoolTime[MAXPLAYERS+1];
new Float:AM1_INCoolTime[MAXPLAYERS+1];
new Float:PG_DBCoolTime[MAXPLAYERS+1];
new Float:TC2_F18CoolTime[MAXPLAYERS+1];
new Float:TC2_SMCoolTime[MAXPLAYERS+1];
new Float:AM2_LFCoolTime[MAXPLAYERS+1];
new Float:AM2_LFEndTime[MAXPLAYERS+1];
new Float:AM2_LFNextDamageTime[MAXPLAYERS+1];
new Float:WA2_PHMCoolTime[MAXPLAYERS+1];
new Float:BS2_GSCoolTime[MAXPLAYERS+1];

//============================================================
// 액티브 스킬 쿨타임 공통 관리
// - 모든 종료 시각은 GameTime 기준으로 저장
// - 미사용/초기화 상태는 0.0
// - 남은 시간은 절대로 음수가 되지 않도록 0.0으로 제한
// - g_bRS_DebugNoCooldown 또는 플레이어별 플래그가 켜지면 재사용 대기시간은 0이다.
//============================================================
bool g_bRS_DebugNoCooldown = false;
stock void ResetSkillCooldowns(int client)
{
    if (client < 1 || client > MaxClients)
        return;

    TC1_MACoolTime[client] = 0.0;
    TC1_SACoolTime[client] = 0.0;
    WA1_BSCoolTime[client] = 0.0;
    MA1_BTCoolTime[client] = 0.0;
    BS1_HSCoolTime[client] = 0.0;
    BS1_BCoolTime[client] = 0.0;
    AM1_BZCoolTime[client] = 0.0;
    AM1_INCoolTime[client] = 0.0;
    PG_DBCoolTime[client] = 0.0;
    TC2_F18CoolTime[client] = 0.0;
    TC2_SMCoolTime[client] = 0.0;
	AM2_LFCoolTime[client] = 0.0;
    WA2_PHMCoolTime[client] = 0.0;
    BS2_GSCoolTime[client] = 0.0;
    MA1_PWCoolTime[client] = 0.0;
}

stock void ResetAllSkillCooldowns()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        ResetSkillCooldowns(client);
    }
}

stock void SetSkillCooldown(int client, float duration, float &endTime)
{
    if (client < 1 || client > MaxClients)
        return;

    if (duration < 0.0)
        duration = 0.0;

    duration = RS_Rebirth_ModifyCooldown(client, duration);
    endTime = (duration <= 0.0) ? 0.0 : GetGameTime() + duration;
}

// 0초 쿨타임은 CreateTimer(0)이 실패하므로 타이머를 만들지 않는다.
// 호출한 쪽에서 준비 플래그를 바로 되돌려야 한다.
stock Handle RS_CreateCooldownTimer(float interval, Timer func, any data, int flags = 0)
{
    if (interval <= 0.0)
        return INVALID_HANDLE;

    return CreateTimer(interval, func, data, flags);
}

stock void KillSkillTimer(Handle &timer)
{
    if (timer != INVALID_HANDLE)
    {
        KillTimer(timer);
        timer = INVALID_HANDLE;
    }
}


new	Handle:LevelUPHandle[MAXPLAYERS+1];
/////////////////////////////
/// SHOP 아이템 관련 변수 ///
/////////////////////////////
new Handle:points_health_adrenaline;
new Handle:points_health_heal;
new Handle:points_health_pills;
new Handle:points_health_medkit; 
new Handle:points_health_defib;
new Handle:points_health_incapheal;
/////라이플
new Handle:points_rifle_ak47;
new Handle:points_rifle_m16;
new Handle:points_rifle_desert;
new Handle:points_rifle_sg552;
/////머신건
new Handle:points_smg_silenced;
new Handle:points_smg_mp5;
new Handle:points_smg_smg;
new Handle:points_smg_m60;
/////저격총
new Handle:points_snp_hunting;
new Handle:points_snp_awp;
new Handle:points_snp_military;
new Handle:points_snp_scout;
/////투척
new Handle:points_hup_pipebomb;
new Handle:points_hup_molotov;
new Handle:points_hup_vomitjar;
/////샷건
new Handle:points_shot_shotgun;
new Handle:points_shot_auto;
new Handle:points_shot_spas;
new Handle:points_shot_chrome;
/////권총
new Handle:points_pistol_pistol;
new Handle:points_pistol_magnum;
/////폭발물
new Handle:points_expl_explosive;
new Handle:points_expl_incendiary;
new Handle:points_expl_firework;
/////근접무기
new Handle:points_melee_baseball_bat;
new Handle:points_melee_cricket_bat;
new Handle:points_melee_crowbar;
new Handle:points_melee_electric_guitar;
new Handle:points_melee_fireaxe;
new Handle:points_melee_frying_pan;
new Handle:points_melee_katana;
new Handle:points_melee_tonfa;
new Handle:points_melee_machete;
new Handle:points_melee_chainsaw;
new Handle:points_melee_golfclub;
new Handle:points_melee_knife;
new Handle:points_melee_shovel;
new Handle:points_melee_pitchfork;

//// 특수아이템 관련 변수
new Handle:laserpoints; // 레이저 조준점
new Handle:ammobuy; // 탄약 충전
new Handle:respawnbesidememberpoints; // 동료근처 부활
new Float:Respawn_Origin[MAXPLAYERS+1][3];
new Handle:suicidepoints; // 생존자용 자살
new Handle:hRoundRespawn = INVALID_HANDLE;

// 구매 횟수 제한
new ammobuyremain[MAXPLAYERS+1];
new pipebombbuyremain[MAXPLAYERS+1];
new molotovbuyremain[MAXPLAYERS+1];
new bilebuyremain[MAXPLAYERS+1];
new fireworkbuyremain[MAXPLAYERS+1];
/////////////////////////////////////
new Handle:buyremainmax;  //최대치///
new Handle:buyremainmax2;  //폭발물 한정///
////////////////////////////////////
// 라운드마다 구매 횟수 재설정
new Handle:roundbuylimit;

/// 환생 변수
new Handle:reincarnationReqpoints; //환생 가격
new Handle:reincarnationlv; // 환생 레벨 조건
// 캐릭터 정보 변수
new Handle:lvuppoints;
new Handle:points_rpg_reaet_all;

////////// 능력 아이템 관련 변수
new	g_iJumps[MAXPLAYERS+1];
new	g_fLastButtons[MAXPLAYERS+1];
new	g_fLastFlags[MAXPLAYERS+1];

// 탄약 강화 변수
new Handle:Jumplimit;
new Handle:Jump_Coins;
new Float:trsPos[MAXPLAYERS+1][3];
new Handle:AmmoUPlimit;
new Handle:AmmoUP_Coins;
new g_BeamSprite;
new g_HaloSprite;
new g_GlowSprite;
new String:AmmoUPEpect[9][64] =
{
	"없음", 
	"빨강색", 
	"주황색",
	"노랑색",
	"초록색",
	"파랑색",
	"보라색",
	"흰색",
	"흰색"
};

////////////////// 타이머및 기타
new rescuecount[MAXPLAYERS+1];
new rescuemultipler;
new Float:AbsOrigin[MAXPLAYERS+1][3];

public Plugin:myinfo=
{
	name		=	"RPG_SHOP_Su_In",
	author		=	"Ray and Snowboom and Anais",
	description	=	"RPG and SHOP and Teampanel",
	version		=	PLUGIN_VERSION,
	url			=	""
}

// 로컬 파일 데이터/저장 변수 및 함수
#include "RPG_SHOP/var_fun_def/RS_Local_Data.sp"
#include "RPG_SHOP/RS_RebirthSkills.inc"
#include "RPG_SHOP/RS_Difficulty.inc"
#include "RPG_SHOP/RS_SKILL/RS_WA2_Skills.inc"

enum
{
	RS_RPG_SKILL_DETAILS_TC1 = 1,
	RS_RPG_SKILL_DETAILS_RG1,
	RS_RPG_SKILL_DETAILS_WA1,
	RS_RPG_SKILL_DETAILS_AM1,
	RS_RPG_SKILL_DETAILS_SM1,
	RS_RPG_SKILL_DETAILS_MA1,
	RS_RPG_SKILL_DETAILS_BS1,
	RS_RPG_SKILL_DETAILS_TC2,
	RS_RPG_SKILL_DETAILS_RG2,
	RS_RPG_SKILL_DETAILS_WA2,
	RS_RPG_SKILL_DETAILS_AM2,
	RS_RPG_SKILL_DETAILS_SM2,
	RS_RPG_SKILL_DETAILS_MA2,
	RS_RPG_SKILL_DETAILS_BS2
};

//RPG_FUNCTION
#define RS_MA2_CB_MAX_LEVEL RS_Balance_SkillInt(RS_SK_MEISTER_MA2_CB_MAX_LEVEL)
#define RS_MA2_CB_COOLDOWN RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_COOLDOWN_BASE)
#define RS_MA2_CB_BLAST_RADIUS RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_BLAST_RADIUS)
#define RS_MA2_CB_CORE_RADIUS RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_CORE_RADIUS)
#define RS_MA2_CB_CORE_MULTIPLIER RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_CORE_MULTIPLIER)
#define RS_MA2_CB_EDGE_MULTIPLIER RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_EDGE_MULTIPLIER)
#define RS_MA2_CB_FINALE_RADIUS RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_FINALE_RADIUS)
#define RS_MA2_CB_FINALE_MULTIPLIER RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_FINALE_MULTIPLIER)
#define RS_MA2_CB_SPREAD_START 40.0
#define RS_MA2_CB_SPREAD_STEP 18.0
#define RS_MA2_CB_HEAT_FRACTION RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_HEAT_FRACTION)
#define RS_MA2_CB_HEAT_INTERVAL RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_HEAT_INTERVAL)
#define RS_MA2_CB_HEAT_TICKS 2
#define RS_MA2_CB_HEAT_LIFE 0.8
// 파동 수와 자탄 수는 레벨에 따라 RS_MA2_Cluster_Missile.inc에서 정한다.
// #define RS_MA2_CB_COOLDOWN 90.0 // Debug cooldown
stock int RS_SwordMaster_GetLifestealHealAmount(int client)
{
	int healAmount = SM_LSLv[client];
	int healCap = RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_LS_HEAL_CAP);
	if(healAmount > healCap)
		healAmount = healCap;
	if(SM_LSLv[client] >= RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_LS_BONUS_LEVEL))
		healAmount += RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_LS_BONUS_HEAL);

	return healAmount;
}

#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_Functions.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_JD_Choose.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_RPG_Skill_Details.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_Skill_Calculation.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_Skill_Status_Choose.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_Panel.sp"
#include "RPG_SHOP/RPG_FUNCTION/RS_Rpg_Reincarnation_Menu.sp"

//RS_MENU
#include "RPG_SHOP/RS_MENU/RS_Main_Menu.sp"
#include "RPG_SHOP/RS_MENU/RS_Help_And_Tips.sp"

//RS_SHOP
#include "RPG_SHOP/RS_BALANCE/RS_Balance.sp"
#include "RPG_SHOP/RS_Movement.inc"
#include "RPG_SHOP/RS_SHOP/RS_Shop_Functions.sp"
#include "RPG_SHOP/RS_SHOP/RS_Shop_ConfirmFunc.sp"
#include "RPG_SHOP/RS_SHOP/RS_Shop_Menu.sp"


//RS_SKILL
#include "RPG_SHOP/RS_SKILL/RS_Ranger.sp"
#include "RPG_SHOP/RS_SKILL/RS_ChargeShot.sp"
#include "RPG_SHOP/RS_SKILL/RS_Satellite_Canon.sp"
#include "RPG_SHOP/RS_SKILL/RS_blessing.sp"
#include "RPG_SHOP/RS_SKILL/RS_BionicShield.sp"
#include "RPG_SHOP/RS_SKILL/RS_AwakeningAmmo.sp"
#include "RPG_SHOP/RS_SKILL/RS_Highend_AwakeningAmmo.inc"
#include "RPG_SHOP/RS_SKILL/RS_MachineGun.sp"
#include "RPG_SHOP/RS_SKILL/RS_AirStrike.sp"
#include "RPG_SHOP/RS_SKILL/RS_SwordMaster.inc"
#include "RPG_SHOP/RS_SKILL/RS_SwordMaster_Pride.inc"
#include "RPG_SHOP/RS_SKILL/RS_MA2_Cluster_Missile.inc"
#include "RPG_SHOP/RS_SKILL/RS_Skill_Shortcut.inc"


//기타 모음
#include "RPG_SHOP/var_fun_def/RS_Command.sp"
#include "RPG_SHOP/var_fun_def/RS_Jump.sp"
#include "RPG_SHOP/var_fun_def/RS_Laser_Functions.sp"
#include "RPG_SHOP/var_fun_def/RS_Meleemod.sp"
#include "RPG_SHOP/var_fun_def/RS_Team_Panel.sp"
#include "RPG_SHOP/var_fun_def/RS_Timer_Events.sp"
#include "RPG_SHOP/var_fun_def/RS_Time_Left.sp"
#include "RPG_SHOP/var_fun_def/RS_SkillReady_Init.sp"
#include "RPG_SHOP/var_fun_def/RS_FriendlyProtect.sp"
#include "RPG_SHOP/RS_DEBUG/RS_Debug_Menu.sp"

//------------------------------------------------ 구분선 ------------------------------------------------//

void RS_Debug_ClearClientCooldowns(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	ResetSkillCooldowns(client);
	KillSkillTimer(TC1_MAHandle[client]);
	KillSkillTimer(TC1_SAHandle[client]);
	KillSkillTimer(ResetWA1_BSHandle[client]);
	KillSkillTimer(AM1_BZHandle[client]);
	KillSkillTimer(AM1_INHandle[client]);
	KillSkillTimer(MA1_PWHandle[client]);
	KillSkillTimer(ResetBS1_HSHandle[client]);
	KillSkillTimer(BS1_BHandle[client]);
	KillSkillTimer(TC2_F18Handle[client]);
	KillSkillTimer(TC2_SMHandle[client]);
	KillSkillTimer(AM2_LFHandle[client]);
	KillSkillTimer(BS2_GSHandle[client]);
	KillSkillTimer(g_hWA2_PHMRechargeTimer[client]);

	if (IsClientInGame(client) && !IsFakeClient(client))
		EnsureSkillReadyIfCooldownDone(client);

	if (MA1_PWLv[client] >= 40)
		MA1_PWBL[client] = true;

	if (WA2_PHMLv[client] > 0)
	{
		g_iWA2_PHMCharges[client] = WA2_PHM_MAX_CHARGES;
		WA2_PHM[client] = true;
	}

	g_flMA2_CBNextUse[client] = 0.0;
	g_fRS_PrideLightningNextTime[client] = 0.0;
	g_fRS_PrideElectrocuteNextTime[client] = 0.0;
	g_RS_SM2_LSNextTime[client] = 0.0;
}

void RS_Debug_ClearSkillCooldowns()
{
	for (int client = 1; client <= MaxClients; client++)
		RS_Debug_ClearClientCooldowns(client);
}

public Action RS_Debug_CommandNoCooldown(int client, int args)
{
	bool enable = !g_bRS_DebugNoCooldown;
	if (args >= 1)
	{
		char arg[16];
		GetCmdArg(1, arg, sizeof(arg));
		if (StrEqual(arg, "on", false) || StrEqual(arg, "1", false))
			enable = true;
		else if (StrEqual(arg, "off", false) || StrEqual(arg, "0", false))
			enable = false;
		else
		{
			ReplyToCommand(client, "[RS] 사용법: sm_rs_nocooldown [on|off]");
			return Plugin_Handled;
		}
	}

	g_bRS_DebugNoCooldown = enable;
	if (enable)
		RS_Debug_ClearSkillCooldowns();

	ReplyToCommand(client, "[RS] 디버그: 모든 스킬 재사용 대기시간 0초 %s", enable ? "ON" : "OFF");
	return Plugin_Handled;
}

//// 플러그인 시작점


public OnPluginStart()
{

	RS_Data_Init();
	RS_RebirthSkills_Init();
	RS_Difficulty_OnPluginStart();
	RS_SwordMaster_Init();
	RS_Pride_Init();
	RS_FriendlyProtect_Init();

 	CreateConVar("RPG_SHOP_Su_In", PLUGIN_VERSION, "플러그인 버전", FCVAR_SPONLY|FCVAR_REPLICATED|FCVAR_NOTIFY);
	
	///////////////////////////
	/////  RPG+SHOP 명령어 //// 
	///////////////////////////
	/////RPG 스텟 주기
	RegAdminCmd("sm_give1",			Command_Give1,ADMFLAG_KICK,		"sm_give1 [#userid|name] [number of coins]");
	RegAdminCmd("sm_give2",			Command_Give2,ADMFLAG_KICK,		"sm_give2 [#userid|name] [number of coins]");
	RegAdminCmd("sm_give3",			Command_Give3,ADMFLAG_KICK,		"sm_give3 [#userid|name] [number of coins]");
	RegAdminCmd("sm_give4",			Command_Give4,ADMFLAG_KICK,		"sm_give4 [#userid|name] [number of coins]");
	RegAdminCmd("sm_give5",			Command_Give5,ADMFLAG_KICK,		"sm_give5 [#userid|name] [number of coins]");
	/////RPG 스텟 주기
	RegAdminCmd("sm_giverp",		Command_Give_RP,ADMFLAG_KICK,			"sm_giverp [#userid|name] [number of coins]");
	RegAdminCmd("sm_givelv",		Command_Give_LV,ADMFLAG_KICK,			"sm_givelv [#userid|name] [number of coins]");
	RegAdminCmd("sm_giveallstp",	Command_All_STP,ADMFLAG_KICK,			"sm_giveallstp [number of coins]");
	RegAdminCmd("sm_giveallskp",	Command_All_SKP,ADMFLAG_KICK,			"sm_giveallskp [number of coins]");
	RegAdminCmd("sm_givealllv",		Command_All_LV,ADMFLAG_KICK,			"sm_givealllv [number of coins]");
	RegAdminCmd("sm_giveallrp",		Command_All_RP,ADMFLAG_KICK,			"sm_giveallrp [number of coins]");
	RegAdminCmd("sm_giveallexp",	Command_All_EXP,ADMFLAG_KICK,			"sm_giveallexp [number of coins]");
	
	/////SHOP 포인트 주기
	RegAdminCmd("sm_setpoints",			Command_SetCoins,ADMFLAG_KICK,		"sm_clientsetpoints [#userid|name] [number of coins]");
	RegAdminCmd("sm_givepoints",		Command_GiveCoins,ADMFLAG_KICK,	"sm_clientgivepoints [#userid|name] [number of coins]");
	RegAdminCmd("sm_setallpoints",		Command_SetAllCoins,ADMFLAG_KICK,	"sm_setallpoints [number of coins]");
	RegAdminCmd("sm_giveallcoins",		Command_GiveAllCoins,ADMFLAG_KICK,	"sm_giveallmana [number of coins]");
	RegAdminCmd("sm_clientgivereincarnationcoins",	Command_GiveReincarnationCoins,ADMFLAG_KICK,	"sm_clientgivereincarnationcoins [#userid|name] [number of coins]");
	RegAdminCmd(
		"sm_rs_electrocution_chance",
		RS_Pride_CommandElectrocutionChance,
		ADMFLAG_KICK,
		"Set/query the Sword Master electrocution kill chance (0-100)"
	);
	RegAdminCmd(
		"sm_rs_giveenergy",
		RS_Pride_CommandGiveEnergy,
		ADMFLAG_KICK,
		"Debug: set Sword Master pride energy. sm_rs_giveenergy [target] <0-5>"
	);
	RegAdminCmd(
		"sm_rs_nocooldown",
		RS_Debug_CommandNoCooldown,
		ADMFLAG_ROOT,
		"Debug: toggle all skill cooldowns to 0 seconds. sm_rs_nocooldown [on|off]"
	);
	RS_Debug_OnPluginStart();
	
	/// 명령어 입력 
	RegConsoleCmd("rpg", RPG_MAIN_Menu);
	RegConsoleCmd("shop", SHOP_MAIN_Menu);
	RegConsoleCmd("rebuy", RepeatBuy);
	RegConsoleCmd("rpgshopmenu", SHOP_Rpg_Menu);
	/// 이 명령어는 건들지 않습니다.
	RegConsoleCmd("normalmenu", SHOP_Normal_Menu);
	RegConsoleCmd("specialmenu", SHOP_Special_Menu);
	RegConsoleCmd("abilitymenu", SHOP_Ability_Menu);
	RegConsoleCmd("pointsconfirm", CoinsConfirm);
	/// 여기까지
	RegConsoleCmd("rs", RPG_SHOP_MAIN_Menu);
	RegConsoleCmd("rshelp", RPG_SHOP_HELP_Menu);
	RS_SkillShortcut_Init();
	RegConsoleCmd("h", HealIncap);
	
	//////////////////////
	///// 경험치 관련 ////
	//////////////////////
	JocExp = CreateConVar("sm_JocExp","150",										"Jockey를 잡을시 얻는 경험치");
	HunExp = CreateConVar("sm_HunExp","150", 										"Hunter을 잡을시 얻는 경험치");
	ChaExp = CreateConVar("sm_ChaExp","150",										"Charger을 잡을시 얻는 경험치");
	SmoExp = CreateConVar("sm_SmoExp","150",										"Smoker을 잡을시 얻는 경험치");
	SpiExp = CreateConVar("sm_SpiExp","150",										"Spitter을 잡을시 얻는 경험치");
	BooExp = CreateConVar("sm_BooExp","150",										"Boomer을 잡을시 얻는 경험치");
	TakExp = CreateConVar("sm_TakExp","1500",										"Tank을 잡을시 얻는 경험치");
	WitExp = CreateConVar("sm_WitExp","200",										"Witch을 잡을시 얻는 경험치");
	WitExpOne = CreateConVar("sm_WitExp_One","100",									"Witch을 한방에 잡을시 얻는 추가 경험치");
	ComExp = CreateConVar("sm_ComExp","30",											"좀비를 잡을시 얻는 경험치");
	HelExp = CreateConVar("sm_HelExp","5",											"동료를 치료할시 얻는 경험치");
	RevExp = CreateConVar("sm_RevExp","5",											"동료에게 도움을 주었을시 얻는 경험치");
	DefExp = CreateConVar("sm_DefExp","5",											"동료를 살렸을시 얻는 경험치");
	
	///// 포인트 관련 /////

	JocCoin = CreateConVar("sm_JocCoin","5",										"Jockey을 잡을시 얻는 코인");
	HunCoin = CreateConVar("sm_HunCoin","5", 										"Hunter을 잡을시 얻는 코인");
	ChaCoin = CreateConVar("sm_ChaCoin","5",										"Charger을 잡을시 얻는 코인");
	SmoCoin = CreateConVar("sm_SmoCoin","5",										"Smoker을 잡을시 얻는 코인");
	SpiCoin = CreateConVar("sm_SpiCoin","5",										"Spitter을 잡을시 얻는 코인");
	BooCoin = CreateConVar("sm_BooCoin","5",										"Boomer을 잡을시 얻는 코인");
	TakCoin = CreateConVar("sm_TakCoin","50",										"Tank을 잡을시 얻는 코인");
	WitCoin = CreateConVar("sm_WitCoin","10",										"Witch을 잡을시 얻는 코인");
	WitCoinOne = CreateConVar("sm_WitCoin_One","5",									"Witch을 한방에 잡을시 얻는 추가 코인");
	ComCoin = CreateConVar("sm_ComCoin","1",										"일정수의 좀비를 잡으면 얻는 코인");
	ComLimitCount = CreateConVar("sm_Com_LimitCount","20",							"좀비를 얼마나 코인 잡아야 포인트가 오르는지 체크하는 카운트");
	ComShotCount = CreateConVar("sm_Com_ShotCount","0",								"좀비를 헤드샷으로 잡을시 추가 카운트");
	ComMiniCount = CreateConVar("sm_Com_MiniCount","0",								"좀비를 미니건으로 잡을시 추가 카운트");
	ComExpShot = CreateConVar("sm_Com_ExpShot","10",								"좀비 헤드샷 처치시 추가 경험치");
	ComExpMini = CreateConVar("sm_Com_ExpMini","5",									"좀비 미니건 처치시 추가 경험치");
	///// 스텟포인트 제한
	strlimit = CreateConVar("rpg_str_stp_limit","500",								"스탯 힘 제한");
	agilimit = CreateConVar("rpg_agi_stp_limit","100",								"스탯 민첩 제한");
	endurancelimit = CreateConVar("rpg_endurance_stp_limit","100",					"스탯 인내 제한");
	intelligencelimit = CreateConVar("rpg_intel_stp_limit","500",					"스탯 지능 제한");
	
	/////환생 관련
	reincarnationReqpoints = CreateConVar("points_reincarnation","500",				"환생 가격[계산 방법: 500+25]");
	reincarnationlv = CreateConVar("points_reincarnation_lv","70",					"환생 조건 레벨");
	lvuppoints = CreateConVar("points_lv_up_points","30",							"레벨업 가격[계산 방법: 30+5]");
	maxlevel = CreateConVar("rpg_max_level","80",									"최대레벨[생존자][최대 80까지]");
	maxreincarnation = CreateConVar("rpg_max_reincarnation","100",					"최대 환생 수[100 제한]");
	points_rpg_reaet_all = CreateConVar("points_rpg_reaet_all","200",				"전체 재분배 가격");
	
	/////플러그인 사용 유무 설정
	rpgsoncvar 				= CreateConVar("rpgs_on","1",							"RPG 켜기 끄기");
	rpgsonversus 			= CreateConVar("rpgs_on_versus","1",					"대전 모드에서 RPG 켜기 끄기");
	rpgsonrealism 			= CreateConVar("rpgs_on_realism","1",					"리얼리즘 모드에서 RPG 켜기 끄기");
	rpgsoncoop 				= CreateConVar("rpgs_on_coop","1",						"캠페인 모드에서 RPG 켜기 끄기");
	rpgsonscavenger 		= CreateConVar("rpgs_on_scavenger","1",					"스캐빈저 모드에서 RPG 켜기 끄기");
	rpgsonsurvival 			= CreateConVar("rpgs_on_survival","1",					"서바이벌 모드에서 RPG 켜기 끄기");
	
	pointsoncvar 			= CreateConVar("points_on","1",							"상점 켜기 끄기");
	pointsonversus 			= CreateConVar("points_on_versus","1",					"대전 모드에서 상점 켜기 끄기");
	pointsonrealism 		= CreateConVar("points_on_realism","1",					"리얼리즘 모드에서 상점 켜기 끄기");
	pointsoncoop 			= CreateConVar("points_on_coop","1",					"캠페인 모드에서 상점 켜기 끄기");
	pointsonscavenger 		= CreateConVar("points_on_scavenger","1",				"스캐빈저 모드에서 상점 켜기 끄기");
	pointsonsurvival 		= CreateConVar("points_on_survival","1",				"서바이벌 모드에서 상점 켜기 끄기");
	
	/////플러그인 기타 변수
	roundbuylimit = CreateConVar("oessence_reset_round","1",						"사용시 라운드마다 구매 횟수 초기화");
	pointsresetround2 = CreateConVar("buylimit_reset_round","1",					"사용시 라운드마다 구매 제한 초기화");
	
	
	////////////////////////
	///SHOP 구입메뉴 관련///
	////////////////////////
	/////체력관련
	points_health_adrenaline = CreateConVar("points_health_adrenaline","5",				"아드레날린 가격");
	points_health_pills = CreateConVar("points_health_pills","10",						"진통제 가격");
	points_health_medkit = CreateConVar("points_health_medkit","40",					"의료킷 가격");
	points_health_defib = CreateConVar("points_health_defib","100",						"전기충격기 가격");
	points_health_incapheal = CreateConVar("points_health_incapheal","10",				"무력화상태 회복 가격");
	points_health_heal = CreateConVar("points_health_heal","50",						"완전 회복 가격");
	
	/////라이플
	points_rifle_ak47 = CreateConVar("points_rifle_k47","15",							"AK47 라이플 가격");
	points_rifle_m16 = CreateConVar("points_rifle_rifle","15",							"M16A2 라이플 가격");
	points_rifle_desert = CreateConVar("points_rifle_desert","15",						"SCAR 라이플 가격");
	points_rifle_sg552 = CreateConVar("points_rifle_sg552","15",						"SG552 라이플 가격");
	
	/////머신건
	points_smg_silenced = CreateConVar("points_smg_silenceds","10",						"Silenced 가격");
	points_smg_mp5 = CreateConVar("points_smg_mp5","10",								"MP5서브머신건 가격");
	points_smg_smg = CreateConVar("points_smg_smg","10",								"서브머신건 가격");
	points_smg_m60 = CreateConVar("points_smg_m60","20",								"M60머신건 가격");
	
	/////저격총
	points_snp_hunting = CreateConVar("points_snp_hunting","15",						"Hunting저격총 가격");
	points_snp_awp = CreateConVar("points_snp_awp","15",								"AWP저격총 가격");
	points_snp_military = CreateConVar("points_snp_military","15",						"Military저격총 가격");
	points_snp_scout = CreateConVar("points_snp_scout","10",							"Scout저격총 가격");
	
	/////투척
	points_hup_pipebomb = CreateConVar("points_hup_pipebomb","10",						"파이프폭탄 가격");
	points_hup_molotov = CreateConVar("points_hup_molotov","15",						"화염병 가격");
	points_hup_vomitjar = CreateConVar("points_hup_vomitjar","10",						"부머토사물 가격");
	
	/////샷건
	points_shot_shotgun = CreateConVar("points_shot_shotgun","5",						"샷건 가격");
	points_shot_auto = CreateConVar("points_shot_autoshotgun","10",						"Auto삿건 가격");
	points_shot_spas = CreateConVar("points_shot_spasshot","10",						"SPAS샷건 가격.");
	points_shot_chrome = CreateConVar("points_shot_chromeshot","5",						"Chrome샷건 가격");
	
	/////권총
	points_pistol_pistol = CreateConVar("points_pistol_pistol","5",						"권총 가격");
	points_pistol_magnum = CreateConVar("points_pistol_magnum","5",						"데저트이글 가격");
	
	/////폭발물
	points_expl_explosive =  CreateConVar("points_expl_explosive","10",					"폭발탄 상자 가격");
	points_expl_incendiary = CreateConVar("points_expl_incendiary","10",				"소이탄 상자 가격");
	points_expl_firework = CreateConVar("points_expl_firework","20",					"폭죽상자 가격");
	
	/////근접무기
	points_melee_baseball_bat = CreateConVar("points_melee_baseball_bat","5",			"야구 방망이 가격");
	points_melee_cricket_bat = CreateConVar("points_melee_cricket_bat","5",				"크리켓 방망이 가격");
	points_melee_crowbar = CreateConVar("points_melee_rowbar","5",						"빠루 가격");
	points_melee_electric_guitar = CreateConVar("points_melee_electric_guitar","5",		"일렉 기타 가격");
	points_melee_fireaxe = CreateConVar("points_melee_fireaxe","5",						"도끼 가격");
	points_melee_frying_pan = CreateConVar("points_melee_frying_pan","5",				"프라이팬 가격"); 
	points_melee_katana = CreateConVar("points_melee_katana","5",						"카타나 가격");
	points_melee_tonfa = CreateConVar("points_melee_tonfa","5",							"경찰봉 가격");
	points_melee_machete = CreateConVar("points_melee_machete","5",						"정글도 가격");
	points_melee_chainsaw = CreateConVar("points_melee_chainsaw","5",					"전기톱 가격");
	points_melee_golfclub = CreateConVar("points_melee_golfclub","5",					"골프채 가격");
	points_melee_knife = CreateConVar("points_melee_knife","5",							"카스칼 가격");
	points_melee_shovel = CreateConVar("points_melee_shovel","5",						"삽 가격");
	points_melee_pitchfork = CreateConVar("points_melee_pitchfork","5",					"쇠스랑 가격");

	
	/////특수 아이템
	laserpoints = CreateConVar("points_price_lasersight","0",							"레이저 조준점 가격");
	respawnbesidememberpoints = CreateConVar("points_price_respawn_member","50",		"동료근처 부활 가격");
	ammobuy = CreateConVar("ammobuy_price", "5",										"탄약 충전 가격");
	suicidepoints = CreateConVar("points_price_su_suicide","100",						"자살 가격[생존자]");
	
	///// 제한 설정
	buyremainmax = CreateConVar("shop_buy_limit_ammo","5",								"탄약 구매 제한 횟수");
	buyremainmax2 = CreateConVar("shop_buy_limit_throws","5",							"투척물 구매 횟수 제한값");

	//// 능력 아이템
	Jump_Coins = CreateConVar("points_jump_Coins","3000",								"점프 강화 가격");
	Jumplimit = CreateConVar("points_jump_limit","1",									"점프 강화 제한수");
	AmmoUP_Coins = CreateConVar("points_ammoup_Coins","1500",							"탄약 강화 가격[계산 방법: 가격*(현재단계+1)]");
	AmmoUPlimit = CreateConVar("points_ammoup_limit","40",								"탄약 강화 최대 레벨");


	////후크이벤트[필수이므로 건들지 않습니다.]////
	HookEvent("round_start", 				Event_RoundStart, EventHookMode_Pre);
	HookEvent("round_end", 					RS_Pride_OnRoundEnd, EventHookMode_Pre);
	HookEvent("versus_round_start", 		Event_RoundStart);
	HookEvent("survival_round_start", 		Event_RoundStart);
	HookEvent("scavenge_round_start", 		Event_RoundStart);
	HookEvent("player_left_start_area", 	Event_Player_Left_Area);
	HookEvent("survivor_rescued", 			Event_Rescue);
	HookEvent("heal_success", 				Event_Heal_Success);
	HookEvent("revive_success", 			Event_Revive);
	HookEvent("defibrillator_used", 		Event_Defib);
	HookEvent("infected_death",  			Event_Common_Infected_Kill);
	HookEvent("witch_killed", 				Event_Witch_Kill);
	HookEvent("player_death", 				Event_Player_Death, EventHookMode_Pre);
	HookEvent("player_death", 				RS_WA2_OnPlayerDeath, EventHookMode_Post);
	HookEvent("player_spawn",				Event_Player_Spawn);
	HookEvent("tank_spawn",					RS_Tank_Spawn_Announce, EventHookMode_Post);
	HookEvent("player_hurt",				Event_Tank_Damage, EventHookMode_Post);
	HookEvent("infected_hurt", 				Event_Infected_Hurt);
	// 스킬 전용 변수
	HookEvent("weapon_fire",		 		Event_Weapon_Fire, EventHookMode_Post);
	HookEvent("weapon_reload",				RS_TacticalMagnum_WeaponReload, EventHookMode_Post);

	//레인저 차지샷 변수 : 수정하지 않아도 됨
	// Ranger Charge Shot: keep the skill handler separate from existing RPG event handlers.
	HookEvent("round_end", RS_ChargeShot_RoundEnd, EventHookMode_Pre);
	HookEvent("round_start", RS_ChargeShot_RoundStart, EventHookMode_Post);
	HookEvent("versus_round_start", RS_ChargeShot_RoundStart, EventHookMode_Post);
	HookEvent("survival_round_start", RS_ChargeShot_RoundStart, EventHookMode_Post);
	HookEvent("scavenge_round_start", RS_ChargeShot_RoundStart, EventHookMode_Post);
	HookEvent("player_spawn", RS_ChargeShot_PlayerSpawn, EventHookMode_Post);
	HookEvent("player_death", RS_ChargeShot_PlayerDeath, EventHookMode_Post);
	HookEvent("player_incapacitated", RS_ChargeShot_PlayerIncap, EventHookMode_Pre);
	HookEvent("player_incapacitated", Event_Player_Incapacitated, EventHookMode_Post);
	HookEvent("bullet_impact", RS_ChargeShot_BulletImpact, EventHookMode_Post);
	HookEvent("infected_hurt", RS_ChargeShot_InfectedHurt, EventHookMode_Pre);
	HookEvent("player_hurt", RS_ChargeShot_PlayerHurt, EventHookMode_Pre);
	HookEvent("weapon_fire", RS_ChargeShot_WeaponFire, EventHookMode_Post);
	HookEvent("player_hurt", Event_Player_Hurt, EventHookMode_Pre);

	rescuemultipler = 1;
	
	m_iClip1 = FindSendPropInfo("CBaseCombatWeapon", "m_iClip1");
	m_iClip2 = FindSendPropInfo("CBaseCombatWeapon", "m_iClip2");
	m_nUpgradedPrimaryAmmoLoaded = FindSendPropInfo("CTerrorGun", "m_nUpgradedPrimaryAmmoLoaded");
	m_upgradeBitVec = FindSendPropInfo("CTerrorGun", "m_upgradeBitVec");
	g_ActiveWeaponOffset = FindSendPropInfo("CBasePlayer", "m_hActiveWeapon");
	g_iNextPAttO = FindSendPropInfo("CBaseCombatWeapon","m_flNextPrimaryAttack");
	g_iZombieClassOffset = FindSendPropInfo("CTerrorPlayer", "m_zombieClass");
	RS_AgiSpeed_Init();
	RS_ResetAllSurvivorLaggedMovement();
	g_hSurvivorIncapHealth = FindConVar("survivor_incap_health");
	RS_InitCraftableAmmoWeapons();

	RS_ChargeShot_Init();
	RS_MachineGun_Init();
	
	////// 설정파일 생성
	AutoExecConfig(true,"RPG_SHOP_Su_In");
	
	RS_HookModeFlagConVars();
	RefreshModeFlags();

	StartPrepSDKCall(SDKCall_Player);
	PrepSDKCall_SetVirtual(512); //Windows PC
	//PrepSDKCall_SetVirtual(512); //Linux
	hRoundRespawn = EndPrepSDKCall();
	
	SetLevelUpExp();
	RS_Balance_OnPluginStart();
	g_iRS_PrideElectrocutionChance = RS_Balance_SkillInt(RS_SK_SWORDMASTER_SM_PRIDE_ELECTROCUTION_CHANCE);
}

//------------------------------------------------ 구분선 ------------------------------------------------//

///////////////////////////
///	맵 START/END 이벤트	///
///////////////////////////

stock void RS_InitCraftableAmmoWeapons()
{
	if (g_hCraftableAmmoWeapons != null)
		return;

	g_hCraftableAmmoWeapons = new StringMap();
	g_hCraftableAmmoWeapons.SetValue("weapon_autoshotgun", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_rifle", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_rifle_ak47", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_rifle_desert", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_rifle_sg552", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_smg", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_smg_silenced", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_smg_mp5", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_pumpshotgun", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_shotgun_chrome", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_shotgun_spas", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_hunting_rifle", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_sniper_military", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_sniper_awp", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_sniper_scout", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_rifle_m60", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_pistol_magnum", 1);
	g_hCraftableAmmoWeapons.SetValue("weapon_pistol", 1);
}

stock bool RS_IsCraftableAmmoWeapon(const char[] weaponname)
{
	int dummy;
	return g_hCraftableAmmoWeapons != null
		&& g_hCraftableAmmoWeapons.GetValue(weaponname, dummy);
}

#define RS_TC_AMMO_MAX 50
#define RS_TC_MAGNUM_MAX 30
#define RS_TC_F18_MAX 30
#define RS_TC_TURRET_MAX 50
#define RS_SPECIAL_AMMO_COOLDOWN 180.0
#define RS_SPECIAL_AMMO_INCENDIARY 1
#define RS_SPECIAL_AMMO_EXPLOSIVE 2

int g_iSpecialAmmoWeapon[MAXPLAYERS + 1];
int g_iSpecialAmmoCount[MAXPLAYERS + 1];
int g_iSpecialAmmoClip[MAXPLAYERS + 1];
int g_iSpecialAmmoBit[MAXPLAYERS + 1];
int g_iSpecialAmmoThinkRef[MAXPLAYERS + 1];
bool g_bSpecialAmmoHooked[MAXPLAYERS + 1];

stock bool RS_Tactician_CanCraftSpecialAmmo(int client)
{
	return client >= 1 && client <= MaxClients
		&& TC1_MALv[client] >= RS_TC_AMMO_MAX
		&& TC1_TMLv[client] >= RS_TC_MAGNUM_MAX
		&& TC2_F18Lv[client] >= RS_TC_F18_MAX
		&& TC2_SMLv[client] >= RS_TC_TURRET_MAX;
}

stock int RS_SpecialAmmo_Count(int client)
{
	int ammo = 4 * TC1_MALv[client];
	if (ammo < 1)
		ammo = 1;
	if (ammo > 255)
		ammo = 255;
	return ammo;
}

stock bool RS_SpecialAmmo_IsSupportedWeapon(const char[] weaponname)
{
	return RS_IsCraftableAmmoWeapon(weaponname)
		&& !StrEqual(weaponname, "weapon_pistol", false)
		&& !StrEqual(weaponname, "weapon_pistol_magnum", false)
		&& !StrEqual(weaponname, "weapon_rifle_m60", false)
		&& !StrEqual(weaponname, "weapon_grenade_launcher", false);
}

stock void RS_SpecialAmmo_UnhookWeapon(int client)
{
	int weapon = EntRefToEntIndex(g_iSpecialAmmoThinkRef[client]);
	if (weapon > MaxClients)
		SDKUnhook(weapon, SDKHook_ThinkPost, RS_SpecialAmmo_WeaponThink);
	g_iSpecialAmmoThinkRef[client] = 0;
}

stock void RS_SpecialAmmo_Stop(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	RS_SpecialAmmo_UnhookWeapon(client);
	g_iSpecialAmmoWeapon[client] = 0;
	g_iSpecialAmmoCount[client] = 0;
	g_iSpecialAmmoClip[client] = 0;
	g_iSpecialAmmoBit[client] = 0;
	if (g_bSpecialAmmoHooked[client])
	{
		SDKUnhook(client, SDKHook_PostThinkPost, RS_SpecialAmmo_PostThink);
		g_bSpecialAmmoHooked[client] = false;
	}
}

stock void RS_SpecialAmmo_ResetClient(int client)
{
	RS_SpecialAmmo_Stop(client);
}

// 장탄은 탄약 제작과 같이 직접 기록한다.
// 특수탄 종류는 upgrade_add로 등록한 뒤, 그 명령이 되돌린 기본 탄창을 스킬 탄약으로 다시 맞춘다.
stock void RS_SpecialAmmo_Write(int weapon, int ammo, int clipTarget, int ammoBit)
{
	if (weapon <= MaxClients || !IsValidEntity(weapon) || ammo < 1 || m_iClip1 <= 0)
		return;

	int clip = GetEntData(weapon, m_iClip1);
	if (clip < clipTarget)
	{
		SetEntData(weapon, m_iClip1, clipTarget, 4, true);
		clip = clipTarget;
	}

	if (m_upgradeBitVec > 0)
	{
		int bits = GetEntData(weapon, m_upgradeBitVec, 4);
		bits &= ~(RS_SPECIAL_AMMO_INCENDIARY | RS_SPECIAL_AMMO_EXPLOSIVE);
		bits |= ammoBit;
		SetEntData(weapon, m_upgradeBitVec, bits, 4, true);
	}

	if (m_nUpgradedPrimaryAmmoLoaded <= 0)
		return;

	if (ammo > clip)
		ammo = clip;
	if (ammo > 255)
		ammo = 255;
	SetEntData(weapon, m_nUpgradedPrimaryAmmoLoaded, ammo, 1, true);
}

// 무기 처리가 끝난 뒤에 확인한다. 한 발씩 줄어든 것은 사격으로 두고,
// 기본 탄창으로 한 번에 내려가거나 특수탄 표시가 빠진 것만 다시 맞춘다.
stock void RS_SpecialAmmo_Maintain(int client, int weapon)
{
	if (client < 1 || client > MaxClients || weapon <= MaxClients || !IsValidEntity(weapon))
	{
		if (client >= 1 && client <= MaxClients)
			RS_SpecialAmmo_Stop(client);
		return;
	}

	if (HasEntProp(weapon, Prop_Send, "m_bInReload")
		&& GetEntProp(weapon, Prop_Send, "m_bInReload") != 0)
	{
		RS_SpecialAmmo_Stop(client);
		return;
	}

	int clip = (m_iClip1 > 0) ? GetEntData(weapon, m_iClip1) : 0;
	int clipTarget = g_iSpecialAmmoClip[client];
	int want = g_iSpecialAmmoCount[client];
	if (clip <= 0 && want <= 0)
	{
		RS_SpecialAmmo_Stop(client);
		return;
	}

	int loaded = 0;
	if (m_nUpgradedPrimaryAmmoLoaded > 0)
		loaded = GetEntData(weapon, m_nUpgradedPrimaryAmmoLoaded, 1);

	bool bitsMissing = false;
	if (m_upgradeBitVec > 0)
		bitsMissing = (GetEntData(weapon, m_upgradeBitVec, 4) & g_iSpecialAmmoBit[client]) == 0;

	if (clip + 1 < clipTarget || bitsMissing)
		RS_SpecialAmmo_Write(weapon, want, clipTarget, g_iSpecialAmmoBit[client]);
	else if (loaded + 1 < want)
		RS_SpecialAmmo_Write(weapon, want, clip, g_iSpecialAmmoBit[client]);
	else
	{
		g_iSpecialAmmoClip[client] = clip;
		g_iSpecialAmmoCount[client] = loaded;
	}
}

public void RS_SpecialAmmo_PostThink(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	int weapon = EntRefToEntIndex(g_iSpecialAmmoWeapon[client]);
	if (weapon == INVALID_ENT_REFERENCE)
	{
		RS_SpecialAmmo_Stop(client);
		return;
	}

	RS_SpecialAmmo_Maintain(client, weapon);
}

public void RS_SpecialAmmo_WeaponThink(int weapon)
{
	int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;
	if (EntRefToEntIndex(g_iSpecialAmmoWeapon[client]) != weapon)
		return;

	RS_SpecialAmmo_Maintain(client, weapon);
}

stock bool RS_SpecialAmmo_Apply(int client, int weapon, int ammo, bool explosive)
{
	if (weapon <= MaxClients || !IsValidEntity(weapon) || ammo < 1)
		return false;

	int savedClip = (m_iClip1 > 0) ? GetEntData(weapon, m_iClip1) : 0;
	if (savedClip < 0)
		savedClip = 0;

	int clipTarget = savedClip;
	if (clipTarget < ammo)
		clipTarget = ammo;

	int ammoBit = explosive ? RS_SPECIAL_AMMO_EXPLOSIVE : RS_SPECIAL_AMMO_INCENDIARY;
	if (GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == weapon)
	{
		CheatCommand(client, "upgrade_add",
			explosive ? "EXPLOSIVE_AMMO" : "INCENDIARY_AMMO");
	}

	g_iSpecialAmmoWeapon[client] = EntIndexToEntRef(weapon);
	g_iSpecialAmmoCount[client] = ammo;
	g_iSpecialAmmoClip[client] = clipTarget;
	g_iSpecialAmmoBit[client] = ammoBit;
	RS_SpecialAmmo_Write(weapon, ammo, clipTarget, ammoBit);

	RS_SpecialAmmo_UnhookWeapon(client);
	SDKHook(weapon, SDKHook_ThinkPost, RS_SpecialAmmo_WeaponThink);
	g_iSpecialAmmoThinkRef[client] = EntIndexToEntRef(weapon);

	if (!g_bSpecialAmmoHooked[client])
	{
		SDKHook(client, SDKHook_PostThinkPost, RS_SpecialAmmo_PostThink);
		g_bSpecialAmmoHooked[client] = true;
	}
	return true;
}

stock void RS_SpecialAmmo_Cast(int client)
{
	if (!TC1_SABL[client] || !RS_Tactician_CanCraftSpecialAmmo(client))
		return;

	char weaponname[64];
	GetClientWeapon(client, weaponname, sizeof(weaponname));
	if (!RS_SpecialAmmo_IsSupportedWeapon(weaponname))
	{
		PrintHintText(client, "이 무기는 탄약을 제작할 수 없습니다.");
		return;
	}

	int ent = GetEntDataEnt2(client, g_ActiveWeaponOffset);
	int ammo = RS_SpecialAmmo_Count(client);
	bool explosive = (GetRandomInt(0, 1) == 1);
	if (!RS_SpecialAmmo_Apply(client, ent, ammo, explosive))
		return;

	TC1_SABL[client] = false;
	TC1_SAHandle[client] = RS_CreateCooldownTimer(
		RS_Rebirth_ModifyCooldown(client, RS_SPECIAL_AMMO_COOLDOWN),
		TC1_SADelay,
		GetClientUserId(client));
	if (TC1_SAHandle[client] == INVALID_HANDLE)
		TC1_SABL[client] = true;

	PrintToChat(client, "\x04[RS] \x03스킬 \x04특수탄 제작\x03이 시전되었습니다.");
	if (IsSoundPrecached(SOUND_MABL_SKILL_USE))
		EmitSoundToAll(SOUND_MABL_SKILL_USE, client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);
	PrintToChat(client, "\x04[RS] \x03%s \x04%d\x03발 제작완료",
		explosive ? "폭발탄" : "화염탄", ammo);
	PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04%.0f\x03초",
		RS_Rebirth_ModifyCooldown(client, RS_SPECIAL_AMMO_COOLDOWN));
	SetSkillCooldown(client, RS_SPECIAL_AMMO_COOLDOWN, TC1_SACoolTime[client]);
}

//매 프레임에 대한 옵션
public OnGameFrame()
{
	new Float:gameTime = GetGameTime();
	RS_Pride_OnZedTimeFrame();

	for (new i = 1; i <= MaxClients; i++)
	{
		if (!IsValidClient(i) || GetClientTeam(i) != TEAM_SURVIVOR)
			continue;

		RS_SwordMaster_OnGameFrame(i);

		// 기존에는 매 프레임마다 0.1초 타이머를 2개씩 생성하여
		// 타이머가 폭증할 수 있었다. 플레이어별 0.1초 주기로 제한한다.
		if (gameTime >= g_fNextStatusUpdate[i])
		{
			g_fNextStatusUpdate[i] = gameTime + 0.1;
			RebuildStatus(i);

			if (!WA1_BSActive[i] && IsPlayerAlive(i) && !IsPlayerIncap(i) && g_bRPGDataLoaded[i])
				RPG_ApplyHealthStat(i, false);
		}

		// 스킬 ready 폴링은 쿨다운 보완용 — 1초 주기로 충분
		if (gameTime >= g_fNextSkillReadyCheck[i])
		{
			g_fNextSkillReadyCheck[i] = gameTime + 1.0;
			EnsureSkillReadyIfCooldownDone(i);
		}

		if (Jump[i] > 0)
			DoubleJump(i);

		// 이전 프레임 melee_speed로 보정한 뒤, 이번 프레임 속도를 갱신한다.
		MA_ProcessClientMelee(i, gameTime);

		//소드마스터 광속검 0레벨 또는 모든 플레이어의 기본 근접 공격 속도
		melee_speed[i] = 0.85;

		// 소드마스터
		if (JD[i] == 5 && SM_GSLv[i] > 0)
		{
			SM_GS_Chance[i] = GetRandomInt(1, 100);

			new Float:prideBonus = (SM2_PDLv[i] * 0.003) + (reincarnation[i] * 0.001);
			melee_speed[i] = 0.50 - prideBonus;

			if (SM_GS_Chance[i] > 2 && SM_GS_Chance[i] < SM_GSLv[i])
			{
				melee_speed[i] = 0.50
					- (SM_GSLv[i] * 0.005)
					- prideBonus;
			}
		}

		// 긍지 Lv.30: 각성한 치명적 속도
		RS_Pride_OnGameFrame(i);
		RS_TacticalMagnum_OnGameFrame(i);
	}

}

//맵 시작 시 초기 작업
public OnConfigsExecuted()
{
	RS_Balance_OnConfigsExecuted();
}

public OnMapStart()
{
	RS_AgiSpeed_ForceResync();
	RS_ClearAndResetAllSurvivorMovement();
	RS_Debug_OnMapStart();
	RS_Balance_OnMapStart();

	RS_Data_OnMapStart();
	RefreshModeFlags();
	RS_Pride_Precache();

	g_iRPGHealthOffset = -1;
	g_iRPGMaxHealthOffset = -1;

	for (new i = 1; i <= MaxClients; i++)
	{
		g_hRPGHealthSpawnTimer[i] = INVALID_HANDLE;
		g_iRPGHealthSpawnAttempts[i] = 0;
		g_iMAEntid[i] = -1;
		g_flMANextTime[i] = -1.0;
	}

	RS_AirStrike_ResetAllState();
	RS_MA2_OnMapStart();
	RS_SwordMaster_ResetMap();
	RS_Pride_OnMapStart();
	RS_WA2_OnMapStart();
	RS_RebirthSkills_OnMapStart();
	for (new i = 0; i < sizeof(g_PowerEnhanceSuppressHurt); i++)
		g_PowerEnhanceSuppressHurt[i] = false;

	for (new i = 1; i <= MaxClients; i++)
		g_flPowerEnhanceNextCharge[i] = 0.0;

	// 맵 시작 시 난이도 관련 초기화
	RS_Difficulty_OnMapStart();

	// 새 맵 시작 시 모든 액티브 스킬 쿨타임 종료 시각 초기화
	ResetAllSkillCooldowns();
	AM2_LF_OnMapStart();

	// 맵 최초 로드 포함: 스킬 사용 가능 플래그 복구
	InitAllSkillReadyFlags();

	RS_Ranger_Precache();
	RS_ChargeShot_Precache();
	RS_ChargeShot_OnMapStart();
	RS_AirStrike_Precache();
	RS_MA2_Precache();
	RS_MachineGun_OnMapStart();
	PrecacheModel("models/props_junk/propane_tank001a.mdl", true);
	PrecacheModel("models/sprites/glow01.spr", true);
	g_BeamSprite = PrecacheModel("materials/sprites/laserbeam.vmt");
	g_HaloSprite = PrecacheModel("materials/sprites/halo01.vmt");
	g_GlowSprite = PrecacheModel("materials/sprites/glow01.vmt");

	//Precache Bill
	PrecacheModel("models/survivors/survivor_namvet.mdl");
	//Precache L4D1 Survivors
	PrecacheModel("models/survivors/survivor_teenangst.mdl");
	PrecacheModel("models/survivors/survivor_biker.mdl");
	PrecacheModel("models/survivors/survivor_manager.mdl");
	//Precache M60
	PrecacheModel("models/v_models/v_m60.mdl");
	PrecacheModel("models/w_models/weapons/w_m60.mdl");
	//Precache CSS Weapons
	PrecacheModel("models/v_models/v_rif_sg552.mdl");
	PrecacheModel("models/w_models/weapons/w_rifle_sg552.mdl");
	PrecacheModel("models/v_models/v_snip_awp.mdl");
	PrecacheModel("models/w_models/weapons/w_sniper_awp.mdl");
	PrecacheModel("models/v_models/v_snip_scout.mdl");
	PrecacheModel("models/w_models/weapons/w_sniper_scout.mdl");
	PrecacheModel("models/v_models/v_smg_mp5.mdl");
	PrecacheModel("models/w_models/weapons/w_smg_mp5.mdl");
	PrecacheModel("models/v_models/v_knife_t.mdl");
	PrecacheModel("models/w_models/weapons/w_knife_t.mdl");
	//Precache Melee Weapons
	PrecacheModel("models/weapons/melee/v_golfclub.mdl");
	PrecacheModel("models/weapons/melee/w_golfclub.mdl");
	PrecacheModel("models/weapons/melee/v_bat.mdl");
	PrecacheModel("models/weapons/melee/w_bat.mdl");
	PrecacheModel("models/weapons/melee/v_riotshield.mdl");
	PrecacheModel("models/weapons/melee/w_riotshield.mdl");
	PrecacheModel("models/weapons/melee/v_tonfa.mdl");
	PrecacheModel("models/weapons/melee/w_tonfa.mdl");
	//Precache Misc
	PrecacheModel("models/v_models/v_bile_flask.mdl");	
	PrecacheModel("models/w_models/weapons/w_eq_bile_flask.mdl");
	PrecacheModel("models/w_models/weapons/v_cola.mdl");
	PrecacheModel("models/w_models/weapons/W_cola.mdl");
	PrecacheModel("models/weapons/melee/v_gnome.mdl");
	PrecacheModel("models/weapons/melee/w_gnome.mdl");
	//Precache Cabinet
	PrecacheModel("models/props_unique/guncabinet01_main.mdl");
	PrecacheModel("models/props_crates/supply_crate02_gib2.mdl");
	
	
	PrecacheSound(SOUND_TRACING, true);
	PrecacheSound(SOUND_IMPACT01, true);
	PrecacheSound(SOUND_IMPACT02, true);
	PrecacheSound(SOUND_IMPACT03, true);
	PrecacheSound(SOUND_FREEZE, true);
	PrecacheSound(SOUND_BEEP01, true);
	PrecacheSound(SOUND_LIGHTNIG, true);
	PrecacheSound("ambient/fire/gascan_ignite1.wav", true);
	PrecacheSound(SOUND_MABL_SKILL_USE, true);
	if (!IsSoundPrecached(SOUND_MABL_SKILL_USE))
	{
		LogError("[RS] 탄약 제작 사운드 precache 실패: %s. 서버에 VPK가 마운트되어 있고 내부 경로를 확인하세요.", SOUND_MABL_SKILL_USE);
	}
	RS_Awakening_Precache();

	PrecacheParticle("molotov_explosion");
	PrecacheParticle("molotov_explosion_child_burst");
	PrecacheParticle("boomer_explode");
	PrecacheParticle("st_elmos_fire");
	PrecacheParticle("muzzle_flash");
	PrecacheParticle("embers_small_01");
	PrecacheParticle("fire_medium_01_glow");
	RS_Blessing_Precache();
	RS_SwordMaster_Precache();

	// RS_Satellite_Canon.sp (Fireball) 모듈 전용 리소스 - 모듈 자체 함수로 위임
	// (glow 스프라이트 / 파이어볼 파티클 9종 / 착탄 사운드 2종)
	RS_Satellite_Canon_Precache();

	// 모든 클라이언트 파이어볼 상태 강제 초기화
	for (int i = 1; i <= MaxClients; i++)
	{
		Fireball_ResetClient(i);
		RS_Blessing_ResetClient(i);
	}
	
	new String:CurrentMode[64];
	Gamemode = FindConVar("mp_gamemode");
	GetConVarString(Gamemode, CurrentMode, sizeof(CurrentMode));

	if(GetConVarInt(roundbuylimit) > 0) // 라운드 구매 횟수 초기화 허용
	{
		for (new i = 1; i <= MaxClients; i++)
		{
			ammobuyremain[i] = 0; // 탄약 구매 횟수
			pipebombbuyremain[i] = 0; // 파이프 구매 횟수
			molotovbuyremain[i] = 0; // 화염병 구매 횟수
			bilebuyremain[i] = 0; // 담즙 구매 횟수
			fireworkbuyremain[i] = 0; // 폭죽상자 구매 횟수
		}
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//

//////////////////////////
///라운드START/END이벤트///
//////////////////////////

public Action:Event_RoundStart(Handle:event, const String:name[], bool:dontBroadcast)
{
	RS_AgiSpeed_ForceResync();
	RS_ClearAndResetAllSurvivorMovement();

	for (new client = 1; client <= MaxClients; client++)
		RS_Data_ApplyMapCoinLimit(client);

	RS_Pride_OnRoundStart();
	RS_SwordMaster_GiveKatanaOnRoundStart();
	
	if(GetConVarInt(roundbuylimit) > 0) // 라운드 구매 횟수 초기화 허용
	{
		for (new i = 1; i <= MaxClients; i++)
		{
			ammobuyremain[i] = 0; // 탄약 구매 횟수
			pipebombbuyremain[i] = 0; // 파이프 구매 횟수
			molotovbuyremain[i] = 0; // 화염병 구매 횟수
			bilebuyremain[i] = 0; // 담즙 구매 횟수
			fireworkbuyremain[i] = 0; // 폭죽상자 구매 횟수
		}
	}
	//	홀리심볼 초기화
	PHSU = false;
	HolySymbol_ClearEffects();
	AM2_LF_OnRoundStart();
	
	InitAllSkillReadyFlags();
}

//------------------------------------------------ 구분선 ------------------------------------------------//

/////////////////////////
///플레이어 관련 이벤트	///
/////////////////////////

//플레이어가 게임에 접속한 경우
public OnClientConnected(client) 
{
	RS_Debug_OnClientConnected(client);
	g_bRPGDataAuthorized[client] = false;
	g_bRPGDataLoaded[client] = false;
	g_bRPGDataDirty[client] = false;
	RS_Data_ClearSteamCache(client);
	RS_ResetClientRPGData(client);
	RS_ChargeShot_ResetClient(client);
	RS_Ranger_ResetClient(client);
	g_iRangerLegacyStrRefunded[client] = 0;
	g_iTankPendingCoins[client] = 0;
	g_iTankPendingExp[client] = 0;
	RS_MA2_HPW_ResetClient(client);
	RS_SkillShortcut_ResetClient(client);
	RS_MA2_OnClientConnected(client);
	RS_RebirthSkills_ClientConnected(client);
	RS_SwordMaster_ResetClient(client);
	RS_Pride_OnClientConnected(client);
	RS_TacticalMagnum_ResetClient(client);
	g_bHolySymbolGlowApplied[client] = false;
	g_bMA1_PWGlowApplied[client] = false;
	ResetSkillCooldowns(client);
	AM2_LFBL[client] = false;
	AM2_LFHandle[client] = INVALID_HANDLE;
	AM2_LFFieldHandle[client] = INVALID_HANDLE;
	AM2_LFEndTime[client] = 0.0;
	AM2_LFNextDamageTime[client] = 0.0;
	MA1_PWActive[client] = false;
	MA1_PWBL[client] = true;
	MA1_PWEndTime[client] = 0.0;
	g_flPowerEnhanceNextFire[client] = 0.0;
	g_flPowerEnhanceNextCharge[client] = 0.0;

	if (!IsFakeClient(client)) 
	{
		PrintToChatAll("\x04%N\x03 님이 로딩 중입니다.", client);
	}
}

//플레이어가 연결이 끊어졌거나 게임을 나간 경우
public void OnClientDisconnect(int client)
{
	if (client >= 1 && client <= MaxClients)
	{
		RS_ChargeShot_ResetClient(client);
		RS_Ranger_ResetClient(client);
		RS_Tank_ResetDamage(client);
		g_iTankPendingCoins[client] = 0;
		g_iTankPendingExp[client] = 0;
		RS_MA2_HPW_ResetClient(client);
		RS_SpecialAmmo_ResetClient(client);
		RS_SkillShortcut_ResetClient(client);
		RS_MA2_OnClientDisconnect(client);
		RS_SwordMaster_ResetClient(client);
		RS_Pride_OnClientDisconnect(client);
		RS_TacticalMagnum_ResetClient(client);
		RS_Difficulty_OnClientDisconnect(client);
		AM2_LF_OnClientDisconnect(client);
		// Save the stored skill levels before the rebirth module clears them.
		// 저장 생략 플래그는 이 호출 뒤에 지운다.
		RS_Data_ClientDisconnect(client);
		RS_Debug_OnClientDisconnect(client);
		RS_RebirthSkills_OnClientDisconnect(client);
		// 접속 종료 시 남아 있는 액티브 스킬 타이머 정리
		KillSkillTimer(TC1_MAHandle[client]);
		KillSkillTimer(TC1_SAHandle[client]);
		KillSkillTimer(MA1_BTHandle[client]);
		KillSkillTimer(BS1_HSHandle[client]);
		KillSkillTimer(BS1_BHandle[client]);
		KillSkillTimer(ResetBS1_HSHandle[client]);
		KillSkillTimer(AM1_INHandle[client]);
		KillSkillTimer(AM1_BZHandle[client]);
		KillSkillTimer(PG_DBHandle[client]);
		KillSkillTimer(TC2_F18Handle[client]);
		RS_AirStrike_ResetClient(client);
		KillSkillTimer(TC2_SMHandle[client]);
		RS_MachineGun_OnClientDisconnect(client);
		RS_WA2_OnClientDisconnect(client);
		KillSkillTimer(BS2_GSHandle[client]);
		KillSkillTimer(MA1_PWHandle[client]);
		KillSkillTimer(MA1_PWBuffEndHandle[client]);
		Fireball_ResetClient(client);
		RS_Blessing_ResetClient(client);
		MA1_PWActive[client] = false;
		MA1_PWBL[client] = false;
		MA1_PWEndTime[client] = 0.0;
		g_bMA1_PWGlowApplied[client] = false;
		PowerEnhance_ClearPersistentBeam(client);
		g_flPowerEnhanceNextCharge[client] = 0.0;

		// 파이어볼 상태 초기화
		Fireball_ResetClient(client);

		ResetSkillCooldowns(client);
		if (g_hRPGHealthSpawnTimer[client] != INVALID_HANDLE)
		{
			KillTimer(g_hRPGHealthSpawnTimer[client]);
			g_hRPGHealthSpawnTimer[client] = INVALID_HANDLE;
		}
		g_iRPGHealthSpawnAttempts[client] = 0;
		g_fNextStatusUpdate[client] = 0.0;
		g_fAgiSpeedSent[client] = 1.0;
		g_bGenesisZoomDown[client] = false;
		BS2_GSU[client] = false;
		BS2_GSU2[client] = false;
	}
	WA1_BSBL[client] = false;
	WA1_BSActive[client] = false;
	WA1_BS_StopFlameParticle(client);
	KillBioShieldTimer(WA1_BSHandle[client]);
	KillBioShieldTimer(WA1_BSHealHandle[client]);
	KillBioShieldTimer(WA1_BSSoundHandle[client]);
	KillBioShieldTimer(WA1_BSBeaconHandle[client]);
	KillBioShieldTimer(ResetWA1_BSHandle[client]);

	if (client <= 0 || client > MaxClients)
		return;

	if (IsFakeClient(client))
		return;

	// 퇴장 메시지
	PrintToChatAll("\x04%N\x03 님이 게임을 나갔습니다.",client);

	// 홀리심볼 처리
	if (PHSU && BS1_HS_Cheak[client])
	{
		PHSU = false;
		HolySymbol_ClearEffects();
		BS1_HS_Cheak[client] = false;

		PrintToChatAll(
			"\x04[RS] %N \x03님이 게임을 나가 홀리심볼 작동이 중단되었습니다.",
			client
		);
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//
// 엔티티의 바운딩 박스 중심 좌표를 구함
public Action:GetEntityAbsOrigin(entity,Float:origin[3])
{
	/* Get target posision */
	decl Float:mins[3], Float:maxs[3];
	GetEntPropVector(entity,Prop_Send,"m_vecOrigin",origin);
	GetEntPropVector(entity,Prop_Send,"m_vecMins",mins);
	GetEntPropVector(entity,Prop_Send,"m_vecMaxs",maxs);
	
	origin[0] += (mins[0] + maxs[0]) * 0.5;
	origin[1] += (mins[1] + maxs[1]) * 0.5;
	origin[2] += (mins[2] + maxs[2]) * 0.5;
}

/// 플레이어가 지역에서 벗어날경우
public Action:Event_Player_Left_Area(Handle:event, String:event_name[], bool:dontBroadcast)
{
	PrintToChatAll("\x01[\x03SYSTEM\x01] \x05생존자팀\x01이 \x03은신처\x01를 떠났습니다.");
	playerleft = true;
	PrintToChatAll("\x04:: 사용할 수 있는 명령어 ::");
	PrintToChatAll("\x04/rs, /rpg, /shop, /rebuy, /rshelp, /6, /7");
	PrintToChatAll("\x04플러그인 버전: Dev");
}

//============================================================
// 홀리심볼 대상 효과
//============================================================
stock void HolySymbol_ApplyToClient(int client, bool playEffect)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client)
		|| GetClientTeam(client) != TEAM_SURVIVOR)
		return;

	if(!g_bHolySymbolGlowApplied[client])
	{
		g_iHolySymbolPrevGlowType[client] = GetEntProp(client, Prop_Send, "m_iGlowType");
		g_iHolySymbolPrevGlowColor[client] = GetEntProp(client, Prop_Send, "m_glowColorOverride");
		g_iHolySymbolPrevGlowRange[client] = GetEntProp(client, Prop_Send, "m_nGlowRange");
		g_bHolySymbolGlowApplied[client] = true;
	}

	SetEntProp(client, Prop_Send, "m_iGlowType", 3);
	SetEntProp(client, Prop_Send, "m_glowColorOverride", 253 | (220 << 8) | (92 << 16));
	SetEntProp(client, Prop_Send, "m_nGlowRange", 0);

	if(playEffect)
	{
		decl Float:position[3];
		GetClientAbsOrigin(client, position);
		position[2] += 40.0;
		EmitSoundToClient(client, "ambient/fire/gascan_ignite1.wav");
		Create_Particle("embers_small_01", position, 2.0);
	}
}

stock void HolySymbol_ClearEffects()
{
	for(new client = 1; client <= MaxClients; client++)
	{
		if(!g_bHolySymbolGlowApplied[client])
			continue;

		if(IsClientInGame(client))
		{
			SetEntProp(client, Prop_Send, "m_iGlowType", g_iHolySymbolPrevGlowType[client]);
			SetEntProp(client, Prop_Send, "m_glowColorOverride", g_iHolySymbolPrevGlowColor[client]);
			SetEntProp(client, Prop_Send, "m_nGlowRange", g_iHolySymbolPrevGlowRange[client]);
		}
		g_bHolySymbolGlowApplied[client] = false;
	}
}

//============================================================
// RPG 체력 스탯 중앙 적용
//============================================================
stock int RPG_CalculateMaxHealth(int client)
{
	if(client < 1 || client > MaxClients)
		return 100;

	int job = JD2[client] > 0 ? JD2[client] : JD[client];
	float reincarnationHealthPerLevel = 0.0;
	switch (job)
	{
		case 1: reincarnationHealthPerLevel = 10.1; // 전술가
		case 2: reincarnationHealthPerLevel = 9.1;  // 레인저
		case 3: reincarnationHealthPerLevel = 20.0; // 팔라딘
		case 4: reincarnationHealthPerLevel = 9.2;  // 아크메이지
		case 5: reincarnationHealthPerLevel = 10.2; // 소드마스터
		case 6: reincarnationHealthPerLevel = 10.3; // 마이스터
		case 7: reincarnationHealthPerLevel = 9.3;  // 비숍
	}

	int maxHealth = RoundToNearest(
		100.0
		+ (float(Lv[client]) * 7.6)
		+ (float(reincarnation[client]) * reincarnationHealthPerLevel)
	);
	if (JD2[client] == 3 && WA2_DOELv[client] >= 10)
		maxHealth = RoundToNearest(float(maxHealth) * 1.10);

	return (maxHealth < 100) ? 100 : maxHealth;
}

// 같은 타격이 hurt 이벤트와 TakeDamagePost에 둘 다 들어와도 회복은 1회만 적용한다.
int g_iRS_LifestealTick[2049];
int g_iRS_LifestealAttacker[2049];

stock void RS_SwordMaster_ApplyLifesteal(int client, int target, int damageType, const char[] weaponname)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || IsPlayerIncap(client)
		|| JD[client] != 5 || SM_LSLv[client] <= 0)
	{
		return;
	}

	if(target < 1 || target >= sizeof(g_iRS_LifestealTick))
		return;

	// 사망 모션 중인 Tank를 때리면 회복되지 않는다. 막타는 피해 전에 살아 있었으므로 제외되지 않는다.
	if(target <= MaxClients && RS_IsTankDeathAnimHit(target))
		return;

	// 번개검 피해(DMG_SHOCK)는 근접 타격과 같은 프레임에 다시 들어온다.
	if((damageType & DMG_SHOCK) != 0)
		return;

	// GetClientWeapon은 근접 타격 시점에 비어 있거나 "melee"만 넘어온다.
	// weapon_melee 문자열만 보면 회복이 빠지므로, 상한과 같은 활성 무기 판정을 쓴다.
	// 미니건·화염·폭발처럼 근접이 아닌 지속 피해는 IsSurvivorMeleeHit에서 제외한다.
	if(!IsSurvivorMeleeHit(client, damageType, weaponname))
		return;

	int tick = GetGameTickCount();
	if(g_iRS_LifestealTick[target] == tick && g_iRS_LifestealAttacker[target] == client)
		return;

	g_iRS_LifestealTick[target] = tick;
	g_iRS_LifestealAttacker[target] = client;

	RequestFrame(RS_SwordMaster_ApplyLifestealFrame, GetClientUserId(client));
}

public void RS_SwordMaster_ApplyLifestealFrame(any userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || IsPlayerIncap(client)
		|| JD[client] != 5 || SM_LSLv[client] <= 0)
	{
		return;
	}

	int healAmount = RS_SwordMaster_GetLifestealHealAmount(client);
	if(healAmount <= 0)
		return;

	// 최대 체력이 갱신되기 전에 회복하면 엔진이 m_iMaxHealth로 다시 깎는다.
	RPG_ApplyHealthStat(client, false);

	int maxHealth = RPG_EnsureHealthOffsets(client)
		? GetEntData(client, g_iRPGMaxHealthOffset, 4)
		: 0;
	if(maxHealth < 100)
		maxHealth = RPG_CalculateMaxHealth(client);

	int currentHealth = GetClientHealth(client);
	if(currentHealth <= 0 || currentHealth >= maxHealth)
		return;

	int newHealth = currentHealth + healAmount;
	if(newHealth > maxHealth)
		newHealth = maxHealth;

	SetEntProp(client, Prop_Data, "m_iHealth", newHealth);
}

public void Event_Player_Incapacitated(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if(client < 1 || client > MaxClients || !IsClientInGame(client)
		|| IsFakeClient(client) || GetClientTeam(client) != TEAM_SURVIVOR)
	{
		return;
	}

	int baseIncapHealth = 300;
	if(g_hSurvivorIncapHealth != INVALID_HANDLE)
		baseIncapHealth = GetConVarInt(g_hSurvivorIncapHealth);

	int maxHealth = RPG_CalculateMaxHealth(client);
	int scaledIncapHealth = RoundToNearest(float(baseIncapHealth) + float(maxHealth) * 0.25);
	if(scaledIncapHealth < baseIncapHealth)
		scaledIncapHealth = baseIncapHealth;

	SetEntProp(client, Prop_Data, "m_iHealth", scaledIncapHealth);
}

stock bool RPG_EnsureHealthOffsets(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return false;

	if(g_iRPGHealthOffset == -1)
		g_iRPGHealthOffset = FindDataMapOffs(client, "m_iHealth");

	if(g_iRPGMaxHealthOffset == -1)
		g_iRPGMaxHealthOffset = FindDataMapOffs(client, "m_iMaxHealth");

	return (g_iRPGHealthOffset != -1 && g_iRPGMaxHealthOffset != -1);
}

stock bool RPG_ApplyHealthStat(int client, bool fullHeal = false)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return false;

	if(!IsPlayerAlive(client) || !RPG_EnsureHealthOffsets(client))
		return false;

	new maxHealth = RPG_CalculateMaxHealth(client);

	new currentHealth = GetEntData(client, g_iRPGHealthOffset, 4);
	new currentMaxHealth = GetEntData(client, g_iRPGMaxHealthOffset, 4);

	if(currentMaxHealth != maxHealth)
		SetEntData(client, g_iRPGMaxHealthOffset, maxHealth, 4, true);

	if(fullHeal)
	{
		SetEntData(client, g_iRPGHealthOffset, maxHealth, 4, true);
	}
	else if(currentHealth > maxHealth)
	{
		SetEntData(client, g_iRPGHealthOffset, maxHealth, 4, true);
	}

	return true;
}

stock void RPG_StartHealthSpawnApply(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return;

	if(g_hRPGHealthSpawnTimer[client] != INVALID_HANDLE)
	{
		KillTimer(g_hRPGHealthSpawnTimer[client]);
		g_hRPGHealthSpawnTimer[client] = INVALID_HANDLE;
	}

	g_iRPGHealthSpawnAttempts[client] = 0;
	g_hRPGHealthSpawnTimer[client] = CreateTimer(
		RPG_HEALTH_SPAWN_RETRY_INTERVAL,
		Timer_RPGHealthSpawnApply,
		GetClientUserId(client),
		TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
	);
}

public Action Timer_RPGHealthSpawnApply(Handle timer, any userid)
{
	new client = GetClientOfUserId(userid);

	if(client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return Plugin_Stop;

	g_iRPGHealthSpawnAttempts[client]++;

	if(!IsPlayerAlive(client))
		return Plugin_Continue;

	if(g_bRPGDataLoaded[client])
	{
		if(!WA1_BSActive[client])
			RPG_ApplyHealthStat(client, true);

		g_hRPGHealthSpawnTimer[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	if(g_iRPGHealthSpawnAttempts[client] >= RPG_HEALTH_SPAWN_MAX_ATTEMPTS)
	{
		g_hRPGHealthSpawnTimer[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	return Plugin_Continue;
}

public Action:RS_Tank_Spawn_Announce(Handle:event, String:event_name[], bool:dontBroadcast)
{
	CreateTimer(0.2, RS_Tank_Spawn_AnnouncementTimer, GetEventInt(event, "userid"), TIMER_FLAG_NO_MAPCHANGE);
	return Plugin_Continue;
}

public Action:RS_Tank_Spawn_AnnouncementTimer(Handle:timer, any:userid)
{
	new client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_INFECTED
		|| !IsPlayerTank(client))
		return Plugin_Stop;

	PrintToChatAll("\x04[\x03알림\x04] \x03일반 탱크가 등장했습니다.");
	return Plugin_Stop;
}

//플레이어 스폰 이벤트
public Event_Player_Spawn(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	if(GetClientTeam(client) == TEAM_INFECTED
		&& GetEntProp(client, Prop_Send, "m_zombieClass") == ZC_TANK)
	{
		RS_Tank_ResetDamage(client);
	}

	if (GetClientTeam(client) == TEAM_SURVIVOR)
	{
		RS_ResetSurvivorLaggedMovement(client);
		if (!IsFakeClient(client))
			g_fAgiSpeedSent[client] = 0.0;
	}

	if(IsFakeClient(client)) return;

	g_bGenesisZoomDown[client] = false;
	BS2_GSU[client] = false;
	BS2_GSU2[client] = false;

	if(rpgson)
	{
		Timers_Reset(client, 0);
				
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			if(PHSU)
				HolySymbol_ApplyToClient(client, false);

			if(g_bRPGDataLoaded[client])
			{
				RPG_ApplyHealthStat(client, true);
			}

			// Spawn 직후 L4D2가 기본 체력을 덮어쓰거나 데이터 로드가 늦는 경우 재확인한다.
			RPG_StartHealthSpawnApply(client);

			RS_TryLevelUp(client);
			RS_SwordMaster_ScheduleKatana(client);
			// 마이스터 1차 탄약 강화 액티브 준비 (최대 레벨 40 + 쿨 종료)
			if(JD[client] == 6 && MA1_PWLv[client] >= 40 && MA1_PWCoolTime[client] <= GetGameTime())
				MA1_PWBL[client] = true;
		}
	}
}

//주위 범위의 엔티티를 모두 불이 붙게 한다.
public Burn_Effect(Float:Pos[3], Float:Radius)
{
	//범위 안에 들어온 모든 엔티티는 불이 붙는다.
	new MaxEntities = GetMaxEntities();
	
	for (new index = MAXPLAYERS+1; index <= MaxEntities; index++)
	{
		//유효성 검사
		if (!IsValidEntity(index)) continue;
		
		//선언
		new Float:TargetVector[3];
		new Float:Distance;
		
		//거리를 구하고
		GetEntPropVector(index, Prop_Data, "m_vecOrigin", TargetVector);
		Distance = GetVectorDistance(TargetVector, Pos);
		
		//범위안에 있으면
		if (Radius >= Distance)
		{
			//불이 붙는다.
			AcceptEntityInput(index, "IgniteLifetime 10.0");
			AcceptEntityInput(index, "Ignite");
		}
	}
}

bool IsCraftedAmmoRemaining(int client)
{
	if (client < 1 || client > MaxClients)
		return false;

	new weapon = g_iCraftedAmmoWeapon[client];

	if (weapon <= MaxClients || !IsValidEntity(weapon))
	{
		g_iCraftedAmmoWeapon[client] = -1;
		g_iCraftedAmmoBaseClip[client] = 0;
		return false;
	}

	new currentClip = GetEntData(weapon, m_iClip1);
	new craftedRemaining = currentClip - g_iCraftedAmmoBaseClip[client];

	if (craftedRemaining <= 0)
	{
		g_iCraftedAmmoWeapon[client] = -1;
		g_iCraftedAmmoBaseClip[client] = 0;

		return false;
	}

	return true;
}

stock void RS_Tank_ResetDamage(int tank)
{
	if(tank < 1 || tank > MaxClients)
		return;

	g_iTankTotalDamage[tank] = 0;
	for(new attacker = 1; attacker <= MaxClients; attacker++)
	{
		g_iTankDamage[tank][attacker] = 0;
		g_iTankDamageUserId[tank][attacker] = 0;
	}
}

public Action:Event_Tank_Damage(Handle:event, const String:event_name[], bool:dontBroadcast)
{
	new tank = GetClientOfUserId(GetEventInt(event, "userid"));
	new attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
	if(tank < 1 || tank > MaxClients || !IsClientInGame(tank)
		|| GetClientTeam(tank) != TEAM_INFECTED || !IsPlayerTank(tank))
	{
		return Plugin_Continue;
	}

	if(attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker)
		|| IsFakeClient(attacker) || GetClientTeam(attacker) != TEAM_SURVIVOR)
	{
		return Plugin_Continue;
	}

	new damage = GetEventInt(event, "dmg_health");
	if(damage < 1)
		return Plugin_Continue;

	new userid = GetClientUserId(attacker);
	if(g_iTankDamageUserId[tank][attacker] != userid)
	{
		g_iTankDamageUserId[tank][attacker] = userid;
		g_iTankDamage[tank][attacker] = 0;
	}

	g_iTankDamage[tank][attacker] += damage;
	g_iTankTotalDamage[tank] += damage;
	return Plugin_Continue;
}

stock void RS_Tank_FlushPendingRewards(int client, bool applyRewards = true)
{
	if(client < 1 || client > MaxClients)
		return;

	if(applyRewards)
	{
		coins[client] += g_iTankPendingCoins[client];
		if (!RS_Debug_IsXpLocked(client))
			EXP[client] += g_iTankPendingExp[client];
		else
			g_iTankPendingExp[client] = 0;
		if (g_iTankPendingCoins[client] != 0 || g_iTankPendingExp[client] != 0)
		{
			RS_TryLevelUp(client);
			RS_Data_MarkDirty(client);
		}
	}

	g_iTankPendingCoins[client] = 0;
	g_iTankPendingExp[client] = 0;
}

stock void RS_Tank_RewardContributors(int tank)
{
	if(tank < 1 || tank > MaxClients)
		return;

	new totalDamage = g_iTankTotalDamage[tank];
	if(totalDamage < 1)
	{
		RS_Tank_ResetDamage(tank);
		return;
	}

	for(new contributor = 1; contributor <= MaxClients; contributor++)
	{
		new damage = g_iTankDamage[tank][contributor];
		if(damage < 1 || damage * 100 < totalDamage)
			continue;

		if(!IsClientInGame(contributor) || IsFakeClient(contributor)
			|| GetClientTeam(contributor) != TEAM_SURVIVOR
			|| g_iTankDamageUserId[tank][contributor] != GetClientUserId(contributor))
		{
			continue;
		}

		new coinReward = pointson
			? RS_Difficulty_GetSpecialCoinRewardForPlayer(contributor, GetConVarInt(TakCoin))
			: 0;
		new expReward = 0;
		if(rpgson)
		{
			expReward = RS_Difficulty_GetSpecialRewardForPlayer(contributor, GetConVarInt(TakExp));
			new holySymbolBonusPercent = RS_Difficulty_GetHolySymbolBonusPercent(contributor);
			if(holySymbolBonusPercent > 0)
			{
				expReward += RoundToNearest(
					float(expReward) * float(holySymbolBonusPercent) / 100.0
				);
			}
		}

		if(g_bRPGDataReady && !g_bRPGDataLoaded[contributor])
		{
			g_iTankPendingCoins[contributor] += coinReward;
			if (!RS_Debug_IsXpLocked(contributor))
				g_iTankPendingExp[contributor] += expReward;
		}
		else
		{
			coins[contributor] += coinReward;
			if (!RS_Debug_IsXpLocked(contributor))
				EXP[contributor] += expReward;
			RS_TryLevelUp(contributor);
			RS_Data_MarkDirty(contributor);
		}

		PrintToChat(contributor,
			"\x04[RS] \x03탱크(\x04%N\x03) 처치 기여 보상: \x04%d\x03 코인 \x04%d\x03 EXP",
			tank, coinReward, expReward);
		RS_Rebirth_RewardTankVictory(contributor);
	}

	RS_Tank_ResetDamage(tank);
}

// ============================================================

//기본 공격을 입히는 스킬과 변수 모음
public Action Event_Player_Hurt(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
	if(RPG_IsBonusDamageActive(client))
		return Plugin_Continue;

	new dmg = GetEventInt(event, "dmg_health");
	new damageType = GetEventInt(event, "type");
	
	// 순서 (상점 탄약 강화 > RPG 스탯 > 직업 패시브 스킬)
	if(client > 0 && client <= MaxClients)
	{
		if(attacker > 0 && attacker <= MaxClients)
		{
			new Float:damageBasis = float(dmg);
			new meleeRpgBonusDamage = 0;
			new bool:isMeleeDamage;
			new bool:capMeleeDamage;
			decl String:weaponname[64];
			GetClientWeapon(attacker, weaponname, sizeof(weaponname));

			isMeleeDamage = GetClientTeam(attacker) == TEAM_SURVIVOR
				&& GetClientTeam(client) == TEAM_INFECTED
				&& IsSurvivorMeleeHit(attacker, damageType, weaponname);
			capMeleeDamage = isMeleeDamage;

			if(isMeleeDamage)
			{
				// Use the health-scale-normalized base for every melee damage bonus.
				damageBasis = RS_Difficulty_ConsumeMeleeDamage(client, attacker, damageBasis);
			}

			// 번개검이 직접 입힌 피해는 일반 무기 스탯/직업 추가피해를 다시 적용하지 않는다.
			if(RS_SwordMaster_ConsumePlayerSuppression(client, attacker))
			{
				if(RS_Pride_IsLightningAwakened(attacker))
				{
					if(dmg > 0)
					{
						if (RS_Pride_CanGainEnergyFromDamage(attacker, damageType, weaponname))
							RS_Pride_RegisterMeleeSuccess(attacker, client, false, true);
					}
				}
				else if(dmg > 0)
				{
					// 기본 번개검(SDK) 피해도 번개 명중으로 집계한다.
					if (RS_Pride_CanGainEnergyFromDamage(attacker, damageType, weaponname))
						RS_Pride_RegisterMeleeSuccess(attacker, client, false, true);
				}
				return Plugin_Continue;
			}

			if(dmg < 1) return Plugin_Continue;

			if(GetClientTeam(attacker) == TEAM_SURVIVOR
				&& GetClientTeam(client) == TEAM_INFECTED)
			{
				RS_SwordMaster_HandleDirectMeleeHit(attacker, client, false, damageType);
			}

			// 긍지 Lv.30: 무기 각성 / 각성 번개검 / 감전
			new meleeDamageCap = capMeleeDamage
				? RS_Difficulty_GetSpecialMeleeDamageCapWithBonuses(
					attacker,
					client,
					damageBasis
				)
				: -1;
			new appliedMeleeDamage = dmg;
			if(capMeleeDamage && damageBasis > float(appliedMeleeDamage))
				appliedMeleeDamage = RoundToNearest(damageBasis);
			new meleeDamageRemaining = capMeleeDamage
				? meleeDamageCap - appliedMeleeDamage
				: -1;
			if(capMeleeDamage && meleeDamageRemaining < 0)
				meleeDamageRemaining = 0;

			new healthBeforePride = capMeleeDamage ? GetClientHealth(client) : 0;
			RS_Pride_OnPlayerHurt(attacker, client, meleeDamageRemaining);
			if(capMeleeDamage)
			{
				new prideDamage = healthBeforePride - GetClientHealth(client);
				if(prideDamage > 0)
					meleeDamageRemaining -= prideDamage;
				if(meleeDamageRemaining < 0)
					meleeDamageRemaining = 0;
			}
		
			// 순서 : 탄약 강화 > 힘 > 지능 > 전술 매그넘 > 쓸만한 저격소총 > F-18 공습 > 치명적 속도의 치명타 > 번개검
			if(pointson)
			{
				// 탄약 강화 → 마이스터 1차(JD==6) 탄약 강화(MA1_PWLv) 연동 (마이스터 1차 전용)
				// 5레벨당 티어 상승, 티어 1~8 배율 0.125~1.0 / 40레벨 이펙트 무작위
				{
					new ammoLv = GetMerchantAmmoLevel(attacker);
					if(ammoLv > 0 && !IsFakeClient(attacker))
					{
						if(GetClientTeam(attacker) == TEAM_SURVIVOR && GetClientTeam(attacker) != GetClientTeam(client))
						{
							if(IsAmmoUPDamageSource(damageType, weaponname))
							{
								new tier = GetAmmoEffectTier(ammoLv);
								new Float:mul = GetAmmoDamageMul(tier);
								if(mul > 0.0)
								{
									new Damage = RoundToNearest(float(dmg) * mul);
									meleeRpgBonusDamage += Damage;
								}
							}
						}

						return Plugin_Continue;
					}
				}
			}
			if(rpgson)
			{
				//순서(스탯 > 직업순) : 힘 > 지능 > 전술 매그넘 > 쓸만한 저격소총 > F-18 공습 > 치명적 속도의 치명타 > 번개검
				if(GetClientTeam(attacker) == TEAM_SURVIVOR && GetClientTeam(attacker) != GetClientTeam(client))
				{
					//힘
					if(Str[attacker] > 0)
					{
						new Float:StrFloat = float(Str[attacker])*0.005;
						new Damage = RoundToNearest(damageBasis*StrFloat);
						meleeRpgBonusDamage += Damage;
					}
					// 지능 스탯: 일반 무기 피해에는 적용하지 않음. 스킬 피해 공식에서만 적용.
					// 전술 매그넘 (기술자 패시브) - 매그넘 전용
					if(JD[attacker] == 1 && TC1_TMLv[attacker] > 0 && !IsFakeClient(attacker))
					{
						if(StrEqual(weaponname, "weapon_pistol_magnum", false)
							&& !IsIndirectWeaponDamageType(damageType, weaponname))
						{
							meleeRpgBonusDamage += RS_TacticalMagnum_GetDamage(attacker);
						}
					}
					// 쓸만한 저격소총 + 집중 공격. 헌팅/밀리터리/AWP/스카웃 직접 피해만.
					if((JD[attacker] == 2 || JD2[attacker] == 2)
						&& RS_Ranger_IsSniperWeapon(weaponname)
						&& !IsIndirectWeaponDamageType(damageType, weaponname))
					{
						meleeRpgBonusDamage += RS_Ranger_OnSniperHit(attacker, client, false);
					}
					// 치명적 속도: 레벨당 1%, 긍지 각성 시 +25%(최대 55%)
					if(SM_GSLv[attacker] > 0)
					{
						if(StrEqual(weaponname, "weapon_melee", false)
							&& !IsIndirectWeaponDamageType(damageType, weaponname))
						{
							SM_GS_Chance[attacker] = GetRandomInt(1, 100);
							
							int criticalChance = RS_Pride_GetCriticalChance(attacker);
							if(SM_GS_Chance[attacker] <= criticalChance)
							{
								new Damage = RoundToNearest(damageBasis * 0.9);
								meleeRpgBonusDamage += Damage;
								PrintCenterText(attacker, ":: Critical Shot !!: %d ::", Damage);
							}
						}
					}
					// 소드마스터 1차 피바라기 (패시브) - 근접무기 공격 시 스킬 레벨에 따른 체력 회복
					RS_SwordMaster_ApplyLifesteal(attacker, client, damageType, weaponname);
					// 소드마스터 2차 번개검
					if(JD2[attacker] == 5)
					{
						if(StrEqual(weaponname, "weapon_melee", false) || StrEqual(weaponname, "weapon_chainsaw", false))
						{
							meleeRpgBonusDamage +=
								RS_Pride_GetSwordMasterMeleeDamageBonus(
									attacker,
									damageBasis
								);
						}
					}
				}
				//인내력(Endurance) 반사 데미지
				if(GetClientTeam(client) == TEAM_SURVIVOR && GetClientTeam(attacker) != GetClientTeam(client))
				{
					if(Endurance[client] > 0)
					{
						new aHealth = GetClientHealth(attacker);
						//100 계산 결과 : 0.25%의 피해를 덜 받음
						new RefDamage = RoundToNearest(dmg*(Endurance[client]*0.0025));
						SetEndReflect(attacker, aHealth, RefDamage);
					}
					if(Endurance[client] > 0)
					{
						new EndHealth = GetEventInt(event, "health");
						//100 계산 결과 : 0.25%의 피해를 덜 받음
						new EndAddHealth = RoundToNearest(dmg*(Endurance[client]*0.0025));
						SetEndurance(client, EndHealth, EndAddHealth);
					}
				}
			}

			if(meleeRpgBonusDamage > 0)
			{
				if(capMeleeDamage)
				{
					if(meleeRpgBonusDamage > meleeDamageRemaining)
						meleeRpgBonusDamage = meleeDamageRemaining;
				}

				SetGiveDamage(attacker, client, meleeRpgBonusDamage);
			}
		}		
	}

	return Plugin_Continue;
}

// 적군 공격 이벤트
public Event_Infected_Hurt(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new infected = GetEventInt(event, "entityid");
	new attacker = GetClientOfUserId(GetEventInt(event, "attacker"));

	if (infected <= MaxClients)
		return;

	if (infected >= sizeof(g_PowerEnhanceSuppressHurt))
		return;

	if (!IsValidEntity(infected))
		return;

	if (RPG_IsBonusEntityDamageActive(infected))
		return;

	// 탄약 강화가 직접 넣은 치명 피해는 이 이벤트의 기존
	// 탄약/힘/치명타/직업 추가피해를 다시 적용하지 않는다.
	// 실제 처치 보상은 Event_Common_Infected_Kill에서 1회 처리한다.
	if (g_PowerEnhanceSuppressHurt[infected])
		return;

	if (attacker < 1 || attacker > MaxClients)
		return;

	if (!IsClientInGame(attacker))
		return;

	int damage = GetEventInt(event, "amount");
	int damageType = GetEventInt(event, "type");
	decl String:weaponname[64];

	// 번개검이 직접 입힌 피해는 일반 무기 스탯/직업 추가피해를 다시 적용하지 않는다.
	if (RS_SwordMaster_ConsumeCommonSuppression(infected, attacker))
	{
		if (damage > 0)
		{
			GetClientWeapon(attacker, weaponname, sizeof(weaponname));
			int hitEntity = GetEventInt(event, "entityid");

			// suppression 경로는 번개검/각성 번개 피해이므로 번개 명중으로 집계한다.
			if (RS_Pride_CanGainEnergyFromDamage(attacker, damageType, weaponname))
				RS_Pride_RegisterMeleeSuccess(attacker, hitEntity, true, true);
		}
		return;
	}

	char classname[64];
	GetEntityClassname(infected, classname, sizeof(classname));

	if (!StrEqual(classname, "infected", false))
	{
		// 위치는 infected가 아니라 여기서 반환된다. 근접 타격이면 피바라기와 기력을 적용한다.
		if (rpgson && StrEqual(classname, "witch", false) && damage > 0
			&& GetClientTeam(attacker) == TEAM_SURVIVOR)
		{
			GetClientWeapon(attacker, weaponname, sizeof(weaponname));
			RS_SwordMaster_ApplyLifesteal(attacker, infected, damageType, weaponname);
			// 활성 무기 기준. hurt의 무기 문자열이 비어 있어도 근접 타격은 기력에 포함한다.
			if (RS_Pride_IsMeleeWeapon(attacker)
				&& !IsPlayerUsingMinigun(attacker)
				&& !IsBlastDamageType(damageType)
				&& !IsBurnDamageType(damageType))
			{
				RS_Pride_RegisterMeleeSuccess(attacker, infected, true, false);
			}
		}
		return;
	}

	new hurted = GetEventInt(event, "entityid");
	new dmg = GetEventInt(event, "amount");
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new bonusDamage = 0;

	// Do not let zero-damage events trigger fixed-damage class skills.
	if (dmg < 1)
		return;

	// 5순위 최적화: 이 이벤트 안에서 스탯/직업 블록마다 각자
	// GetClientWeapon을 반복 호출하던 것을 함수 진입 시 1회로 통합한다.
	// (호드 전투 중 이 이벤트는 초당 수십~수백 회 발생할 수 있어
	//  네이티브 호출 횟수를 줄이는 것이 누적 부하 감소에 도움이 된다.)
	// 화염/폭발/거치형 무기 피해는 제외하고, 근접 무기 직접 피해만 기력으로 인정한다.
	GetClientWeapon(attacker, weaponname, sizeof(weaponname));

	// 활성 근접 무기 엔티티 기준. 기력과 번개검을 함께 처리한다.
	if (dmg > 0 && GetClientTeam(attacker) == TEAM_SURVIVOR)
		RS_SwordMaster_HandleDirectMeleeHit(attacker, hurted, true, damageType);

	// 긍지 Lv.30: 무기 각성 / 각성 번개검 / 감전
	RS_Pride_OnCommonHurt(attacker, hurted);

	// 순서 : 탄약 강화 이벤트 -> 힘 스탯 -> 지능 스탯 -> 소드마스터 치명타 확률 스킬 -> 기술자 패시브(전술 매그넘) -> 쓸만한 저격소총 스킬(레인저 1차)
	if (1 <= attacker && attacker <= MaxClients)
	{
		if(pointson)
		{
			// 탄약 강화 → 마이스터 1차(JD==6) 탄약 강화(MA1_PWLv) 연동 (마이스터 1차 전용)
			// 5레벨당 티어 상승, 티어 1~8 배율 0.125~1.0 / 40레벨 이펙트 무작위
			{
				new ammoLv = GetMerchantAmmoLevel(attacker);
				if(ammoLv > 0 && !IsFakeClient(attacker))
				{
					if(GetClientTeam(attacker) == TEAM_SURVIVOR)
					{
						if(IsAmmoUPDamageSource(damageType, weaponname))
						{
							new tier = GetAmmoEffectTier(ammoLv);
							new Float:mul = GetAmmoDamageMul(tier);
							if(mul > 0.0)
								bonusDamage += RoundToNearest(float(dmg) * mul);
						}
					}
				}
			}

		}
			// 끝부분 - 스탯과 직업 스킬 이벤트
		{
			//순서 : 힘 스탯 -> 지능 스탯 -> 소드마스터 치명타 확률 스킬 -> 기술자 패시브(전술 매그넘) -> 쓸만한 저격소총 스킬(레인저 1차)
			if(rpgson && GetClientTeam(attacker) == TEAM_SURVIVOR && !IsFakeClient(attacker))
			{
				//힘 스탯 피해량 결정 변수
				if(Str[attacker] > 0)
				{
					new Float:StrFloat = float(Str[attacker])*0.005;
					new Damage = RoundToNearest(dmg*StrFloat);
					bonusDamage += Damage;
				}
				// 소드마스터의 긍지: 레벨당 근접 기본 피해 +1%
				if(JD2[attacker] == 5 && SM2_PDLv[attacker] > 0
					&& (StrEqual(weaponname, "weapon_melee", false) || StrEqual(weaponname, "weapon_chainsaw", false))
					&& !IsIndirectWeaponDamageType(damageType, weaponname))
				{
					new Damage = RoundToNearest(float(dmg) * float(SM2_PDLv[attacker]) / 100.0);
					bonusDamage += Damage;
				}
				// 지능 스탯: 일반 무기 피해에는 적용하지 않음. 스킬 피해 공식에서만 적용.
				
				// 전술 매그넘 (기술자 패시브) - 매그넘 전용
				if(JD[attacker] == 1 && TC1_TMLv[attacker] > 0 && !IsFakeClient(attacker))
				{
					if(StrEqual(weaponname, "weapon_pistol_magnum", false)
						&& !IsIndirectWeaponDamageType(damageType, weaponname))
					{
						bonusDamage += RS_TacticalMagnum_GetDamage(attacker);
					}
				}
				// 쓸만한 저격소총 + 집중 공격. 헌팅/밀리터리/AWP/스카웃 직접 피해만.
				if((JD[attacker] == 2 || JD2[attacker] == 2)
					&& RS_Ranger_IsSniperWeapon(weaponname)
					&& !IsIndirectWeaponDamageType(damageType, weaponname))
				{
					bonusDamage += RS_Ranger_OnSniperHit(attacker, hurted, true);
				}
				//치명적 속도 치명타 결정 변수
				if(SM_GSLv[attacker] > 0)
				{
					SM_GS_Chance[attacker] = GetRandomInt(1, 100);

					if(StrEqual(weaponname, "weapon_melee", false)
						&& !IsIndirectWeaponDamageType(damageType, weaponname))
					{
						int criticalChance = RS_Pride_GetCriticalChance(attacker);
						if(SM_GS_Chance[attacker] <= criticalChance)
						{
							new Damage = RoundToNearest(float(dmg) * 0.9);
							bonusDamage += Damage;
							PrintCenterText(attacker, ":: Critical Hit : %d ::", Damage);
						}
					}
				}
				// 소드마스터 1차 피바라기 (패시브) - 근접무기 공격 시 스킬 레벨에 따른 체력 회복
				RS_SwordMaster_ApplyLifesteal(attacker, hurted, damageType, weaponname);
				}
			}
		}

		if(bonusDamage > 0)
			RPG_ApplyEntityDamage(attacker, hurted, bonusDamage);
	}

//무기 발사 이벤트
public Action:Event_Weapon_Fire(Handle:event, const String:name[], bool:dontBroadcast)
{
	new attacker = GetClientOfUserId(GetEventInt(event, "userid"));
	
	//순서 : 탄약 강화 > 
	if(attacker >= 1 && attacker <= MaxClients && IsClientInGame(attacker) && GetClientTeam(attacker) == TEAM_SURVIVOR && !IsFakeClient(attacker))
	{
		AM2_TB_OnWeaponFire(attacker);
		RS_WA2_OnWeaponFire(attacker);

		// 탄약 강화 → 마이스터 1차(JD==6) 탄약 강화(MA1_PWLv) 연동 (마이스터 1차 전용)
		// 5레벨당 이펙트 티어 / 40레벨(티어8)은 빨강~흰색(강화) 무작위
		{
			new ammoLv = GetMerchantAmmoLevel(attacker);
			decl String:weaponname[64];
			GetClientWeapon(attacker, weaponname, sizeof(weaponname));
			if(IsAmmoUPWeapon(weaponname))
			{
				if(IsPowerEnhanceActive(attacker))
				{
					// 액티브 중: 가공 파편탄
					PowerEnhance_OnWeaponFire(attacker);
				}
				else if(ammoLv > 0)
				{
					// 패시브: 일반 티어 레이저
					new tier = GetAmmoEffectTier(ammoLv);
					PlayAmmoUPFireEffect(attacker, tier);
				}
			}
		}
		//위자드(아이스 스피어, 파이어볼) 스킬
		if(JD[attacker] == 4)
		{
			if(AM1_INLv[attacker] > 0)
			{
				if(AM1_INU[attacker])
				{
					AM1_INU[attacker] = false;
					AM1_INU2[attacker] = true;
					
						
					GetTracePosition(attacker);
					EmitAmbientSound(SOUND_TRACING, trsPos[attacker]);
					CreateLaserEffect(attacker, 255, 0, 0, 255, 0.5, 0.2, 0);
					CreateSparkEffect(attacker, 100, 5);
					RequestFrame(RS_TraceTimer_Frame, attacker);
				}
			}
		}
		// 기력 4 각성 번개검 중에는 RS_SwordMaster_OnWeaponFire 내부에서
		// 기존 번개검 대신 긍지 각성용 원거리 전기를 처리한다.
		RS_SwordMaster_OnWeaponFire(attacker);

		//비숍 제네시스
		if(JD2[attacker] == 7)
		{
			if(BS2_GSLv[attacker] > 0)
			{
				if(BS2_GSU[attacker])
				{
					BS2_GSU[attacker] = false;
						
						
					GetTracePosition(attacker);
					EmitAmbientSound(SOUND_TRACING, trsPos[attacker]);
					CreateLaserEffect(attacker, 0, 0, 255, 255, 0.5, 0.2, 0);
					CreateSparkEffect(attacker, 100, 5);

					// 공격키로 실제 피해가 발생한 순간에만 Genesis 시전 요청을 위성 모듈로 전달
					BS2_GSU2[attacker] = true;
						
					RequestFrame(RS_TraceTimer_Frame, attacker);
				}
			}
		}

	}
}

//플레이어 사망 이벤트
public Action:Event_Player_Death(Handle:event, String:event_name[], bool:dontBroadcast)
{
	// 사망자 / 처치자 클라이언트 인덱스
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Continue;
	if (GetClientTeam(client) == TEAM_INFECTED)
	{
		RS_Expose_OnVictimDeath(client);
	}
	AM2_LF_OnPlayerDeath(client);
	RS_Pride_OnPlayerDeath(client);
	RS_WA2_OnDeath(client);
	RS_MA2_OnClientDeath(client);

	new attacker = GetClientOfUserId(GetEventInt(event, "attacker"));
	new team = GetClientTeam(client);
	// 감염자 종류 (1=스모커, 2=부머, 3=헌터, 4=스피터, 5=자키, 6=차져, 8=탱크)
	new ZClass = RS_GetZombieClass(client);
	if(team == TEAM_INFECTED && ZClass == ZC_TANK)
	{
		RS_Tank_RewardContributors(client);
	}

	// 생존자 사망 시: 부활용으로 사망 위치 저장. 지연 이동값은 민첩 배율이 아닌 1.0으로 되돌린다.
	if(team == TEAM_SURVIVOR)
	{
		GetClientAbsOrigin(client, Respawn_Origin[client]);
		RS_ResetSurvivorLaggedMovement(client);
		g_fAgiSpeedSent[client] = 0.0;
	}

	// 라운드 구매 횟수 제한이 켜져 있으면, 누군가 죽을 때마다 전원 구매 횟수 초기화
	if(GetConVarInt(roundbuylimit) > 0)
	{
		for (new i = 1; i <= MaxClients; i++)
		{
			ammobuyremain[i] = 0;      // 탄약
			pipebombbuyremain[i] = 0;  // 파이프
			molotovbuyremain[i] = 0;   // 화염병
			bilebuyremain[i] = 0;      // 담즙
			fireworkbuyremain[i] = 0;  // 폭죽상자
		}
	}

	// ===== 처치 보상 / 상태 처리 =====
	if(client > 0 && client <= MaxClients)
	{
		// 차지샷 광역으로 이미 보상 지급된 대상 → 여기서 또 주지 않음
		if (client <= MaxClients && RGCharge_AoeRewarded[client])
		{
			RGCharge_AoeRewarded[client] = false;
			return Plugin_Continue;
		}

		// 처치자가 유효한 플레이어일 때만
		if(attacker > 0 && attacker <= MaxClients)
		{
			if(!IsClientInGame(client)) return Plugin_Continue;
			if(IsFakeClient(attacker)) return Plugin_Continue; // 봇 처치 보상 제외
		
			// --- 감염자 처치: 코인 / 경험치 ---
			if(team == TEAM_INFECTED)
			{
				if(GetClientTeam(attacker) == TEAM_SURVIVOR)
				{
					char siName[16];
					Handle coinCvar = INVALID_HANDLE;
					Handle expCvar = INVALID_HANDLE;

					switch (ZClass)
					{
						case ZC_SMOKER:
						{
							strcopy(siName, sizeof(siName), "스모커");
							coinCvar = SmoCoin;
							expCvar = SmoExp;
						}
						case ZC_BOOMER:
						{
							strcopy(siName, sizeof(siName), "부머");
							coinCvar = BooCoin;
							expCvar = BooExp;
						}
						case ZC_HUNTER:
						{
							strcopy(siName, sizeof(siName), "헌터");
							coinCvar = HunCoin;
							expCvar = HunExp;
						}
						case ZC_SPITTER:
						{
							strcopy(siName, sizeof(siName), "스피터");
							coinCvar = SpiCoin;
							expCvar = SpiExp;
						}
						case ZC_JOCKEY:
						{
							strcopy(siName, sizeof(siName), "자키");
							coinCvar = JocCoin;
							expCvar = JocExp;
						}
						case ZC_CHARGER:
						{
							strcopy(siName, sizeof(siName), "차져");
							coinCvar = ChaCoin;
							expCvar = ChaExp;
						}
					}

					if (coinCvar != INVALID_HANDLE)
					{
						int coinReward = RS_Difficulty_GetSpecialCoinRewardForPlayer(attacker, GetConVarInt(coinCvar));
						int expReward = RS_Difficulty_GetSpecialRewardForPlayer(attacker, GetConVarInt(expCvar));

						if(pointson)
						{
							coins[attacker] += coinReward;
							RS_Data_MarkDirty(attacker);
							PrintToChat(attacker, "\x04[RS] \x03%s(\x04%N\x03)처치: \x04%d\x03 코인 \x04%d\x03 EXP 획득", siName, client, coinReward, expReward);
						}

						if(rpgson)
							RS_Difficulty_GiveSpecialExperience(attacker, GetConVarInt(expCvar));
					}
				}
			}

			// --- 생존자(공격팀) 사망: 홀리심볼 해제 ---
			// 홀리심볼을 켠 생존자가 죽으면 전역 버프(PHSU) 해제
			if(team == TEAM_SURVIVOR)
			{
				if(PHSU)
				{
					if(BS1_HS_Cheak[client])
					{
						PHSU = false;
						HolySymbol_ClearEffects();
						BS1_HS_Cheak[client] = false;
						PrintToChatAll("\x04[RS] %N \x03님이 죽어 홀리심볼이 풀렸습니다.", client);
					}
				}
			}
		}
	}
	
	return Plugin_Continue;	
}

//플레이어 구조 이벤트
public Event_Rescue(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "rescuer"));
	if (client < 1 || client > MaxClients || !IsClientInGame(client)) return;
	if (IsFakeClient(client)) return;
		
	if (GetClientTeam(client) == TEAM_SURVIVOR)
	{
		rescuecount[client] += 1;
	}
}

// ZOOM 상승 에지에서, 선택된 액티브가 준비되지 않았고 쿨타임이 남아 있으면 남은 시간을 한 번 알린다.
// 시전 성공 프레임에는 준비 플래그가 아직 켜져 있으므로 방금 시작한 쿨타임은 출력하지 않는다.
void RS_PrintSkillCooldown(int client, const char[] skillName, bool ready, float coolEndTime)
{
	bool onCooldown = (coolEndTime > GetGameTime());
	if (!ready && onCooldown)
	{
		PrintToChat(client, "\x04[RS] \x03%s 재사용 대기시간: \x04%.0f\x03초", skillName, coolEndTime - GetGameTime());
	}
}

void RS_ShowActiveSkillCooldown(int client)
{
	switch (SkillConfirm[client])
	{
		case RS_SKILL_CONFIRM_AMMO:
			RS_PrintSkillCooldown(client, "탄약 제작", TC1_MABL[client], TC1_MACoolTime[client]);
		case RS_SKILL_CONFIRM_SPECIAL_AMMO:
			RS_PrintSkillCooldown(client, "특수탄 제작", TC1_SABL[client], TC1_SACoolTime[client]);
		case RS_SKILL_CONFIRM_BIO_SHIELD:
			RS_PrintSkillCooldown(client, "용맹한 기운", WA1_BSBL[client], WA1_BSCoolTime[client]);
		case RS_SKILL_CONFIRM_BLIZZARD:
			RS_PrintSkillCooldown(client, "흑월식", AM1_BZBL[client], AM1_BZCoolTime[client]);
		case RS_SKILL_CONFIRM_FIREBALL:
			RS_PrintSkillCooldown(client, "파이어볼", AM1_INBL[client], AM1_INCoolTime[client]);
		case RS_SKILL_CONFIRM_AWAKENING_AMMO:
			RS_PrintSkillCooldown(client, "각성탄", MA1_PWBL[client], MA1_PWCoolTime[client]);
		case RS_SKILL_CONFIRM_HOLY_SYMBOL:
			RS_PrintSkillCooldown(client, "홀리심볼", BS1_HSBL[client], BS1_HSCoolTime[client]);
		case RS_SKILL_CONFIRM_BLESSING:
			RS_PrintSkillCooldown(client, "축복", BS1_BBL[client], BS1_BCoolTime[client]);
		case RS_SKILL_CONFIRM_MACHINE_GUN:
			RS_PrintSkillCooldown(client, "감시 포탑", TC2_SMBL[client], TC2_SMCoolTime[client]);
		case RS_SKILL_CONFIRM_PHOENIX_BEAM:
			RS_PrintSkillCooldown(client, "피닉스 빔", WA2_PHM[client], WA2_PHMCoolTime[client]);
		case RS_SKILL_CONFIRM_GENESIS:
		{
			// 공격키 대기 중에는 이미 시전 준비된 상태이므로 쿨타임을 다시 알리지 않는다.
			if (!BS2_GSU[client])
				RS_PrintSkillCooldown(client, "제네시스", BS2_GSBL[client], BS2_GSCoolTime[client]);
		}
		// F-18 공습은 줌 준비와 공격 지정을 RS_AirStrike.sp에서 처리한다.
		// 썬더 볼트는 AM2_TB_Arm에서 알린다.
	}
}

//액티브 기반 스킬 - 패시브 일부 포함
public Action:OnPlayerRunCmd(
	int client,
	int &buttons,
	int &impulse,
	float vel[3],
	float angles[3],
	int &weapon,
	int &subtype,
	int &cmdnum,
	int &tickcount,
	int &seed,
	int mouse[2])
{
	//클라이언트(사용자)와 AI 구분
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Continue;

	if (!IsPlayerAlive(client))
		return Plugin_Continue;

	new bool:isSurvivor = (GetClientTeam(client) == TEAM_SURVIVOR);
	if (!isSurvivor && GetClientTeam(client) != TEAM_INFECTED)
		return Plugin_Continue;

	if (!isSurvivor)
	{
		return Plugin_Continue;
	}

	// 생존자 전용 액티브 스킬 경로는 early-out으로 틱 비용을 줄인다.
	bool zoomDown = ((buttons & IN_ZOOM) != 0);
	bool zoomPressed = (zoomDown && !g_bGenesisZoomDown[client]);
	g_bGenesisZoomDown[client] = zoomDown;

	RS_TacticalMagnum_Process(client);

	if (zoomPressed)
		RS_ShowActiveSkillCooldown(client);

	RS_WA2_OnRunCmd(client);

	RS_Blessing_OnPlayerRunCmd(client, zoomPressed);

	// 파이어볼 비행 중 공격키 차단 처리. 시전은 Fireball_OnPlayerRunCmd에서 처리한다.
	Fireball_OnPlayerRunCmd(client, buttons, zoomPressed);
	AM2_LF_OnRunCmd(client, buttons, zoomPressed);

	// 긍지 기력 각성: 소드마스터 2차는 전용 ZOOM 액티브가 없으므로
	// SkillConfirm 잔존 값에 막히지 않게 JD2==5(+긍지 Lv.30)이면 발동한다.
	// 다른 직업의 ZOOM 스킬은 JD2!=5라서 가로채지 않는다.
	if (zoomPressed
		&& isSurvivor
		&& RS_Pride_IsSwordMaster(client)
		&& RS_Pride_IsEnabled(client)
		&& (SkillConfirm[client] == RS_SKILL_CONFIRM_NONE || JD2[client] == 5))
	{
		RS_Pride_OnZoomPressed(client);
	}

	// F-18: ZOOM 준비, 공격키로 플레어 배치, 3초 후 발사
	RS_AirStrike_OnRunCmd(client, buttons);
	if (RS_MA2_OnRunCmd(client, buttons, zoomPressed))
		return Plugin_Changed;
	
	// 장전 키를 눌렀는지 확인(탄약 제작 전용 스킬)
	if (buttons & IN_RELOAD)
	{
		new activeWeapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);

		// 탄약 제작이 적용된 무기인지 확인
		if (activeWeapon == g_iCraftedAmmoWeapon[client])
		{
			if (IsCraftedAmmoRemaining(client))
			{
				// 장전 입력이 감지되면 장전을 취소함(애니메이션은 재생됨)
				buttons &= ~IN_RELOAD;
				PrintHintText(client, "\x03탄약 제작으로 생성된 탄약이 남아 있어 장전이 취소되었습니다.");
				return Plugin_Changed;
			}
		}
	}

	//밀치기 패널티 함수
	if((buttons & IN_ATTACK2) && isSurvivor && RG1_ISLv[client] == 10)
	{
		SetEntProp(client, Prop_Send, "m_iShovePenalty", 0, 1);
	}

	if(zoomPressed && isSurvivor
		&& JD2[client] == 7 && BS2_GSLv[client] > 0 && SkillConfirm[client] == RS_SKILL_CONFIRM_GENESIS)
	{
		if(BS2_GSBL[client] && !BS2_GSU[client])
		{
			BS2_GSCT[client] = 0;
			BS2_GSU[client] = true;
			BS2_GSBL[client] = false;

			// 재사용 대기시간: 180초 - 1.5초 × 레벨 (최소 1초)
			new Float:GenesisCooltime = RS_Calc_BS2_GS_Cooldown(client);

			KillBioShieldTimer(BS2_GSHandle[client]);
			BS2_GSHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, GenesisCooltime), BS2_GSDelay, GetClientUserId(client));
			if (BS2_GSHandle[client] == INVALID_HANDLE)
				BS2_GSBL[client] = true;
			SetSkillCooldown(client, GenesisCooltime, BS2_GSCoolTime[client]);

			PrintToChat(client, "\x04[RS] \x03공격키\x03를 누르면 \x04제네시스\x03가 시전됩니다.");
			PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04%d \x03초", RoundToNearest(RS_Rebirth_ModifyCooldown(client, GenesisCooltime)));
		 }
	}

	// 쿨타임이 0이면 준비 플래그가 바로 돌아오므로, 누르고 있는 동안 매 틱 재시전되지 않게 한다.
	if (isSurvivor && (RS_Debug_NoCooldown(client) ? zoomPressed : zoomDown))
	{
		//1차 스킬 모음
		new Float:Cooltime;
		
		switch(SkillConfirm[client])
		{
			case RS_SKILL_CONFIRM_NONE://빈 공간
			{
				//
			}
			//탄약 제작
			case RS_SKILL_CONFIRM_AMMO:
			{
				if (TC1_MABL[client])
				{
					new String:weaponname[64];
					GetClientWeapon(client, weaponname, sizeof(weaponname));

					// 유탄발사기는 탄약 제작 불가
					if (StrEqual(weaponname, "weapon_grenade_launcher", false))
					{
						PrintHintText(client, "이 무기는 탄약을 제작할 수 없습니다.");
					}
					else
					{
						// 탄약 제작 가능 무기 확인
						if (RS_IsCraftableAmmoWeapon(weaponname))
						{
							// 현재 들고 있는 무기 Entity
							new ent = GetEntDataEnt2(client, g_ActiveWeaponOffset);

							if (ent > MaxClients && IsValidEntity(ent))
							{
								// 스킬 레벨에 따른 추가 탄약
								new ammo = RS_Calc_TC1_MA_Ammo(client);

								new clip1 = GetEntData(ent, m_iClip1);
								new clip2 = GetEntData(ent, m_iClip2);

								// 탄약 제작 정보 저장
								g_iCraftedAmmoWeapon[client] = ent;
								g_iCraftedAmmoBaseClip[client] = clip1;

								// 탄약 추가
								SetEntData(ent, m_iClip1, clip1 + ammo, 4, true);
								SetEntData(ent, m_iClip2, clip2 + ammo, 4, true);

								// 스킬 비활성화
								TC1_MABL[client] = false;

								// 재사용 대기시간
								// 기본 200초 - 스킬레벨당 2초
								// Lv.50 기준 100초
								Cooltime = RS_Calc_TC1_MA_Cooldown(client);

								TC1_MAHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), TC1_MADelay, GetClientUserId(client));
								if (TC1_MAHandle[client] == INVALID_HANDLE)
									TC1_MABL[client] = true;

								// 메시지
								PrintToChat(client,"\x04[RS] \x03스킬 \x04탄약 제작\x03이 시전되었습니다.");
								if (IsSoundPrecached(SOUND_MABL_SKILL_USE))
									EmitSoundToAll(SOUND_MABL_SKILL_USE, client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);

								PrintToChat(client,"\x04[RS] \x03총알 \x04%d\x03개 제작완료",ammo);

								PrintToChat(client,"\x04[RS] \x03재사용 대기시간:\x04%.0f\x03초", RS_Rebirth_ModifyCooldown(client, Cooltime));

								SetSkillCooldown(client, Cooltime, TC1_MACoolTime[client]);
							}
						}
					}
				}
			}
			case RS_SKILL_CONFIRM_SPECIAL_AMMO:
			{
				RS_SpecialAmmo_Cast(client);
			}
			//용맹한 기운(팔라딘의 방패)
			case RS_SKILL_CONFIRM_BIO_SHIELD:
			{
				if(WA1_BSBL[client])
				{
					WA1_BSBL[client] = false;

					// 지속시간: 기본 10초 + 레벨(1~40 범위). Lv.40 = 50초
					new Float:Duration = RS_Calc_WA1_BS_Duration(client);

					// 기존 무적(m_takedamage) 기능은 사용하지 않음
					WA1_BSActive[client] = true;
					WA1_BS_StartFlameParticle(client);

					// 재사용 대기시간: 200초 - 레벨(1~40 범위) (최소 1초)
					Cooltime = RS_Calc_WA1_BS_Cooldown(client);

					// 기존 타이머가 남아 있다면 정리
					KillBioShieldTimer(WA1_BSHandle[client]);
					KillBioShieldTimer(WA1_BSHealHandle[client]);
					KillBioShieldTimer(WA1_BSBeaconHandle[client]);

					WA1_BSHandle[client] = CreateTimer(Duration, WA1_BioShieldEnd, GetClientUserId(client));
					WA1_BSHealHandle[client] = CreateTimer(1.0, WA1_BSHealTimer, GetClientUserId(client), TIMER_REPEAT);
					WA1_BSBeaconHandle[client] = CreateTimer(2.0, WA1_BSBeaconTimer, GetClientUserId(client), TIMER_REPEAT);
					ResetWA1_BSHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), WA1_BioShieldReset, GetClientUserId(client));
					if (ResetWA1_BSHandle[client] == INVALID_HANDLE)
						WA1_BSBL[client] = true;

					SetSkillCooldown(client, Cooltime, WA1_BSCoolTime[client]);

					CreateBioShieldGlow(client);

					PrintToChat(client, "\x04[RS] \x03스킬 \x04용맹한 기운\x03이 시전되었습니다.");
					//PrintToChat(client, "\x04[RS] \x031초마다 최대 체력의 \x0410%% 회복 / 받는 피해 \x0415%% 감소 / 지속시간 \x04%.0f초", Duration);
					PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04%.0f \x03초", RS_Rebirth_ModifyCooldown(client, Cooltime));
				}
			}
			case RS_SKILL_CONFIRM_BLIZZARD://흑월식
			{
				if (AM1_BZBL[client])
				{
					GetTracePosition(client);					// trsPos 설정 (기존 호환용)
					EmitAmbientSound(SOUND_TRACING, trsPos[client]);

					// 시전 예고 이펙트 – 하늘색/파란색 톤으로 변경
					CreateLaserEffect(client, 80, 180, 255, 230, 0.5, 0.2, 0);	// 하늘색
					CreateSparkEffect(client, 100, 5);

					Blizzard(client);							// 흑월식 실행
					AM1_BZBL[client] = false;

					// 기본 100초 - 레벨당 0.25초 감소 (최소 0초)
					Cooltime = RS_Calc_AM1_BZ_Cooldown(client);

					AM1_BZHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), AM1_BZDelay, GetClientUserId(client));
					if (AM1_BZHandle[client] == INVALID_HANDLE)
						AM1_BZBL[client] = true;

					PrintToChat(client, "\x04[RS] \x04흑월식\x03이 시전되었습니다.");
					PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", RS_Rebirth_ModifyCooldown(client, Cooltime));
					SetSkillCooldown(client, Cooltime, AM1_BZCoolTime[client]);
				}
			}
			case RS_SKILL_CONFIRM_FIREBALL://파이어볼
			{
				// Fireball_OnPlayerRunCmd에서 시전한다.
			}
			case RS_SKILL_CONFIRM_AWAKENING_AMMO://탄약 강화: 각성탄 (마이스터 1차 액티브) - 최대 레벨(40) 전용
			{
				if(JD[client] != 6)
				{
					//PrintToChat(client, "\x04[RS] \x03마이스터 1차 직업만 사용할 수 있습니다.");
				}
				else if(MA1_PWLv[client] < 40)
				{
					PrintToChat(client, "\x04[RS] \x03탄약 강화 : 각성탄은 \x04최대 레벨(40)\x03에서만 사용할 수 있습니다. (현재: %d)", MA1_PWLv[client]);
					EmitSoundToClient(client, "buttons/blip2.wav");
				}
				else if(IsPowerEnhanceActive(client))
				{
					//PrintToChat(client, "\x04[RS] \x03이미 탄약 강화가 활성화되어 있습니다.");
				}
				else if(!MA1_PWBL[client])
				{
					//PrintToChat(client, "\x04[RS] \x03탄약 강화가 쿨타임 중입니다.");
				}
				else
				{
					MA1_PWBL[client] = false;
					MA1_PWActive[client] = true;
					CreatePowerEnhanceGlow(client);
					// 최대 레벨(40) 시전: 지속 30초
					new Float:duration = RS_Calc_MA1_PW_Duration();
					bool ammoSequenceStarted = RS_MA2_HPW_StartAmmoSequence(client, duration);
					if (ammoSequenceStarted)
					{
						if (MA2_HPWLv[client] >= RS_MA2_HPW_EXPLOSIVE_LEVEL)
							PrintToChat(client, "\x04[RS] \x03고성능 각성탄: \x04폭발탄\x03을 한 번 장전했습니다.");
						else
							PrintToChat(client, "\x04[RS] \x03고성능 각성탄: \x04소이탄\x03을 한 번 장전했습니다.");
					}
					else if (MA2_HPWLv[client] > 0)
						PrintToChat(client, "\x04[RS] \x03현재 무기에는 특수탄을 적용할 수 없습니다. 작약 피해는 적용됩니다.");
					MA1_PWEndTime[client] = GetGameTime() + duration;
					g_flPowerEnhanceNextFire[client] = 0.0;
					g_flPowerEnhanceNextCharge[client] = 0.0;

					// 재사용 대기시간: 120초 (고정)
					Cooltime = RS_Calc_MA1_PW_Cooldown();
					KillSkillTimer(MA1_PWHandle[client]);
					MA1_PWHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), MA1_PWDelay, GetClientUserId(client));
					if (MA1_PWHandle[client] == INVALID_HANDLE)
						MA1_PWBL[client] = true;
					SetSkillCooldown(client, Cooltime, MA1_PWCoolTime[client]);

					// 지속 시간(버프) 종료는 재사용 대기시간과 별개로 관리한다.
					// (밸런스 조정으로 duration과 Cooltime 값이 달라져도 항상 정확한 시점에 알림)
					KillSkillTimer(MA1_PWBuffEndHandle[client]);
					MA1_PWBuffEndHandle[client] = CreateTimer(duration, MA1_PWBuffEnd, GetClientUserId(client));
					EmitSoundToClient(client, "ambient/fire/gascan_ignite1.wav");
					PrintToChat(client, "\x04[RS] \x03탄약 강화: \x04각성탄\x03이 시전되었습니다.(%.0f초)", duration);
					PrintToChat(client, "\x04[RS] \x03가공 파편탄: 조준 대상 \x04%d\x03 피해, 일반 감염자는 남은 체력 \x04%d\x03 이하이면 분쇄합니다.",
						RS_MA1_FragmentDamage(client), RS_MA1_FragmentExecuteHealth(client));
					if (MA2_HPWLv[client] > 0)
					{
					PrintToChat(client, "\x04[RS] \x03고성능 각성탄: 0.5초마다 작약 피해 \x04%d\x03, 반경 \x04%.0f\x03.",
						RS_MA2_ChargeDamage(client), RS_MA2_ChargeRadius(client));
					}
					PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", RS_Rebirth_ModifyCooldown(client, Cooltime));
				}
			}
			
			case RS_SKILL_CONFIRM_HOLY_SYMBOL://홀리심볼
			{
				if(BS1_HSBL[client])
				{
					if(PHSU == false)
					{
						PHSU = true;
						for(new target = 1; target <= MaxClients; target++)
						{
							if(IsClientInGame(target) && GetClientTeam(target) == TEAM_SURVIVOR)
								HolySymbol_ApplyToClient(target, true);
						}

						if(JD[client] == 6)
						{
							for(new target = 1; target <= MaxClients; target++)
							{
								if(IsClientInGame(target))
									PrintHintText(target, "홀리심볼이 발동되었습니다");
							}
						}

						BS1_HSBL[client] = false;
						// 홀리심볼 쿨타임 200초
						Cooltime = RS_Calc_BS1_HS_Cooldown(client);
						BS1_HSHandle[client] = CreateTimer(RS_Calc_BS1_HS_Duration(client), BS1_HSDelay, GetClientUserId(client));
						ResetBS1_HSHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), ResetBS1_HSDelay, GetClientUserId(client));
						if (ResetBS1_HSHandle[client] == INVALID_HANDLE)
							BS1_HSBL[client] = true;
						PrintToChat(client, "\x04[RS] \x03스킬 \x04홀리심볼 \x03가 시전되었습니다.");
						PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초 ", RS_Rebirth_ModifyCooldown(client, Cooltime));
						PrintToChatAll("\x04[RS] %N \x03님께서 홀리심볼을 사용하였습니다.", client);
						PrintHintText(client, "홀리심볼이 발동되었습니다");
						PrintToChatAll("\x04[RS] \x03홀리심볼 경험치 보너스: %d%%", 4 * BS1_HSLv[client] + BS2_MALv[client]);
						BS1_HS_Cheak[client] = true;
						PHSUV = BS1_HSLv[client];
						PHSUV2 = BS2_MALv[client];
						SetSkillCooldown(client, Cooltime, BS1_HSCoolTime[client]);
					}
					else
					{
						PrintToChat(client, "\x04[RS] \x03다른 플레이어가 \x04홀리심볼 \x03을 발동하고 있습니다.");
						EmitSoundToClient(client, "buttons/blip2.wav");
					}
				}
			}
			case RS_SKILL_CONFIRM_BLESSING://축복 / Blessing
			{
				// 축복은 OnPlayerRunCmd의 우클릭 상승 에지에서 즉시 처리
			}
			
			//------------------------------------------------ 구분선 ------------------------------------------------//
			
			//2차 스킬 모음
			case RS_SKILL_CONFIRM_F18: //F-18 공습 — ZOOM 준비, 공격키로 플레어 배치
			{
				// RS_AirStrike_OnRunCmd
			}
			case RS_SKILL_CONFIRM_MACHINE_GUN://감시 포탑
			{
				if(TC2_SMBL[client])
				{
					int spawnResult = RS_MachineGun_Spawn(client);
					if(spawnResult != RSMG_SPAWN_OK)
					{
						if(spawnResult == RSMG_SPAWN_LEVEL)
							PrintHintText(client, "감시 포탑은 스킬 Lv.%d부터 사용할 수 있습니다.", RSMG_REQUIRED_LEVEL);
						else if(spawnResult == RSMG_SPAWN_LIMIT)
							PrintHintText(client, "감시 포탑은 현재 최대 %d대까지 설치할 수 있습니다.", RSMG_GetTurretLimit(client));
						else if(spawnResult == RSMG_SPAWN_GLOBAL)
							PrintHintText(client, "서버에 설치된 감시 포탑이 너무 많습니다.");
						else
							PrintHintText(client, "이 위치에는 감시 포탑을 설치할 수 없습니다.");
						EmitSoundToClient(client, "buttons/blip2.wav");
						return Plugin_Continue;
					}

					TC2_SMBL[client] = false;
					Cooltime = RSMG_GetCooldown(client);
					KillSkillTimer(TC2_SMHandle[client]);
					TC2_SMHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), TC2_SMDelay, GetClientUserId(client));
					if (TC2_SMHandle[client] == INVALID_HANDLE)
						TC2_SMBL[client] = true;
					PrintToChat(client, "\x04[RS] \x03스킬 \x04감시 포탑\x03을 배치하였습니다.");
					PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", RS_Rebirth_ModifyCooldown(client, Cooltime));
					SetSkillCooldown(client, Cooltime, TC2_SMCoolTime[client]);
				}
			}
			case RS_SKILL_CONFIRM_LIGHTNING_FIELD:
			{
				// ZOOM prepares the cast; Event_Weapon_Fire selects the location.
			}
			case RS_SKILL_CONFIRM_PHOENIX_BEAM:
			{
				// Melee swings fire the beam from Event_Weapon_Fire.
			}
			case RS_SKILL_CONFIRM_GENESIS: //제네시스
			{
				if(BS2_GSBL[client] && !BS2_GSU[client])
				{
					BS2_GSCT[client] = 0;
					BS2_GSU[client] = true;
					BS2_GSBL[client] = false;
					Cooltime = 100.0 - 0.3*BS2_GSLv[client];
					if (Cooltime < 0.0) Cooltime = 0.0;
					BS2_GSHandle[client] = RS_CreateCooldownTimer(RS_Rebirth_ModifyCooldown(client, Cooltime), BS2_GSDelay, GetClientUserId(client));
					if (BS2_GSHandle[client] == INVALID_HANDLE)
						BS2_GSBL[client] = true;
					PrintToChat(client, "\x04[RS] \x04공격키\x03를 누르면 \x04제네시스\x03가 시전됩니다.");
					PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초 ", RS_Rebirth_ModifyCooldown(client, Cooltime));
					SetSkillCooldown(client, Cooltime, BS2_GSCoolTime[client]);
				}
			}
		}
	}
	return Plugin_Continue;
}

//아군 치료 이벤트(First Aid 사용)
public Event_Heal_Success(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new target = GetClientOfUserId(GetEventInt(event, "subject"));
	
	if(client > 0 && client <= MaxClients)
	{
		if(!IsClientInGame(client)) return;
		if(IsFakeClient(client)) return;
		if(!IsValidClient(target, false, true)) return;
	
		if(GetClientTeam(client) != TEAM_SURVIVOR || GetClientTeam(target) != TEAM_SURVIVOR) return;
		
		if(client == target)
		{
			if(pointson)
			{
				//noting
			}
			if(rpgson)
			{
				if(!WA1_BSActive[target])
				{
					// 중앙 체력 적용 함수에서 최대 체력과 현재 체력을 함께 갱신한다.
					RPG_ApplyHealthStat(target, true);
				}
			}
		}
		else
		{
			if(rpgson)
			{
				if(!WA1_BSActive[target])
				{
					// 중앙 체력 적용 함수에서 최대 체력과 현재 체력을 함께 갱신한다.
					RPG_ApplyHealthStat(target, true);
				}
				RS_Difficulty_AddExperience(client, GetConVarInt(HelExp));
				PrintToChat(client, "\x04[RS] \x03아군(\x04%N\x03)님을 치료한 기여 경험치: \x04%d\x03 경험치", target, GetConVarInt(HelExp));
			}
		}
	}
}

//전기충격기 소생 이벤트
public Event_Defib(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new target = GetClientOfUserId(GetEventInt(event, "subject"));
	
	if(client > 0 && client <= MaxClients)
	{
		if(!IsClientInGame(client)) return;
		if(IsFakeClient(client)) return;
		if(!IsValidClient(target, false, true)) return;
	
		if(GetClientTeam(client) != TEAM_SURVIVOR || GetClientTeam(target) != TEAM_SURVIVOR) return;
		
		if(rpgson)
		{
			RS_Difficulty_AddExperience(client, GetConVarInt(DefExp));
			PrintToChat(client, "\x04[RS] \x03아군(\x04%N\x03)님을 부활시킨 경험치: \x04%d\x03 경험치", target, GetConVarInt(DefExp));
			RebuildStatus(target);
		}
	}
}

//아군을 일으킨 보상 이벤트
public Event_Revive(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new target = GetClientOfUserId(GetEventInt(event, "subject"));
	
	if (client > 0 && client <= MaxClients)
	{
		if(!IsClientInGame(client)) return;
		if(IsFakeClient(client)) return;
		
		if(client == target) return;
		if(!IsValidClient(target, false, true)) return;
		if(GetClientTeam(client) != TEAM_SURVIVOR || GetClientTeam(target) != TEAM_SURVIVOR) return;
		
		if(rpgson)
		{
			RS_Difficulty_AddExperience(client, GetConVarInt(RevExp));
			PrintToChat(client, "\x04[RS] \x03아군(\x04%N\x03)님을 도와준 경험치: \x04%d\x03 경험치",target ,GetConVarInt(RevExp));
			RebuildStatus(target);
		}
	}
}

//일반 좀비 처치 이벤트
public Event_Common_Infected_Kill(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "attacker"));
	new deadEntity = GetEventInt(event, "entityid");
	if(deadEntity > MaxClients && deadEntity < sizeof(g_PowerEnhanceSuppressHurt))
		g_PowerEnhanceSuppressHurt[deadEntity] = false;
	new headshot = GetEventBool(event, "headshot");
	new minigun = GetEventBool(event, "minigun");
	
	if (client > 0 && client <= MaxClients)
	{
		if(!IsClientInGame(client)) return;
		if(IsFakeClient(client)) return;
		if(GetClientTeam(client) != TEAM_SURVIVOR) return;
		
		ComClientCount[client] += 1;
		
		if(pointson)
		{
			if(headshot)
			{
				PrintCenterText(client, "::: 헤드샷 처치 보너스 코인 획득 :::");
				ComClientCount[client] += GetConVarInt(ComShotCount);
			}
			if(minigun)
			{
				PrintCenterText(client, "::: 미니건 처치 보너스 코인 획득 :::");
				ComClientCount[client] += GetConVarInt(ComMiniCount);
			}
			if(ComClientCount[client] >= GetConVarInt(ComLimitCount))
			{
				new coinReward = RS_Difficulty_GetPersonalCoinReward(client, GetConVarInt(ComCoin));
				coins[client] += coinReward;
				RS_Data_MarkDirty(client);
				PrintToChat(client, "\x04[RS] \x03일정 수의 좀비 처치: \x04%d\x03 코인", coinReward);
				ComClientCount[client] -= GetConVarInt(ComLimitCount);
			}
		}
		if(rpgson)
		{
			if(headshot)
			{
				PrintCenterText(client, "::: 헤드샷 처치 보너스 경험치 획득 :::");
				RS_Difficulty_GiveCommonExperience(client, GetConVarInt(ComExpShot));
			}
			if(minigun)
			{
				PrintCenterText(client, "::: 미니건 처치 보너스 경험치 획득 :::");
				RS_Difficulty_GiveCommonExperience(client, GetConVarInt(ComExpMini));
			}
			RS_Difficulty_GiveCommonExperience(client, GetConVarInt(ComExp));
		}
	}
}

//위치 처치 이벤트
public Event_Witch_Kill(Handle:event, String:event_name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	new instakill = GetEventBool(event, "oneshot");
	
	if (client > 0 && client <= MaxClients)
	{
		if(!IsClientInGame(client)) return;
		if(GetClientTeam(client) != TEAM_SURVIVOR) return;
		if(IsFakeClient(client)) return;
		
		if(pointson)
		{
			PrintToChat(client, "\x04[RS] \x03위치 처치: \x04%d\x03 코인 \x04%d\x03 경험치 획득", RS_Difficulty_GetPersonalCoinReward(client, GetConVarInt(WitCoin)), RS_Difficulty_GetPersonalReward(client, GetConVarInt(WitExp)));
			coins[client] += RS_Difficulty_GetPersonalCoinReward(client, GetConVarInt(WitCoin));
			RS_Data_MarkDirty(client);
		}
		if(rpgson)
		{
			RS_Difficulty_AddExperience(client, RS_Difficulty_GetPersonalReward(client, GetConVarInt(WitExp)));
			if(instakill)
				RS_Difficulty_AddExperience(client, RS_Difficulty_GetPersonalReward(client, GetConVarInt(WitExpOne)));
		}
		if(instakill)
		{
			PrintToChat(client, "\x04[RS] \x03위치 원샷원킬 보너스: \x04%d\x03 코인 \x04%d\x03 경험치 획득", RS_Difficulty_GetPersonalCoinReward(client, GetConVarInt(WitCoinOne)), RS_Difficulty_GetPersonalReward(client, GetConVarInt(WitExpOne)));
			if(pointson)
			{
				coins[client] += RS_Difficulty_GetPersonalCoinReward(client, GetConVarInt(WitCoinOne));
				RS_Data_MarkDirty(client);
			}
		}
	}
}


//------------------------------------------------ 구분선 ------------------------------------------------//

//헬퍼 함수 모음(사용하지 않더라도 유지할 것)
bool:IsPlayerTank(client)
{
	if(GetEntProp(client,Prop_Send,"m_zombieClass") == ZC_TANK) return true;
	
	return false;
}

bool:IsPlayerGhost(client)
{
	if(GetEntProp(client, Prop_Send, "m_isGhost", 1)) return true;
	
	return false;
}

bool:IsPlayerIncap(client)
{
	if(GetEntProp(client, Prop_Send, "m_isIncapacitated", 1)) return true;
	
	return false;
}

// 미니건/장착형 기관총 사용 여부 (피바라기·기력 꼼수 차단용)
// m_usingMountedWeapon 은 Send 프로퍼티가 아닌 서버에 있어
// Prop_Send로 읽으면 native 오류로 hurt 콜백 전체가 중단된다.
bool:IsPlayerUsingMinigun(client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return false;

	if (HasEntProp(client, Prop_Send, "m_usingMountedGun")
		&& GetEntProp(client, Prop_Send, "m_usingMountedGun") > 0)
	{
		return true;
	}

	if (HasEntProp(client, Prop_Data, "m_usingMountedGun")
		&& GetEntProp(client, Prop_Data, "m_usingMountedGun") > 0)
	{
		return true;
	}

	if (HasEntProp(client, Prop_Data, "m_usingMountedWeapon")
		&& GetEntProp(client, Prop_Data, "m_usingMountedWeapon") > 0)
	{
		return true;
	}

	return false;
}

// 화염/화염병 투척에 대한 지속 데미지 여부 (피바라기 및 기력 획득 악용 차단용)
bool:IsBurnDamageType(dmgType)
{
	if(dmgType & (DMG_BURN | DMG_SLOWBURN))
		return true;
	return false;
}

bool:IsBlastDamageType(dmgType)
{
	// DMG_BLAST = (1 << 6) = 64
	if(dmgType & 64)
		return true;
	return false;
}

bool:IsIndirectWeaponDamageType(dmgType, const String:weaponname[])
{
	if(IsBurnDamageType(dmgType))
		return true;

	// Direct explosive-ammo bullets and the grenade launcher retain their weapon bonuses.
	if(IsBlastDamageType(dmgType) && !(dmgType & 2)
		&& !StrEqual(weaponname, "weapon_grenade_launcher", false))
	{
		return true;
	}

	return false;
}

bool:IsAmmoUPDamageSource(dmgType, const String:weaponname[])
{
	return IsAmmoUPWeapon(weaponname)
		&& !IsIndirectWeaponDamageType(dmgType, weaponname);
}

bool:IsMeleeWeaponDamageSource(dmgType, const String:weaponname[])
{
	return (StrEqual(weaponname, "weapon_melee", false)
		|| StrEqual(weaponname, "melee", false)
		|| StrEqual(weaponname, "weapon_chainsaw", false))
		&& !IsIndirectWeaponDamageType(dmgType, weaponname);
}

// GetClientWeapon은 근접 타격 시점에 비어 있거나 "melee"만 넘어온다.
// 그 경우에도 활성 무기가 근접이면 상한을 적용한다.
bool:IsSurvivorMeleeHit(attacker, dmgType, const String:weaponname[])
{
	if(attacker < 1 || attacker > MaxClients || IsPlayerUsingMinigun(attacker))
		return false;

	if((dmgType & (DMG_BURN | DMG_SLOWBURN | DMG_BLAST)) != 0
		&& (dmgType & (DMG_CLUB | DMG_SLASH)) == 0)
	{
		return false;
	}

	if(IsMeleeWeaponDamageSource(dmgType, weaponname))
		return true;

	if(!RS_SwordMaster_AttackerHoldsMelee(attacker))
		return false;

	return weaponname[0] == '\0' || (dmgType & (DMG_CLUB | DMG_SLASH)) != 0;
}

// 스킬 메뉴 현재 수치 + 공용 스킬 공식 (모든 #define 이후에 include)
#include "RPG_SHOP/RPG_FUNCTION/RS_RPG_Skill_Details_Stats.sp"
