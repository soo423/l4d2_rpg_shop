#if defined _RS_BALANCE_INCLUDED
	#endinput
#endif
#define _RS_BALANCE_INCLUDED

// =============================================================================
// RS_Balance.sp
// 상점 밸런스 로더.
//
// addons/sourcemod/configs/rpg_shop/balance.cfg 를 플러그인 시작,
// 설정 실행(OnConfigsExecuted), 맵 시작 때 읽어 정수 표에 넣는다.
// 상점 표시, 잔액 확인, 차감은 이 표의 접근자만 사용한다.
//
// 우선순위
//   1. balance.cfg 에 키가 있으면 그 값
//   2. 키가 없으면 같은 항목의 ConVar (cfg/sourcemod/RPG_SHOP_Su_In.cfg)
//   3. ConVar도 없으면 아래 표의 기본값
//   파일 자체가 없으면 2번으로 전부 동작한다.
//
// 다시 읽기
//   sm_rpg_reloadbalance (루트) 또는 디버그 메뉴의 "밸런스 파일 다시 읽기".
//   문법 오류가 난 키는 적용하지 않고 이전 값을 유지한다.
//   키가 그냥 없으면 ConVar/기본값으로 돌아간다.
//
// skills 섹션은 스킬 계수다. level 은 다음 단계용으로 값만 확인한다.
// 0번부터 47번 가격은 상점 구매 번호와 같다. 그 번호가 실제로 지급하는 무기의 가격이다.
// =============================================================================

#define RS_BAL_ITEM_COUNT 48
#define RS_SHOP_ITEM_SLOTS 58
#define RS_BAL_NOTE_MAX 12

enum
{
	RS_BAL_REBIRTH_BASE = 48,
	RS_BAL_REBIRTH_PER,
	RS_BAL_REBIRTH_LEVEL,
	RS_BAL_JUMP_PRICE,
	RS_BAL_JUMP_LIMIT,
	RS_BAL_JUMP_LEVEL,
	RS_BAL_AMMOUP_BASE,
	RS_BAL_AMMOUP_STEP,
	RS_BAL_AMMOUP_LIMIT,
	RS_BAL_AMMOUP_LEVEL,
	RS_BAL_LVUP_BASE,
	RS_BAL_LVUP_PER,
	RS_BAL_RESET_PRICE,
	RS_BAL_RESET_LEVEL,
	RS_BAL_SKILL_RESET,
	RS_BAL_PERK_RESET,
	RS_BAL_RCOIN_SKILL_COST,
	RS_BAL_RCOIN_SKILL_AMT,
	RS_BAL_RCOIN_STAT_COST,
	RS_BAL_RCOIN_STAT_AMT,
	RS_BAL_PERK_LEARN,
	RS_BAL_DISCOUNT_PCT,
	RS_BAL_DISCOUNT_JOB,
	RS_BAL_LIMIT_AMMO,
	RS_BAL_LIMIT_THROW,
	RS_BAL_COUNT
};

Handle g_RSBalCvar[RS_BAL_COUNT];
int g_RSBalValue[RS_BAL_COUNT];
bool g_RSBalFromFile[RS_BAL_COUNT];
int g_RSBalSnapshot[RS_BAL_COUNT];
int g_RSItemDiscount[RS_SHOP_ITEM_SLOTS];
int g_RSItemDiscountSnapshot[RS_SHOP_ITEM_SLOTS];

bool g_bRSBalanceReady = false;
bool g_bRSBalanceReportChanges = false;
bool g_bRSBalanceFileFound = false;
int g_RSBalFallbackCount = 0;
int g_RSBalFromFileCount = 0;
int g_RSBalChangeTotal = 0;
int g_RSBalWarnTotal = 0;
int g_RSBalErrorTotal = 0;
int g_RSBalChangeCount = 0;
int g_RSBalWarnCount = 0;
int g_RSBalErrorCount = 0;
char g_RSBalChange[RS_BAL_NOTE_MAX][192];
char g_RSBalWarn[RS_BAL_NOTE_MAX][192];
char g_RSBalError[RS_BAL_NOTE_MAX][192];

// 구매 번호별 할인 기본값. 0-47은 일반 상품, 48 이후는 캐릭터/환생 코인 상점.
static const int g_RSItemDiscountDefault[RS_SHOP_ITEM_SLOTS] =
{

// RS_BAL_DISCOUNT_BEGIN
	1, // shop.items.adrenaline.discount
	1, // shop.items.pills.discount
	1, // shop.items.medkit.discount
	1, // shop.items.defib.discount
	1, // shop.items.heal.discount
	1, // shop.items.incap_heal.discount
	1, // shop.items.ak47.discount
	1, // shop.items.m16.discount
	1, // shop.items.scar.discount
	1, // shop.items.sg552.discount
	1, // shop.items.smg_silenced.discount
	1, // shop.items.smg_mp5.discount
	1, // shop.items.smg.discount
	1, // shop.items.m60.discount
	1, // shop.items.sniper_hunting.discount
	1, // shop.items.sniper_awp.discount
	1, // shop.items.sniper_military.discount
	1, // shop.items.sniper_scout.discount
	1, // shop.items.pipe_bomb.discount
	1, // shop.items.molotov.discount
	1, // shop.items.vomitjar.discount
	1, // shop.items.shotgun.discount
	1, // shop.items.shotgun_auto.discount
	1, // shop.items.shotgun_spas.discount
	1, // shop.items.shotgun_chrome.discount
	1, // shop.items.pistol.discount
	1, // shop.items.magnum.discount
	1, // shop.items.explosive_ammo.discount
	1, // shop.items.incendiary_ammo.discount
	1, // shop.items.firework.discount
	1, // shop.items.katana.discount
	1, // shop.items.knife.discount
	1, // shop.items.chainsaw.discount
	1, // shop.items.tonfa.discount
	1, // shop.items.machete.discount
	1, // shop.items.golfclub.discount
	1, // shop.items.crowbar.discount
	1, // shop.items.fireaxe.discount
	1, // shop.items.electric_guitar.discount
	1, // shop.items.frying_pan.discount
	1, // shop.items.cricket_bat.discount
	1, // shop.items.baseball_bat.discount
	1, // shop.items.shovel.discount
	1, // shop.items.pitchfork.discount
	1, // shop.items.laser_sight.discount
	1, // shop.items.teammate_respawn.discount
	1, // shop.items.suicide.discount
	1, // shop.items.ammo_resupply.discount
	0, // shop.reincarnation.discount
	0, // shop.jump_upgrade.discount
	0, // shop.ammo_upgrade.discount
	0, // shop.level_up.discount
	0, // shop.full_reset.discount
	0, // item 53 unused
	0, // shop.skill_reset.discount
	0, // shop.perk_reset.discount
	0, // shop.rebirth_coin_shop.skill_discount
	0, // shop.rebirth_coin_shop.stat_discount
// RS_BAL_DISCOUNT_END
};

static const int g_RSBalDefault[RS_BAL_COUNT] =
{
	// RS_BAL_DEFAULTS_BEGIN
	5, // shop.items.adrenaline.price
	10, // shop.items.pills.price
	40, // shop.items.medkit.price
	100, // shop.items.defib.price
	50, // shop.items.heal.price
	10, // shop.items.incap_heal.price
	15, // shop.items.ak47.price
	15, // shop.items.m16.price
	15, // shop.items.scar.price
	15, // shop.items.sg552.price
	10, // shop.items.smg_silenced.price
	10, // shop.items.smg_mp5.price
	10, // shop.items.smg.price
	20, // shop.items.m60.price
	15, // shop.items.sniper_hunting.price
	15, // shop.items.sniper_awp.price
	15, // shop.items.sniper_military.price
	10, // shop.items.sniper_scout.price
	10, // shop.items.pipe_bomb.price
	15, // shop.items.molotov.price
	10, // shop.items.vomitjar.price
	5, // shop.items.shotgun.price
	10, // shop.items.shotgun_auto.price
	10, // shop.items.shotgun_spas.price
	5, // shop.items.shotgun_chrome.price
	5, // shop.items.pistol.price
	5, // shop.items.magnum.price
	10, // shop.items.explosive_ammo.price
	10, // shop.items.incendiary_ammo.price
	20, // shop.items.firework.price
	5, // shop.items.katana.price
	5, // shop.items.knife.price
	5, // shop.items.chainsaw.price
	5, // shop.items.tonfa.price
	5, // shop.items.machete.price
	5, // shop.items.golfclub.price
	5, // shop.items.crowbar.price
	5, // shop.items.fireaxe.price
	5, // shop.items.electric_guitar.price
	5, // shop.items.frying_pan.price
	5, // shop.items.cricket_bat.price
	5, // shop.items.baseball_bat.price
	5, // shop.items.shovel.price
	5, // shop.items.pitchfork.price
	0, // shop.items.laser_sight.price
	50, // shop.items.teammate_respawn.price
	100, // shop.items.suicide.price
	5, // shop.items.ammo_resupply.price
	500, // shop.reincarnation.base
	20, // shop.reincarnation.per_rebirth
	70, // shop.reincarnation.required_level
	3000, // shop.jump_upgrade.price
	1, // shop.jump_upgrade.limit
	50, // shop.jump_upgrade.required_level
	1500, // shop.ammo_upgrade.base
	1, // shop.ammo_upgrade.stage_step
	40, // shop.ammo_upgrade.limit
	70, // shop.ammo_upgrade.required_level
	30, // shop.level_up.base
	5, // shop.level_up.per_level
	200, // shop.full_reset.price
	20, // shop.full_reset.required_level
	0, // shop.skill_reset.price
	50, // shop.perk_reset.price
	1, // shop.rebirth_coin_shop.skill_point_cost
	10, // shop.rebirth_coin_shop.skill_point_amount
	1, // shop.rebirth_coin_shop.stat_point_cost
	60, // shop.rebirth_coin_shop.stat_point_amount
	1, // shop.rebirth_coin_shop.perk_learn_cost
	2, // shop.discount.percent_per_level
	6, // shop.discount.job
	5, // shop.limits.ammo_resupply
	5, // shop.limits.throwables
	// RS_BAL_DEFAULTS_END
};

static const char g_RSBalKv1[][] =
{
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"items",
	"reincarnation",
	"reincarnation",
	"reincarnation",
	"jump_upgrade",
	"jump_upgrade",
	"jump_upgrade",
	"ammo_upgrade",
	"ammo_upgrade",
	"ammo_upgrade",
	"ammo_upgrade",
	"level_up",
	"level_up",
	"full_reset",
	"full_reset",
	"skill_reset",
	"perk_reset",
	"rebirth_coin_shop",
	"rebirth_coin_shop",
	"rebirth_coin_shop",
	"rebirth_coin_shop",
	"rebirth_coin_shop",
	"discount",
	"discount",
	"limits",
	"limits",
};

static const char g_RSBalKv2[][] =
{
	"adrenaline",
	"pills",
	"medkit",
	"defib",
	"heal",
	"incap_heal",
	"ak47",
	"m16",
	"scar",
	"sg552",
	"smg_silenced",
	"smg_mp5",
	"smg",
	"m60",
	"sniper_hunting",
	"sniper_awp",
	"sniper_military",
	"sniper_scout",
	"pipe_bomb",
	"molotov",
	"vomitjar",
	"shotgun",
	"shotgun_auto",
	"shotgun_spas",
	"shotgun_chrome",
	"pistol",
	"magnum",
	"explosive_ammo",
	"incendiary_ammo",
	"firework",
	"katana",
	"knife",
	"chainsaw",
	"tonfa",
	"machete",
	"golfclub",
	"crowbar",
	"fireaxe",
	"electric_guitar",
	"frying_pan",
	"cricket_bat",
	"baseball_bat",
	"shovel",
	"pitchfork",
	"laser_sight",
	"teammate_respawn",
	"suicide",
	"ammo_resupply",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
	"",
};

static const char g_RSBalKey[][] =
{
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"price",
	"base",
	"per_rebirth",
	"required_level",
	"price",
	"limit",
	"required_level",
	"base",
	"stage_step",
	"limit",
	"required_level",
	"base",
	"per_level",
	"price",
	"required_level",
	"price",
	"price",
	"skill_point_cost",
	"skill_point_amount",
	"stat_point_cost",
	"stat_point_amount",
	"perk_learn_cost",
	"percent_per_level",
	"job",
	"ammo_resupply",
	"throwables",
};

static const char g_RSBalLogName[][] =
{
	"shop.items.adrenaline.price",
	"shop.items.pills.price",
	"shop.items.medkit.price",
	"shop.items.defib.price",
	"shop.items.heal.price",
	"shop.items.incap_heal.price",
	"shop.items.ak47.price",
	"shop.items.m16.price",
	"shop.items.scar.price",
	"shop.items.sg552.price",
	"shop.items.smg_silenced.price",
	"shop.items.smg_mp5.price",
	"shop.items.smg.price",
	"shop.items.m60.price",
	"shop.items.sniper_hunting.price",
	"shop.items.sniper_awp.price",
	"shop.items.sniper_military.price",
	"shop.items.sniper_scout.price",
	"shop.items.pipe_bomb.price",
	"shop.items.molotov.price",
	"shop.items.vomitjar.price",
	"shop.items.shotgun.price",
	"shop.items.shotgun_auto.price",
	"shop.items.shotgun_spas.price",
	"shop.items.shotgun_chrome.price",
	"shop.items.pistol.price",
	"shop.items.magnum.price",
	"shop.items.explosive_ammo.price",
	"shop.items.incendiary_ammo.price",
	"shop.items.firework.price",
	"shop.items.katana.price",
	"shop.items.knife.price",
	"shop.items.chainsaw.price",
	"shop.items.tonfa.price",
	"shop.items.machete.price",
	"shop.items.golfclub.price",
	"shop.items.crowbar.price",
	"shop.items.fireaxe.price",
	"shop.items.electric_guitar.price",
	"shop.items.frying_pan.price",
	"shop.items.cricket_bat.price",
	"shop.items.baseball_bat.price",
	"shop.items.shovel.price",
	"shop.items.pitchfork.price",
	"shop.items.laser_sight.price",
	"shop.items.teammate_respawn.price",
	"shop.items.suicide.price",
	"shop.items.ammo_resupply.price",
	"shop.reincarnation.base",
	"shop.reincarnation.per_rebirth",
	"shop.reincarnation.required_level",
	"shop.jump_upgrade.price",
	"shop.jump_upgrade.limit",
	"shop.jump_upgrade.required_level",
	"shop.ammo_upgrade.base",
	"shop.ammo_upgrade.stage_step",
	"shop.ammo_upgrade.limit",
	"shop.ammo_upgrade.required_level",
	"shop.level_up.base",
	"shop.level_up.per_level",
	"shop.full_reset.price",
	"shop.full_reset.required_level",
	"shop.skill_reset.price",
	"shop.perk_reset.price",
	"shop.rebirth_coin_shop.skill_point_cost",
	"shop.rebirth_coin_shop.skill_point_amount",
	"shop.rebirth_coin_shop.stat_point_cost",
	"shop.rebirth_coin_shop.stat_point_amount",
	"shop.rebirth_coin_shop.perk_learn_cost",
	"shop.discount.percent_per_level",
	"shop.discount.job",
	"shop.limits.ammo_resupply",
	"shop.limits.throwables",
};

static const int g_RSBalDiscountItem[RS_BAL_COUNT] =
{
	0,
	1,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	11,
	12,
	13,
	14,
	15,
	16,
	17,
	18,
	19,
	20,
	21,
	22,
	23,
	24,
	25,
	26,
	27,
	28,
	29,
	30,
	31,
	32,
	33,
	34,
	35,
	36,
	37,
	38,
	39,
	40,
	41,
	42,
	43,
	44,
	45,
	46,
	47,
	48,
	-1,
	-1,
	49,
	-1,
	-1,
	50,
	-1,
	-1,
	-1,
	51,
	-1,
	52,
	-1,
	54,
	55,
	56,
	-1,
	57,
	-1,
	-1,
	-1,
	-1,
	-1,
	-1,
};

static const char g_RSBalDiscountKey[][] =
{
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"discount",
	"",
	"",
	"discount",
	"",
	"",
	"discount",
	"",
	"",
	"",
	"discount",
	"",
	"discount",
	"",
	"discount",
	"discount",
	"skill_discount",
	"",
	"stat_discount",
	"",
	"",
	"",
	"",
	"",
	"",
};

static void RS_Balance_BindCvars()
{
	for (int id = 0; id < RS_BAL_COUNT; id++)
		g_RSBalCvar[id] = INVALID_HANDLE;
	g_RSBalCvar[0] = points_health_adrenaline;
	g_RSBalCvar[1] = points_health_pills;
	g_RSBalCvar[2] = points_health_medkit;
	g_RSBalCvar[3] = points_health_defib;
	g_RSBalCvar[4] = points_health_heal;
	g_RSBalCvar[5] = points_health_incapheal;
	g_RSBalCvar[6] = points_rifle_ak47;
	g_RSBalCvar[7] = points_rifle_m16;
	g_RSBalCvar[8] = points_rifle_desert;
	g_RSBalCvar[9] = points_rifle_sg552;
	g_RSBalCvar[10] = points_smg_silenced;
	g_RSBalCvar[11] = points_smg_mp5;
	g_RSBalCvar[12] = points_smg_smg;
	g_RSBalCvar[13] = points_smg_m60;
	g_RSBalCvar[14] = points_snp_hunting;
	g_RSBalCvar[15] = points_snp_awp;
	g_RSBalCvar[16] = points_snp_military;
	g_RSBalCvar[17] = points_snp_scout;
	g_RSBalCvar[18] = points_hup_pipebomb;
	g_RSBalCvar[19] = points_hup_molotov;
	g_RSBalCvar[20] = points_hup_vomitjar;
	g_RSBalCvar[21] = points_shot_shotgun;
	g_RSBalCvar[22] = points_shot_auto;
	g_RSBalCvar[23] = points_shot_spas;
	g_RSBalCvar[24] = points_shot_chrome;
	g_RSBalCvar[25] = points_pistol_pistol;
	g_RSBalCvar[26] = points_pistol_magnum;
	g_RSBalCvar[27] = points_expl_explosive;
	g_RSBalCvar[28] = points_expl_incendiary;
	g_RSBalCvar[29] = points_expl_firework;
	g_RSBalCvar[30] = points_melee_katana;
	g_RSBalCvar[31] = points_melee_knife;
	g_RSBalCvar[32] = points_melee_chainsaw;
	g_RSBalCvar[33] = points_melee_tonfa;
	g_RSBalCvar[34] = points_melee_machete;
	g_RSBalCvar[35] = points_melee_golfclub;
	g_RSBalCvar[36] = points_melee_crowbar;
	g_RSBalCvar[37] = points_melee_fireaxe;
	g_RSBalCvar[38] = points_melee_electric_guitar;
	g_RSBalCvar[39] = points_melee_frying_pan;
	g_RSBalCvar[40] = points_melee_cricket_bat;
	g_RSBalCvar[41] = points_melee_baseball_bat;
	g_RSBalCvar[42] = points_melee_shovel;
	g_RSBalCvar[43] = points_melee_pitchfork;
	g_RSBalCvar[44] = laserpoints;
	g_RSBalCvar[45] = respawnbesidememberpoints;
	g_RSBalCvar[46] = suicidepoints;
	g_RSBalCvar[47] = ammobuy;
	g_RSBalCvar[48] = reincarnationReqpoints;
	g_RSBalCvar[50] = reincarnationlv;
	g_RSBalCvar[51] = Jump_Coins;
	g_RSBalCvar[52] = Jumplimit;
	g_RSBalCvar[54] = AmmoUP_Coins;
	g_RSBalCvar[56] = AmmoUPlimit;
	g_RSBalCvar[58] = lvuppoints;
	g_RSBalCvar[60] = points_rpg_reaet_all;
	g_RSBalCvar[71] = buyremainmax;
	g_RSBalCvar[72] = buyremainmax2;
}

#include "RPG_SHOP/RS_BALANCE/RS_Balance_Skills.sp"

// -----------------------------------------------------------------------------
// 로드와 리로드
// -----------------------------------------------------------------------------

stock void RS_Balance_OnPluginStart()
{
	RS_Balance_BindCvars();
	for (int id = 0; id < RS_BAL_COUNT; id++)
		g_RSBalValue[id] = g_RSBalDefault[id];
	for (int item = 0; item < RS_SHOP_ITEM_SLOTS; item++)
		g_RSItemDiscount[item] = g_RSItemDiscountDefault[item];
	for (int id = 0; id < RS_SK_COUNT; id++)
		g_RSSkillValue[id] = g_RSSkillDefault[id];

	RegAdminCmd("sm_rpg_reloadbalance", RS_Balance_Command, ADMFLAG_ROOT, "상점과 스킬 balance.cfg 를 다시 읽습니다.");
	RS_Balance_Load(false, 0);
}

// 맵이 시작되면 파일을 다시 읽는다. 채팅으로 알리지는 않는다.
stock void RS_Balance_OnMapStart()
{
	RS_Balance_Load(false, 0);
}

// AutoExecConfig 가 ConVar를 덮어쓴 뒤에 대체값을 다시 고른다.
stock void RS_Balance_OnConfigsExecuted()
{
	RS_Balance_Load(false, 0);
}

// 루트 관리자 명령과 디버그 메뉴가 같이 호출한다.
stock void RS_Balance_Reload(int client)
{
	RS_Balance_Load(true, client);
}

public Action RS_Balance_Command(int client, int args)
{
	#pragma unused args
	RS_Balance_Reload(client);
	return Plugin_Handled;
}

static void RS_Balance_Load(bool announce, int client)
{
	RS_Balance_BeginLoad();

	char path[PLATFORM_MAX_PATH];
	RS_Balance_Path(path, sizeof(path));
	if (!FileExists(path))
	{
		g_bRSBalanceFileFound = false;
		RS_Balance_AddWarn("balance.cfg 가 없습니다. 상점 가격은 ConVar, 스킬 계수는 코드 기본값을 사용합니다.");
		RS_Balance_ApplyAllFallbacks(false);
		RS_Balance_ResetDiscounts();
		RS_Balance_ResetSkills();
		g_RSBalFallbackCount = RS_BAL_COUNT + RS_SK_COUNT;
	}
	else
	{
		g_bRSBalanceFileFound = true;
		KeyValues kv = new KeyValues("RPGShopBalance");
		if (!kv.ImportFromFile(path))
		{
			RS_Balance_AddError("balance.cfg 문법을 해석하지 못했습니다. 이전 값을 유지합니다.");
			if (!g_bRSBalanceReady)
			{
				RS_Balance_ApplyAllFallbacks(false);
				RS_Balance_ResetDiscounts();
			}
		}
		else
		{
			RS_Balance_ReadShop(kv);
			RS_Balance_ReadSkills(kv);
			RS_Balance_NoteFuture(kv);
		}
		delete kv;
	}

	RS_Balance_Finish(announce, client);
}

static void RS_Balance_BeginLoad()
{
	g_bRSBalanceReportChanges = g_bRSBalanceReady;
	g_RSBalFallbackCount = 0;
	g_RSBalFromFileCount = 0;
	g_RSBalChangeTotal = 0;
	g_RSBalWarnTotal = 0;
	g_RSBalErrorTotal = 0;
	g_RSBalChangeCount = 0;
	g_RSBalWarnCount = 0;
	g_RSBalErrorCount = 0;
	for (int id = 0; id < RS_BAL_COUNT; id++)
		g_RSBalSnapshot[id] = g_RSBalValue[id];
	for (int item = 0; item < RS_SHOP_ITEM_SLOTS; item++)
		g_RSItemDiscountSnapshot[item] = g_RSItemDiscount[item];
	for (int id = 0; id < RS_SK_COUNT; id++)
		g_RSSkillSnapshot[id] = g_RSSkillValue[id];
}

static void RS_Balance_Path(char[] path, int maxlen)
{
	BuildPath(Path_SM, path, maxlen, "configs/rpg_shop/balance.cfg");
}

static void RS_Balance_ApplyAllFallbacks(bool warn)
{
	for (int id = 0; id < RS_BAL_COUNT; id++)
		RS_Balance_ApplyFallback(id, warn);
}

static void RS_Balance_ResetSkills()
{
	for (int id = 0; id < RS_SK_COUNT; id++)
	{
		g_RSSkillValue[id] = g_RSSkillDefault[id];
		g_bRSSkillFromFile[id] = false;
	}
}

static void RS_Balance_ResetDiscounts()
{
	for (int item = 0; item < RS_SHOP_ITEM_SLOTS; item++)
		g_RSItemDiscount[item] = g_RSItemDiscountDefault[item];
}

static void RS_Balance_ApplyFallback(int id, bool warn)
{
	int value = g_RSBalDefault[id];
	if (g_RSBalCvar[id] != INVALID_HANDLE)
		value = GetConVarInt(g_RSBalCvar[id]);
	g_RSBalValue[id] = value;
	g_RSBalFromFile[id] = false;
	if (!warn || !g_bRSBalanceFileFound)
		return;

	g_RSBalFallbackCount++;
	char message[192];
	Format(message, sizeof(message), "%s 키가 없어 ConVar/기본값 %d 을 사용합니다.", g_RSBalLogName[id], value);
	RS_Balance_AddWarn(message);
}

static void RS_Balance_ReadShop(KeyValues kv)
{
	kv.Rewind();
	if (!kv.JumpToKey("shop"))
	{
		RS_Balance_AddError("shop 섹션이 없습니다. ConVar/기본값을 사용합니다.");
		RS_Balance_ApplyAllFallbacks(true);
		RS_Balance_ResetDiscounts();
		return;
	}

	RS_Balance_ResetDiscounts();
	for (int id = 0; id < RS_BAL_COUNT; id++)
	{
		if (!RS_Balance_Open(kv, g_RSBalKv1[id], g_RSBalKv2[id]))
		{
			RS_Balance_ApplyFallback(id, true);
			continue;
		}
		RS_Balance_TakeInt(kv, id);
		if (g_RSBalDiscountItem[id] >= 0)
			RS_Balance_TakeDiscount(kv, id);
		RS_Balance_Close(kv, g_RSBalKv2[id]);
	}
	kv.GoBack();
}

// skills/직업/스킬/키. 섹션이 통째로 없으면 한 번만 경고하고 코드 기본값을 쓴다.
static void RS_Balance_ReadSkills(KeyValues kv)
{
	kv.Rewind();
	if (!kv.JumpToKey("skills"))
	{
		RS_Balance_AddWarn("skills 섹션이 없습니다. 스킬 계수는 코드 기본값을 사용합니다.");
		for (int id = 0; id < RS_SK_COUNT; id++)
		{
			g_RSSkillValue[id] = g_RSSkillDefault[id];
			g_bRSSkillFromFile[id] = false;
		}
		return;
	}

	for (int id = 0; id < RS_SK_COUNT; id++)
	{
		if (!RS_Balance_Open(kv, g_RSSkillJob[id], g_RSSkillNode[id]))
		{
			g_RSSkillValue[id] = g_RSSkillDefault[id];
			g_bRSSkillFromFile[id] = false;
			g_RSBalFallbackCount++;
			char message[192];
			Format(message, sizeof(message), "%s 키가 없어 코드 기본값 %f 을 사용합니다.", g_RSSkillLog[id], g_RSSkillDefault[id]);
			RS_Balance_AddWarn(message);
			continue;
		}
		RS_Balance_TakeSkill(kv, id);
		RS_Balance_Close(kv, g_RSSkillNode[id]);
	}
	kv.GoBack();
}

static void RS_Balance_TakeSkill(KeyValues kv, int id)
{
	if (kv.GetDataType(g_RSSkillKey[id]) == KvData_None)
	{
		g_RSSkillValue[id] = g_RSSkillDefault[id];
		g_bRSSkillFromFile[id] = false;
		g_RSBalFallbackCount++;
		char message[192];
		Format(message, sizeof(message), "%s 키가 없어 코드 기본값 %f 을 사용합니다.", g_RSSkillLog[id], g_RSSkillDefault[id]);
		RS_Balance_AddWarn(message);
		return;
	}

	char raw[64];
	float parsed;
	kv.GetString(g_RSSkillKey[id], raw, sizeof(raw), "");
	if (!RS_Balance_ParseFloat(raw, parsed))
	{
		char message[192];
		Format(message, sizeof(message), "%s 값이 숫자가 아닙니다 (%s).", g_RSSkillLog[id], raw);
		RS_Balance_AddError(message);
		if (g_bRSBalanceReady)
		{
			g_RSSkillValue[id] = g_RSSkillSnapshot[id];
			g_bRSSkillFromFile[id] = true;
		}
		else
		{
			g_RSSkillValue[id] = g_RSSkillDefault[id];
			g_bRSSkillFromFile[id] = false;
		}
		return;
	}

	g_RSSkillValue[id] = parsed;
	g_bRSSkillFromFile[id] = true;
}

static bool RS_Balance_ParseFloat(const char[] text, float &parsed)
{
	int index = 0;
	while (text[index] == ' ' || text[index] == '\t')
		index++;
	if (text[index] == '\0')
		return false;

	int start = index;
	if (text[index] == '-' || text[index] == '+')
		index++;
	int digits = 0;
	int dots = 0;
	while (text[index] != '\0' && text[index] != ' ' && text[index] != '\t')
	{
		if (text[index] == '.')
			dots++;
		else if (text[index] >= '0' && text[index] <= '9')
			digits++;
		else
			return false;
		index++;
	}
	if (digits <= 0 || dots > 1)
		return false;
	while (text[index] == ' ' || text[index] == '\t')
		index++;
	if (text[index] != '\0')
		return false;

	char token[64];
	int length = index - start;
	if (length <= 0 || length >= sizeof(token))
		return false;
	for (int i = 0; i < length; i++)
		token[i] = text[start + i];
	token[length] = '\0';
	parsed = StringToFloat(token);
	return true;
}

static bool RS_Balance_Open(KeyValues kv, const char[] section, const char[] child)
{
	if (!kv.JumpToKey(section))
		return false;
	if (child[0] != '\0')
	{
		if (!kv.JumpToKey(child))
		{
			kv.GoBack();
			return false;
		}
	}
	return true;
}

static void RS_Balance_Close(KeyValues kv, const char[] child)
{
	if (child[0] != '\0')
		kv.GoBack();
	kv.GoBack();
}

static void RS_Balance_TakeInt(KeyValues kv, int id)
{
	if (kv.GetDataType(g_RSBalKey[id]) == KvData_None)
	{
		RS_Balance_ApplyFallback(id, true);
		return;
	}

	char raw[64];
	int parsed;
	kv.GetString(g_RSBalKey[id], raw, sizeof(raw), "");
	if (!RS_Balance_ParseInt(raw, parsed))
	{
		char message[192];
		Format(message, sizeof(message), "%s 값이 정수가 아닙니다 (%s).", g_RSBalLogName[id], raw);
		RS_Balance_AddError(message);
		if (g_bRSBalanceReady)
		{
			g_RSBalValue[id] = g_RSBalSnapshot[id];
			g_RSBalFromFile[id] = true;
		}
		else
			RS_Balance_ApplyFallback(id, false);
		return;
	}

	g_RSBalValue[id] = parsed;
	g_RSBalFromFile[id] = true;
}

static void RS_Balance_TakeDiscount(KeyValues kv, int id)
{
	int item = g_RSBalDiscountItem[id];
	if (item < 0 || item >= RS_SHOP_ITEM_SLOTS)
		return;

	char key[32];
	strcopy(key, sizeof(key), g_RSBalDiscountKey[id]);
	if (kv.GetDataType(key) == KvData_None)
	{
		g_RSItemDiscount[item] = g_RSItemDiscountDefault[item];
		g_RSBalFallbackCount++;
		char message[192];
		Format(message, sizeof(message), "%s 의 %s 키가 없어 기본 할인 %d 을 사용합니다.", g_RSBalLogName[id], key, g_RSItemDiscountDefault[item]);
		RS_Balance_AddWarn(message);
		return;
	}

	char raw[64];
	int parsed;
	kv.GetString(key, raw, sizeof(raw), "");
	if (!RS_Balance_ParseInt(raw, parsed) || (parsed != 0 && parsed != 1))
	{
		char message[192];
		Format(message, sizeof(message), "%s 의 %s 은 0 또는 1 이어야 합니다 (%s).", g_RSBalLogName[id], key, raw);
		RS_Balance_AddError(message);
		g_RSItemDiscount[item] = g_bRSBalanceReady ? g_RSItemDiscountSnapshot[item] : g_RSItemDiscountDefault[item];
		return;
	}
	g_RSItemDiscount[item] = parsed;
}

// 다음 단계에서 읽을 섹션. 지금은 존재만 확인하고 안의 값은 무시한다.
static void RS_Balance_NoteFuture(KeyValues kv)
{
	kv.Rewind();
	if (kv.JumpToKey("skills"))
		kv.GoBack();
	if (kv.JumpToKey("level"))
		kv.GoBack();
}

static bool RS_Balance_ParseInt(const char[] text, int &parsed)
{
	int index = 0;
	while (text[index] == ' ' || text[index] == '\t')
		index++;
	if (text[index] == '\0')
		return false;

	int sign = 1;
	if (text[index] == '-')
	{
		sign = -1;
		index++;
	}
	else if (text[index] == '+')
	{
		index++;
	}
	if (text[index] < '0' || text[index] > '9')
		return false;

	int value = 0;
	while (text[index] >= '0' && text[index] <= '9')
	{
		value = (value * 10) + (text[index] - '0');
		index++;
	}
	while (text[index] == ' ' || text[index] == '\t')
		index++;
	if (text[index] != '\0')
		return false;

	parsed = value * sign;
	return true;
}

static void RS_Balance_Finish(bool announce, int client)
{
	g_RSBalFromFileCount = 0;
	for (int id = 0; id < RS_BAL_COUNT; id++)
	{
		if (g_RSBalFromFile[id])
			g_RSBalFromFileCount++;
		if (g_bRSBalanceReportChanges && g_RSBalValue[id] != g_RSBalSnapshot[id])
		{
			char message[192];
			Format(message, sizeof(message), "%s %d -> %d", g_RSBalLogName[id], g_RSBalSnapshot[id], g_RSBalValue[id]);
			RS_Balance_AddChange(message);
		}
	}
	for (int item = 0; item < RS_SHOP_ITEM_SLOTS; item++)
	{
		if (!g_bRSBalanceReportChanges || g_RSItemDiscount[item] == g_RSItemDiscountSnapshot[item])
			continue;
		char message[192];
		char name[96];
		RS_Balance_DiscountName(item, name, sizeof(name));
		Format(message, sizeof(message), "%s %d -> %d", name, g_RSItemDiscountSnapshot[item], g_RSItemDiscount[item]);
		RS_Balance_AddChange(message);
	}
	for (int id = 0; id < RS_SK_COUNT; id++)
	{
		if (g_bRSSkillFromFile[id])
			g_RSBalFromFileCount++;
		if (!g_bRSBalanceReportChanges)
			continue;
		float delta = g_RSSkillValue[id] - g_RSSkillSnapshot[id];
		if (delta < 0.0)
			delta = -delta;
		if (delta < 0.0001)
			continue;
		char message[192];
		Format(message, sizeof(message), "%s %f -> %f", g_RSSkillLog[id], g_RSSkillSnapshot[id], g_RSSkillValue[id]);
		RS_Balance_AddChange(message);
	}

	g_bRSBalanceReady = true;
	char summary[192];
	if (!g_bRSBalanceFileFound)
		Format(summary, sizeof(summary), "밸런스 파일이 없어 ConVar 값으로 동작합니다. 오류 %d개.", g_RSBalErrorTotal);
	else if (!g_bRSBalanceReportChanges)
		Format(summary, sizeof(summary), "밸런스 파일을 읽었습니다. 파일값 %d, ConVar 대체 %d, 오류 %d.", g_RSBalFromFileCount, g_RSBalFallbackCount, g_RSBalErrorTotal);
	else
		Format(summary, sizeof(summary), "밸런스를 다시 읽었습니다. 변경 %d, ConVar 대체 %d, 오류 %d.", g_RSBalChangeTotal, g_RSBalFallbackCount, g_RSBalErrorTotal);
	LogMessage("[RS] %s", summary);
	if (!announce)
		return;

	RS_Balance_Tell(client, summary);
	RS_Balance_TellList(client, "변경", g_RSBalChange, g_RSBalChangeCount, g_RSBalChangeTotal);
	RS_Balance_TellList(client, "경고", g_RSBalWarn, g_RSBalWarnCount, g_RSBalWarnTotal);
	RS_Balance_TellList(client, "오류", g_RSBalError, g_RSBalErrorCount, g_RSBalErrorTotal);
}

static void RS_Balance_DiscountName(int item, char[] buffer, int maxlen)
{
	for (int id = 0; id < RS_BAL_COUNT; id++)
	{
		if (g_RSBalDiscountItem[id] != item)
			continue;
		Format(buffer, maxlen, "%s/%s", g_RSBalLogName[id], g_RSBalDiscountKey[id]);
		return;
	}
	Format(buffer, maxlen, "shop.item.%d.discount", item);
}

static void RS_Balance_AddChange(const char[] text)
{
	LogMessage("[RS] 밸런스 변경: %s", text);
	g_RSBalChangeTotal++;
	if (g_RSBalChangeCount >= RS_BAL_NOTE_MAX)
		return;
	strcopy(g_RSBalChange[g_RSBalChangeCount], sizeof(g_RSBalChange[]), text);
	g_RSBalChangeCount++;
}

static void RS_Balance_AddWarn(const char[] text)
{
	LogMessage("[RS] 밸런스 경고: %s", text);
	g_RSBalWarnTotal++;
	if (g_RSBalWarnCount >= RS_BAL_NOTE_MAX)
		return;
	strcopy(g_RSBalWarn[g_RSBalWarnCount], sizeof(g_RSBalWarn[]), text);
	g_RSBalWarnCount++;
}

static void RS_Balance_AddError(const char[] text)
{
	LogMessage("[RS] 밸런스 오류: %s", text);
	g_RSBalErrorTotal++;
	if (g_RSBalErrorCount >= RS_BAL_NOTE_MAX)
		return;
	strcopy(g_RSBalError[g_RSBalErrorCount], sizeof(g_RSBalError[]), text);
	g_RSBalErrorCount++;
}

static void RS_Balance_Tell(int client, const char[] message)
{
	if (client >= 1 && client <= MaxClients && IsClientInGame(client))
	{
		PrintToChat(client, "\x04[RS]\x03 %s", message);
		PrintToConsole(client, "[RS] %s", message);
	}
	else
		PrintToServer("[RS] %s", message);
}

static void RS_Balance_TellList(int client, const char[] label, const char[][] lines, int stored, int total)
{
	if (total <= 0)
		return;
	for (int i = 0; i < stored; i++)
	{
		char message[192];
		Format(message, sizeof(message), "%s: %s", label, lines[i]);
		RS_Balance_Tell(client, message);
	}
	if (total > stored)
	{
		char message[192];
		Format(message, sizeof(message), "%s %d개 중 %d개는 서버 로그에 있습니다.", label, total, total - stored);
		RS_Balance_Tell(client, message);
	}
}

// -----------------------------------------------------------------------------
// 접근자. 상점 가격과 스킬 계수는 여기서만 읽는다.
// -----------------------------------------------------------------------------

// 스킬 계수. 파일, 없으면 코드 기본값. 설명 메뉴와 시전이 같이 쓴다.
stock float RS_Balance_Skill(int id)
{
	if (id < 0 || id >= RS_SK_COUNT)
		return 0.0;
	return g_RSSkillValue[id];
}

// 정수로 쓰는 계수. 0.5는 반올림한다.
stock int RS_Balance_SkillInt(int id)
{
	return RoundToNearest(RS_Balance_Skill(id));
}

// -----------------------------------------------------------------------------
// 상점 가격
// -----------------------------------------------------------------------------

// 표에 들어 있는 정수. 파일, ConVar, 기본값 중 이미 선택된 값이다.
stock int RS_Balance_Get(int id)
{
	if (id < 0 || id >= RS_BAL_COUNT)
		return 0;
	return g_RSBalValue[id];
}

// 실제 레벨업 가격 = base + per_level × 현재 레벨.
stock int RS_Balance_LevelUpPrice(int level)
{
	return RS_Balance_Get(RS_BAL_LVUP_BASE) + (level * RS_Balance_Get(RS_BAL_LVUP_PER));
}

// 실제 탄약 강화 가격 = base × (현재 단계 + stage_step).
// stage 는 올리기 전의 AmmoUP 이다.
stock int RS_Balance_AmmoUpPrice(int stage)
{
	return RS_Balance_Get(RS_BAL_AMMOUP_BASE) * (stage + RS_Balance_Get(RS_BAL_AMMOUP_STEP));
}

// 실제 환생 가격 = base + per_rebirth × 현재 환생 횟수.
// count 는 올리기 전의 횟수다.
stock int RS_Balance_ReincarnationPrice(int count)
{
	return RS_Balance_Get(RS_BAL_REBIRTH_BASE) + (count * RS_Balance_Get(RS_BAL_REBIRTH_PER));
}

// 마이스터 할인. 직업이 맞고 할인 레벨이 1 이상일 때만 뺀다.
// 실제 가격 = Round(정가 - 정가 / 100 × 할인레벨 × percent_per_level). 결과가 음수면 0.
// 할인이 없으면 음수 정가는 0으로 맞춘다. 예전 ConVar 차감과 같다.
stock int RS_Balance_DiscountedPrice(int client, int basePrice)
{
	if (JD[client] == RS_Balance_Get(RS_BAL_DISCOUNT_JOB) && MA1_DCLv[client] > 0)
	{
		float base = float(basePrice);
		float per = float(RS_Balance_Get(RS_BAL_DISCOUNT_PCT));
		float price = base - (((base / 100.0) * float(MA1_DCLv[client])) * per);
		int rounded = RoundToNearest(price);
		if (rounded < 0)
			rounded = 0;
		return rounded;
	}
	if (basePrice < 0)
		return 0;
	return basePrice;
}

// 이 구매 번호에 마이스터 할인을 적용하는가. 파일 discount 가 1일 때 true.
stock bool RS_Balance_ItemUsesDiscount(int item)
{
	if (item < 0 || item >= RS_SHOP_ITEM_SLOTS)
		return false;
	return g_RSItemDiscount[item] != 0;
}

// 확인창에 찍는 할인율. 할인이 없으면 0.
stock int RS_Balance_DiscountPercent(int client, int item)
{
	if (!RS_Balance_ItemUsesDiscount(item))
		return 0;
	if (JD[client] == RS_Balance_Get(RS_BAL_DISCOUNT_JOB) && MA1_DCLv[client] > 0)
		return MA1_DCLv[client] * RS_Balance_Get(RS_BAL_DISCOUNT_PCT);
	return 0;
}

// 스킬 설명에 쓰는 레벨당 할인 퍼센트.
stock int RS_Balance_DiscountPercentPerLevel()
{
	return RS_Balance_Get(RS_BAL_DISCOUNT_PCT);
}

// 고정 상품의 ConVar 핸들을 구매 번호로 바꾼다. 공식 상품은 따로 구분한다.
stock int RS_Balance_ItemFromCvar(Handle:cvar)
{
	if (cvar == INVALID_HANDLE)
		return -1;
	for (int item = 0; item < RS_BAL_ITEM_COUNT; item++)
	{
		if (g_RSBalCvar[item] == cvar)
			return item;
	}
	if (cvar == reincarnationReqpoints)
		return 48;
	if (cvar == Jump_Coins)
		return 49;
	if (cvar == AmmoUP_Coins)
		return 50;
	if (cvar == lvuppoints)
		return 51;
	if (cvar == points_rpg_reaet_all)
		return 52;
	return -1;
}

// 환생에 필요한 최소 레벨.
stock int RS_Balance_ReincarnationRequiredLevel()
{
	return RS_Balance_Get(RS_BAL_REBIRTH_LEVEL);
}

// 점프 강화 최대 단계.
stock int RS_Balance_JumpLimit()
{
	return RS_Balance_Get(RS_BAL_JUMP_LIMIT);
}

// 점프 강화를 살 수 있는 최소 레벨.
stock int RS_Balance_JumpRequiredLevel()
{
	return RS_Balance_Get(RS_BAL_JUMP_LEVEL);
}

// 캐릭터 상점에서 탄약 강화 구매를 뺐다. 최대 단계는 더 이상 상점에서 읽지 않는다.
// 탄약 강화 최대 단계.
stock int RS_Balance_AmmoUpgradeLimit()
{
	return RS_Balance_Get(RS_BAL_AMMOUP_LIMIT);
}

// 캐릭터 상점에서 탄약 강화 구매를 뺐다. 요구 레벨은 더 이상 상점에서 읽지 않는다.
// 탄약 강화를 살 수 있는 최소 레벨.
stock int RS_Balance_AmmoUpgradeRequiredLevel()
{
	return RS_Balance_Get(RS_BAL_AMMOUP_LEVEL);
}

// 전체 재분배를 살 수 있는 최소 레벨.
stock int RS_Balance_ResetRequiredLevel()
{
	return RS_Balance_Get(RS_BAL_RESET_LEVEL);
}

// 탄약 충전 라운드 제한.
stock int RS_Balance_AmmoBuyLimit()
{
	return RS_Balance_Get(RS_BAL_LIMIT_AMMO);
}

// 파이프, 화염병, 담즙, 폭죽 상자의 라운드 제한.
stock int RS_Balance_ThrowableLimit()
{
	return RS_Balance_Get(RS_BAL_LIMIT_THROW);
}

// 환생 코인으로 받는 스킬 포인트.
stock int RS_Balance_RebirthSkillAmount()
{
	return RS_Balance_Get(RS_BAL_RCOIN_SKILL_AMT);
}

// 환생 코인으로 받는 스탯 포인트.
stock int RS_Balance_RebirthStatAmount()
{
	return RS_Balance_Get(RS_BAL_RCOIN_STAT_AMT);
}

// 환생 특전 하나당 환생 코인 가격.
stock int RS_Balance_PerkLearnCost()
{
	return RS_Balance_Get(RS_BAL_PERK_LEARN);
}
