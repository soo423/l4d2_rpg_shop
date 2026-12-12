// ============================================================
// RS_Rpg_Panel.sp - 최적화 버전 (RPG_SHOP_Su_In.sp 기준 정합화)
//
// [이전 최적화 대비 추가 수정 사항]
// RPG_SHOP_Su_In.sp(메인 파일)을 기준으로 대조한 결과, 이 파일은
// 실제로 컴파일되지 않거나 잘못된 값을 표시하는 여러 문제가 있었습니다.
//
//  1) 컴파일 오류(미정의 심볼) 수정
//     - TimeTC1_MA / TimeWA1_BS / TimeAM1_BZ / TimeAM1_IN / TimeMA1_BT /
//       TimeBS1_HS / TimeBS1_H / TimeTC2_MS / TimeTC2_SM / TimeWA2_PHM /
//       TimeBS2_GS  → 메인 파일 어디에도 정의되어 있지 않음.
//       메인 파일이 이미 제공하는 GetSkillCooldownRemaining(endTime)
//       + *CoolTime[client] 전역 배열로 교체.
//     - TC1_MACool[] / WA1_BSCool[] / MA1_BTCool[] / BS1_HSCool[] /
//       BS1_HCool[] / AM1_BZCool[] / AM1_INCool[] / TC2_MACool[] /
//       TC2_SMCool[] / WA2_PHMCool[] / BS2_GSCool[] → 메인 파일에
//       존재하지 않는 이름(메인 파일은 전부 "*CoolTime" 접미사 사용).
//       패널 자체적으로 매번 재계산하지 않고, 메인 파일의 공식을
//       그대로 옮긴 Calc_*() 헬퍼로 대체(공식 이중 관리 제거).
//
//  2) 실제 게임 공식과 다르던 쿨타임 계산식 수정
//     - 탄약 제작(TC1_MA)   : 20+2×Lv (오류) → 200-2×Lv (메인 파일 기준)
//     - 용맹한 기운(WA1_BS)    : 100-1×Lv (오류) → 200-clamp(Lv,1,40), 최소 1초
//     - 피닉스 빔(WA2_PHM) : 쿨타임 60-Lv, 충전 횟수 최대 5회
//     - 제네시스(BS2_GS)    : 미계산(미정의 변수 참조) → 180-1.5×Lv, 최소 1초
//     - 흑월식(AM1_BZ) : 20-0.25×Lv → 100-0.25×Lv, 파이어볼(AM1_IN) : 20-0.25×Lv → 80-0.25×Lv
//     - 홀리심볼(BS1_HS) : 190-3×Lv → 200-2×Lv, 각성탄(MA1_PW) : 30초 → 120초(고정)
//     - 뒷거래(MA1_BT)는 메인 파일에 스킬 시전 로직 자체가 아직
//       "구현되지 않음" 상태라 대조할 기준이 없어 기존 표시값 유지.
//
//  3) 잘못된 플래그 참조 수정
//     - 용맹한 기운 표시 블록이 WA1_BSBL[] 대신 엉뚱하게 TC1_MABL[]
//       (전술가 1차 스킬 플래그)를 참조하던 버그 수정.
//
//  4) 잘못된 지속시간 표시 수정
//     - 용맹한 기운 "지속시간"을 WA1_BSLv[client]로 표시했지만,
//       실제 로직(메인 파일 용맹한 기운 시전부)은 10 + clamp(Lv,1,40)초.
//
// [기존 최적화 유지 사항]
//  - Format()+DrawPanelText() 반복 패턴 → DrawFmt() 헬퍼로 통합
//  - SU_2 / SU_3 간 중복 블록(JD==3,4,6 및 switch(JD2)) → 공용 함수 분리
//  - SU_3가 SU_2Handler를 잘못 호출하던 버그 → SU_3Handler로 수정
//  - 한 번도 안 쓰이던 CreatePanel() 핸들(menu) 제거
//  - SU_1의 JD 8종 분기 중복 → 조건 하나로 축소
//  - Infotext 버퍼 크기 축소(16384 -> 256)
//
// 게임 밸런스 수치(데미지 등, 메인 파일에서 대조 불가능한 값)는
// 원본을 그대로 유지했습니다.
// ============================================================


// ---------------------------------------------------------
// 공통 헬퍼
// ---------------------------------------------------------

// Format() + DrawPanelText() 두 줄을 한 줄로 처리
stock DrawFmt(Handle:panel, const String:fmt[], any:...)
{
	new String:buf[256];
	VFormat(buf, sizeof(buf), fmt, 3);
	DrawPanelText(panel, buf);
}

// 빈 줄 출력
stock DrawBlank(Handle:panel)
{
	DrawPanelText(panel, " ");
}

// 스킬이 준비 상태면 "다음 재사용 대기시간"을, 쿨타임 중이면
// 메인 파일의 GetSkillCooldownRemaining()으로 실제 남은 시간을 출력.
// (메인 파일 공용 쿨타임 시스템과 100% 동일한 값을 사용)
stock DrawCooldownLine(Handle:panel, int client, bool ready, float readyDuration, float &coolEndTime)
{
	if (ready)
		DrawFmt(panel, "재사용 대기시간: %.0f초",
			RS_Rebirth_ModifyCooldown(client, readyDuration));
	else
		DrawFmt(panel, "재사용 대기시간: %.0f초", GetSkillCooldownRemaining(coolEndTime));
}

// ---------------------------------------------------------
// 스킬별 "다음 재사용 대기시간" 계산
// (메인 파일에서 SetSkillCooldown() 호출 시 쓰는 공식과 동일하게 유지)
// ---------------------------------------------------------
stock Float:Calc_TC1_MA(client)
{
	return RS_Calc_TC1_MA_Cooldown(client);
}

stock Float:Calc_WA1_BS(client)
{
	return RS_Calc_WA1_BS_Cooldown(client);
}

stock Float:Calc_AM1_BZ(client)
{
	return RS_Calc_AM1_BZ_Cooldown(client);
}

stock Float:Calc_AM1_IN(client)
{
	return RS_Calc_AM1_IN_Cooldown(client);
}

// 뒷거래(MA1_BT) : 메인 파일에 시전 로직이 아직 구현되지 않아
// 대조 가능한 기준이 없음. 기존 표시 공식을 그대로 유지.
stock Float:Calc_MA1_BT(client)
{
	new Float:c = RS_Balance_Skill(RS_SK_MEISTER_MA1_BT_COOLDOWN_BASE)
		- RS_Balance_Skill(RS_SK_MEISTER_MA1_BT_COOLDOWN_PER_LEVEL) * MA1_BTLv[client];
	return (c < 0.0) ? 0.0 : c;
}

stock Float:Calc_BS1_HS(client)
{
	return RS_Calc_BS1_HS_Cooldown(client);
}

stock Float:Calc_BS1_B(client)
{
	return RS_Calc_BS1_B_Cooldown(client);
}

#define RS_F18_WINDUP_TIME RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_WINDUP)
#define RS_F18_MAX_RANGE RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_MAX_RANGE)
#define RS_F18_GUN_RATIO RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_GUN_RATIO)
#define RS_F18_PULSE_INTERVAL RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_PULSE_INTERVAL)

stock int GetTC2_F18Tiers(int client)
{
	new tiers = 0;
	int tierLevels = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_TIER_LEVELS);
	if (tierLevels < 1)
		tierLevels = 1;
	if (client >= 1 && client <= MaxClients)
		tiers = TC2_F18Lv[client] / tierLevels;
	if (tiers < RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_TIER_MIN))
		tiers = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_TIER_MIN);
	if (tiers > RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_TIER_MAX))
		tiers = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_TIER_MAX);
	return tiers;
}

stock int RS_F18_GetDuration(int client)
{
	return GetTC2_F18Tiers(client) * RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_DURATION_PER_TIER);
}

stock int RS_F18_GetPulses(int client)
{
	int interval = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC2_F18_PULSE_INTERVAL);
	if (interval < 1)
		interval = 1;
	int pulses = RS_F18_GetDuration(client) / interval + 1;
	if (pulses < 1)
		pulses = 1;
	return pulses;
}

stock int RS_F18_GetMissilePulses(int client)
{
	return (RS_F18_GetPulses(client) + 1) / 2;
}

stock int RS_F18_GetGunPulses(int client)
{
	return RS_F18_GetPulses(client) / 2;
}

// 단계 1/2/3 = 160/140/120초. 기총이 대상당 1회인 기준의 실제 쿨타임.
stock float RS_F18_GetCooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_COOLDOWN_BASE)
		- (RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_COOLDOWN_PER_TIER) * float(GetTC2_F18Tiers(client)));
	if (cooldown < RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_COOLDOWN_MIN))
		cooldown = RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_COOLDOWN_MIN);
	return cooldown;
}

stock Float:Calc_TC2_F18(client)
{
	return RS_F18_GetCooldown(client);
}

// 100 + 레벨x4 + 힘x1.5 + 환생x4. 10/20/30 사이 레벨도 피해에 반영된다.
stock float RS_F18_GetDamage(int client)
{
	float level = 0.0;
	float str = 0.0;
	float rebirth = 0.0;
	if (client >= 1 && client <= MaxClients)
	{
		level = float(TC2_F18Lv[client]);
		str = float(Str[client]);
		rebirth = float(reincarnation[client]);
	}
	return RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_BASE)
		+ (level * RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_LEVEL))
		+ (str * RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_STR))
		+ (rebirth * RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_REBIRTH));
}

stock float RS_F18_GetGunDamage(int client)
{
	return RS_F18_GetDamage(client) * RS_F18_GUN_RATIO;
}

stock float RS_F18_GetRadius(int client)
{
	return RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_RADIUS_BASE)
		+ float(GetTC2_F18Tiers(client)) * RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_RADIUS_PER_TIER);
}

stock Float:Calc_TC2_SM(client)
{
	return RSMG_GetCooldown(client);
}

stock Float:Calc_WA2_PHM(client)
{
	return RS_WA2_PHMCooldown(client);
}

stock Float:Calc_BS2_GS(client)
{
	return RS_Calc_BS2_GS_Cooldown(client);
}

stock Float:Calc_AM2_LF(client)
{
	new level = AM2_LFLv[client];
	if (level > 40)
		level = 40;
	else if (level < 0)
		level = 0;

	return AM2_TB_GetCooldown(client);
}

stock Float:Calc_MA2_CB_Damage(client)
{
	new level = MA2_LSWLv[client];
	if (level > RS_MA2_CB_MAX_LEVEL)
		level = RS_MA2_CB_MAX_LEVEL;

	return RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_BASE)
		+ float(level) * RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_LEVEL)
		+ float(Intelligence[client]) * RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_INT)
		+ float(reincarnation[client]) * RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_REBIRTH);
}

stock Float:Calc_BS2_GS_Damage(client)
{
	return RS_Calc_BS2_GS_Damage(client);
}


// ---------------------------------------------------------
// JD[client] == 3 (용맹한 기운) : SU_2 / SU_3 공통
// ---------------------------------------------------------
stock DrawBioShieldSkill(Handle:panel, client)
{
	if (WA1_BSLv[client] <= 0)
		return;

	
	new level = WA1_BSLv[client];
	if (level < 1)  level = 1;
	if (level > 40) level = 40;

	// 실제 지속시간 공식(메인 파일 기준): 10 + clamp(Lv,1,40)
	DrawFmt(panel, " ");
	DrawFmt(panel, "용맹한 기운Lv:%d 지속시간:%.0f초", WA1_BSLv[client], RS_Calc_WA1_BS_Duration(client));
	DrawFmt(panel, "1초 회복량: %d (최대 체력 x %.0f%%) / 피해 감소: %.0f%%",
		RoundToNearest(float(RPG_CalculateMaxHealth(client)) * RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_HEAL_RATIO)),
		RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_HEAL_RATIO) * 100.0,
		RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_DAMAGE_REDUCTION) * 100.0);
	DrawCooldownLine(panel, client, WA1_BSBL[client], Calc_WA1_BS(client), WA1_BSCoolTime[client]);
	DrawFmt(panel, " ");
}

// JD[client] == 4 (아크메이지) : SU_2 / SU_3 공통
stock DrawWizardSkills(Handle:panel, client)
{
	if (AM1_BZLv[client] > 0)
	{
		float level = float(AM1_BZLv[client]);
		float radius = 150.0 + level * 0.5;
		float finalRadius = 300.0 + level * 4.0;
		float damage = 65.0 + level * 8.0
			+ float(Intelligence[client]) * 1.5
			+ float(reincarnation[client]) * 5.0
			+ float(AM2_MALv[client]) * 10.0;
		DrawFmt(panel, "흑월식Lv:%d 일반 반경:%.0f 최종 반경:%.0f 일반 피해:%.1f",
			AM1_BZLv[client], radius, finalRadius, damage);
		DrawFmt(panel, "계수: %.0f + Lv x %.0f + 지능 x %.1f + 환생 x %.0f + 앰플 x %.0f",
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_BASE),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_LEVEL),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_INT),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_REBIRTH),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_AMP));
		DrawFmt(panel, "최종 타격: %.1f / 6타+최종타 최대 합산: %.1f",
			damage * 2.25, damage * 8.25);
		DrawFmt(panel, "쿨타임 계수: MAX(100 - Lv x 0.25)초");
		DrawCooldownLine(panel, client, AM1_BZBL[client], Calc_AM1_BZ(client), AM1_BZCoolTime[client]);
	}

	if (AM1_INLv[client] > 0)
	{
		float damage = 300.0 + float(AM1_INLv[client]) * 10.0
			+ float(Intelligence[client]) * 5.0
			+ float(reincarnation[client]) * 50.0
			+ float(AM2_MALv[client]) * 30.0;
		DrawFmt(panel, "파이어볼Lv:%d 피해:%.1f 폭발 반경:280",
			AM1_INLv[client], damage);
		DrawFmt(panel, "계수: %.0f + Lv x %.0f + 지능 x %.0f + 환생 x %.0f + 앰플 x %.0f",
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_BASE),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_LEVEL),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_INT),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_REBIRTH),
			RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_AMP));
		DrawFmt(panel, "쿨타임 계수: MAX(100 - Lv x 1.5)초");
		DrawCooldownLine(panel, client, AM1_INBL[client], Calc_AM1_IN(client), AM1_INCoolTime[client]);
	}
}

// JD[client] == 6 (마이스터 1차) : SU_2 / SU_3 공통
stock DrawMerchantSkills(Handle:panel, client)
{
	if (MA1_PWLv[client] > 0)
	{
		new ammoLv = GetMerchantAmmoLevel(client);  // 또는 MA1_PWLv[client] (마이스터 1차일 때)
		new tier = GetAmmoEffectTier(ammoLv);
		new Float:mul = GetAmmoDamageMul(tier);

		DrawFmt(panel, "탄약 강화Lv:%d 단계:%d 피해 보너스:+%.1f%%",
			ammoLv, tier, mul * 100.0);
		DrawFmt(panel, "계수: min(%d, floor(Lv/%d)) x %.1f%% (최대 %.0f%%)",
			RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX),
			RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_LEVELS),
			RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_TIER_DAMAGE) * 100.0,
			RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_TIER_DAMAGE) * float(RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX)) * 100.0);
		DrawFmt(panel, "각성탄: Lv.40에서 30초, 조준 피해 %d / 분쇄 %d",
			RS_MA1_FragmentDamage(client), RS_MA1_FragmentExecuteHealth(client));
	}
	if (MA1_PWLv[client] >= 40)
		DrawCooldownLine(panel, client, MA1_PWBL[client], 120.0,
			MA1_PWCoolTime[client]);

	if (MA1_DCLv[client] > 0)
		DrawFmt(panel, "할인Lv.%d: 상점 할인 %d%% (Lv x %d%%, 캐릭터 상점 제외)",
			MA1_DCLv[client],
			MA1_DCLv[client] * RS_Balance_DiscountPercentPerLevel(),
			RS_Balance_DiscountPercentPerLevel());
}

// switch(JD2[client]) 2차 전직 스킬 정보 : SU_2 / SU_3 공통
stock DrawSecondJobSkills(Handle:panel, client)
{
	switch (JD2[client])
	{
		case 1:
		{
			// 전술가 2차
			if (TC2_F18Lv[client] > 0)
			{
				int duration = RS_F18_GetDuration(client);
				int pulses = RS_F18_GetPulses(client);
				int missilePulses = RS_F18_GetMissilePulses(client);
				int gunPulses = RS_F18_GetGunPulses(client);
				float damage = RS_F18_GetDamage(client);
				float gunDamage = RS_F18_GetGunDamage(client);
				float blastRadius = RS_F18_GetRadius(client);
				float focused = (damage * float(missilePulses)) + (gunDamage * float(gunPulses));
				DrawFmt(panel, "F-18Lv:%d 미사일:%.0f 기총:%.0f 반경:%.0f",
					TC2_F18Lv[client], damage, gunDamage, blastRadius);
				DrawFmt(panel, "지속 %d초 / 플레어 %d초 후 발사 / 펄스 %d",
					duration, RoundToNearest(RS_F18_WINDUP_TIME), pulses);
				DrawFmt(panel, "계수: %.0f + 레벨x%.0f + 힘x%.1f + 환생x%.0f",
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_STR),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_REBIRTH));
				DrawFmt(panel, "집중 합산: %.0f (미사일 %d회 + 기총 %d회)",
					focused, missilePulses, gunPulses);
				if (TC2_F18Lv[client] < 10)
					DrawFmt(panel, "Lv.10부터 사용 가능");
				DrawCooldownLine(panel, client, TC2_F18BL[client], Calc_TC2_F18(client), TC2_F18CoolTime[client]);
			}
			if (TC2_SMLv[client] > 0)
			{
				DrawFmt(panel, "DPS: %.0f (최대 450) 한 발: %.1f 체력: %.0f",
					RSMG_GetDps(client), RSMG_GetDamage(client), RSMG_GetHealth(client));
				DrawFmt(panel, "탄약: %d / 설치 %d대 / 초당 15발",
					RSMG_GetAmmo(client), RSMG_GetTurretLimit(client));
				DrawFmt(panel, "DPS 150+(10x30Lv초과)+(0.5x힘), 한 발은 DPS/15");
				DrawFmt(panel, "체력 500+(15x30Lv초과)+지능+(5x환생)");
				DrawFmt(panel, "탄약 180+(5x30Lv초과)+(6x탄약제작)+(2x환생)");
				DrawCooldownLine(panel, client, TC2_SMBL[client], Calc_TC2_SM(client), TC2_SMCoolTime[client]);
			}
		}
		case 4:
		{
			if (AM2_LFLv[client] > 0)
			{
				int level = AM2_LFLv[client];
				if (level > 40)
					level = 40;
				float damage = 50.0 + float(Intelligence[client])
					+ float(AM2_MALv[client]) * 5.0
					+ float(reincarnation[client]) * 5.0
					+ float(level) * 10.0;
				DrawFmt(panel, "썬더 볼트Lv:%d 범위:900 피해/타:%.0f 3회",
					level, damage);
				DrawFmt(panel, "특수 감염자 최대 6명 / 일반 좀비는 범위 내 전부");
				DrawFmt(panel, "ZOOM 준비 후 공격키는 조준 위치, ZOOM 재입력은 자신 주변");
				DrawFmt(panel, "계수: %.0f + 지능 + 앰플x%.0f + 환생x%.0f + 스킬Lv x %.0f",
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_AMP),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_LEVEL));
				DrawFmt(panel, "쿨타임: max(180 - 스킬Lv - 앰플)초");
				DrawCooldownLine(panel, client, AM2_LFBL[client],
					Calc_AM2_LF(client), AM2_LFCoolTime[client]);
			}
			if (AM2_MALv[client] > 0)
				DrawFmt(panel, "매직 앰플Lv:%d: 흑월식/파이어볼 +%d, 썬더 볼트 +%d",
					AM2_MALv[client], AM2_MALv[client] * 10, AM2_MALv[client] * 5);
		}
		case 2:
		{
			int directDamage = RSCS_GetDirectDamage(client);
			int exposeLevel = RS_Expose_GetLevel(client);
			DrawFmt(panel, "쓸만한 저격소총Lv:%d 저격 +%d",
				RS_Focus_GetLevel(client), RS_Focus_GetDamage(client));
			DrawFmt(panel, "계수: 레벨 x %d + 힘 x %.1f + 환생 x %d",
				RS_Balance_SkillInt(RS_SK_RANGER_RG1_PR_DAMAGE_PER_LEVEL),
				RS_Balance_Skill(RS_SK_RANGER_RG1_PR_STR_COEFF),
				RS_Balance_SkillInt(RS_SK_RANGER_RG1_PR_REBIRTH_PER));
			DrawFmt(panel, "차지샷Lv:%d 직격:%d / 범위:%d / 반경:500",
				RG2_CRLv[client], directDamage, 2000);
			DrawFmt(panel, "계수: %d + 힘 x %d + 환생 x %d + max(0,Lv-%d) x %d / Lv.%d 해금",
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_BASE),
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_STR_PER),
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_REBIRTH_PER),
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_LEVEL),
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_PER_LEVEL),
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_REQUIRED_LEVEL));
			DrawFmt(panel, "집중 공격Lv:%d 발동 중 +%d",
				exposeLevel, RS_Expose_GetDamage(client));
			DrawFmt(panel, "특수 감염자 3회 명중 후 6초 / 갱신 없음");
			DrawFmt(panel, "계수: 레벨 x %d + 힘 x 레벨 / %.0f + 환생 x 레벨 / %.0f",
				RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_DAMAGE_PER_LEVEL),
				RS_Balance_Skill(RS_SK_RANGER_RG2_FC_STR_DIVISOR),
				RS_Balance_Skill(RS_SK_RANGER_RG2_FC_REBIRTH_DIVISOR));
			if (exposeLevel >= 15)
			{
				DrawFmt(panel, "윤곽선 대상 차지샷 직격 +%d",
					exposeLevel * 25);
			}
		}
		case 3:
		{
			// 팔라딘
			if (WA2_PHMLv[client] > 0)
			{
				float damage = 50.0 + float(WA2_PHMLv[client] * 5)
					+ float(Str[client] * 2) + float(reincarnation[client] * 7)
					+ float(WA2_DOELv[client] * 10);
				DrawFmt(panel, "피닉스 빔Lv:%d 피해:%.1f (태양의 검 포함) 사거리:1500",
					WA2_PHMLv[client], damage);
				DrawFmt(panel, "계수: %.0f + Lv x %.0f + 힘 x %.0f + 환생 x %.0f + 태양의 검 x %.0f",
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_STR),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_SUN_PER_LEVEL));
				DrawFmt(panel, "충전 횟수: %d/5", RS_WA2_GetCharges(client));
				DrawFmt(panel, "현재 충전분 최대 합산 피해: %.1f",
					damage * float(RS_WA2_GetCharges(client)));
				DrawCooldownLine(panel, client, WA2_PHM[client], Calc_WA2_PHM(client), WA2_PHMCoolTime[client]);
			}
			if (WA2_DOELv[client] > 0)
			{
				DrawFmt(panel, "태양의 검Lv:%d 체력 보너스:%s",
					WA2_DOELv[client], WA2_DOELv[client] >= 10 ? "10%" : "없음");
				DrawFmt(panel, "피닉스 빔 추가 피해: 태양의 검 Lv x 10");
				if (WA2_DOELv[client] >= 20)
				{
					DrawFmt(panel, "눈부신 구원: 최대 체력의 %d%% 회복",
						RoundToNearest(20.0 + float(WA2_DOELv[client] - 20) * 0.75));
					DrawFmt(panel, "회복 지속시간: %.1f초 (맵당 1회)",
						2.5 + float(WA2_DOELv[client] - 20) * 0.125);
				}
			}
		}
		case 5:
		{
			// 소드마스터 2차
			if (SM2_LSLv[client] > 0)
			{
				float lightningDamage = float(SM2_LSLv[client]);
				int chainTargets = RS_SwordMaster_GetMaxTargets(SM2_LSLv[client]) - 1;

				DrawFmt(panel, "번개검Lv:%d 피해:%.0f 연쇄대상:%d",
					SM2_LSLv[client], lightningDamage, chainTargets);
				DrawFmt(panel, "계수: 스킬Lv x %.0f / 연쇄마다 직전 피해 x %.0f%%",
					RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_SWORDMASTER_SM2_LS_CHAIN_FALLOFF) * 100.0);
				float totalDamage = lightningDamage;
				float chainDamage = lightningDamage;
				for (int chain = 0; chain < chainTargets; chain++)
				{
					chainDamage *= 0.60;
					totalDamage += chainDamage;
				}
				DrawFmt(panel, "모든 연쇄 적중 시 일반 대상 합산 피해: %.1f", totalDamage);
				DrawFmt(panel, "연쇄반경:120 / 연쇄 피해: 직전 대상의 60%%");
				DrawFmt(panel, "특수 감염자 피해:75%% / 탱크 피해:50%%");
			}

			if (SM2_PDLv[client] > 0)
			{
				DrawFmt(panel, "소드마스터의 긍지Lv:%d", SM2_PDLv[client]);
				DrawFmt(panel, "근접 피해 +레벨당 1%% / 공격 간격 감소 레벨당 0.003초");
				if (SM2_PDLv[client] >= 30)
				{
					DrawFmt(panel, "Lv.30 각성: 최대 기력 5 / 유효 근접 명중 5회당 1기력");
					DrawFmt(panel, "재생 각성: 5초간 초당 최대 체력x5%% + 지능/20 + 환생x2 회복");
					DrawFmt(panel, "무기 각성: 7초간 명중 추가 피해 1000 + 힘");
					DrawFmt(panel, "치명타 각성: 7초간 공속 +15%% / 치명타 +25%% (최대 55%%) / 기력 4: 번개검 각성 40초");
					if (SM2_LSLv[client] >= 30)
					{
						DrawFmt(panel, "번개검 각성: 근접 판정 %d + 일반 %d / 특수 %d / 탱크 %d",
							RoundToNearest(
								float(RS_SPECIAL_MELEE_DAMAGE_CAP)
								/ RS_PRIDE_LIGHTNING_CAP_DIVISOR
							),
							RS_PRIDE_LIGHTNING_DAMAGE_COMMON,
							RS_PRIDE_LIGHTNING_DAMAGE_SPECIAL,
							RS_PRIDE_LIGHTNING_DAMAGE_TANK);
						DrawFmt(panel, "기력 5 감전: Tank 3회 공격마다 1500 + 힘 + 환생x10 / 세 번째 발동 4배 / 재사용 6.5초");
					}
				}
			}
		}
		case 6:
		{
			if (MA2_LSWLv[client] > 0)
			{
				int level = MA2_LSWLv[client];
				if (level > RS_MA2_CB_MAX_LEVEL)
					level = RS_MA2_CB_MAX_LEVEL;

				float damage = Calc_MA2_CB_Damage(client);
				float cooldown = RS_MA2_CB_COOLDOWN - float(level);
				float remainingCooldown = RS_MA2_CB_GetCooldownRemaining(client);
				if (remainingCooldown > 0.0)
					DrawFmt(panel, "확산탄 재사용 대기시간: %.0f초",
						remainingCooldown);
				else
					DrawFmt(panel, "확산탄 재사용 대기시간: %.0f초",
						RS_Rebirth_ModifyCooldown(client, cooldown));

				int waves = RS_MA2_CB_GetWaves(level);
				int spreadWaves = RS_MA2_CB_HasFinale(level) ? waves - 1 : waves;
				DrawFmt(panel, "확산탄Lv:%d 자탄:%.0f (폭심 %.0f / 가장자리 %.0f)",
					MA2_LSWLv[client], damage,
					damage * RS_MA2_CB_CORE_MULTIPLIER,
					damage * RS_MA2_CB_EDGE_MULTIPLIER);
				DrawFmt(panel, "계수: %.0f + Lv x %.0f + 지능 x %.0f + 환생 x %.0f / 쿨타임: %.0f - Lv",
					RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_INT),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_CB_COOLDOWN_BASE));
				DrawFmt(panel, "%d파동 / 자탄 %d발 / 확산 %.0f→%.0f / 구역 %.0f",
					waves, RS_MA2_CB_GetSubmunitions(level),
					RS_MA2_CB_SPREAD_START,
					RS_MA2_CB_SpreadRadiusForWave(spreadWaves),
					RS_MA2_CB_GetMarkerRadius(level));
				if (RS_MA2_CB_HasHeat(level))
					DrawFmt(panel, "잔열 %.1f초 / %.1f초마다 자탄 피해 %.0f%%",
						RS_MA2_CB_HEAT_LIFE, RS_MA2_CB_HEAT_INTERVAL,
						RS_MA2_CB_HEAT_FRACTION * 100.0);
				if (RS_MA2_CB_HasFinale(level))
					DrawFmt(panel, "마지막 파동: 중심 1발, 반경 %.0f, 배율 %.1f",
						RS_MA2_CB_FINALE_RADIUS, RS_MA2_CB_FINALE_MULTIPLIER);
				DrawFmt(panel, "동일 대상 최대 합산 피해: %.0f",
					RS_MA2_CB_MaxTotalDamage(client, damage));
			}
			if (MA2_HPWLv[client] > 0)
			{
				DrawFmt(panel, "고성능 각성탄Lv:%d 작약:%d 반경:%.0f (0.5초)",
					MA2_HPWLv[client], RS_MA2_ChargeDamage(client), RS_MA2_ChargeRadius(client));
				DrawFmt(panel, "계수: %d + Lv x %d + 지능 / 반경: %.0f + Lv (최대 %.0f)",
					RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_BASE),
					RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_BASE),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_MAX));
				DrawFmt(panel, "Lv.15 미만 소이탄, Lv.15 이상 폭발탄을 시전 시 1회 장전");
			}
		}
		case 7:
		{
			if (BS1_HLv[client] > 0)
			{
				int level = BS1_HLv[client];
				if (level > 30)
					level = 30;
				if (BS2_MALv[client] >= 30)
					DrawFmt(panel, "축복Lv:%d 범위:800 즉시 %d%% + 5초간 최대 체력 50%% 회복",
						BS1_HLv[client], level);
				else
					DrawFmt(panel, "축복Lv:%d 범위:800 즉시 %d%% + 2초간 최대 체력 25%% 회복",
					BS1_HLv[client], level);
				DrawFmt(panel, "재사용 대기시간: MAX(200 - 축복Lv - 앰플Lv - 환생 10회당 2)초");
				DrawCooldownLine(panel, client, BS1_BBL[client],
					Calc_BS1_B(client), BS1_BCoolTime[client]);
			}
			if (BS1_HSLv[client] > 0)
			{
				int bonus = BS1_HSLv[client] * 4 + BS2_MALv[client];
				if (bonus > 150)
					bonus = 150;
				DrawFmt(panel, "홀리심볼Lv:%d 경험치 보너스:%d%% (Lv x 4%% + 앰플, 최대 150%%)",
					BS1_HSLv[client], bonus);
				DrawFmt(panel, "지속:%d초 (30 + Lv) / 쿨타임:%.0f초 (200 - Lv x 2)",
					30 + BS1_HSLv[client],
					RS_Rebirth_ModifyCooldown(client, Calc_BS1_HS(client)));
			}
			if (BS2_GSLv[client] > 0)
			{
				float damage = Calc_BS2_GS_Damage(client);
				DrawFmt(panel, "제네시스Lv:%d 광선당 피해:%.1f",
					BS2_GSLv[client], damage);
				DrawFmt(panel, "계수: (Lv x %.0f + 앰플 x %.0f + 환생 x %.0f) x (1 + 지능/%.0f x %.0f%%)",
					RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_AMP),
					RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_INT_STEP),
					RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_INT_PERCENT) * 100.0);
				DrawFmt(panel, "최대 7광선 적중 합산 피해: %.1f / 반경:%.0f",
					damage * 7.0, 200.0 + 30.0 * float(BS2_GSLv[client]));
				DrawCooldownLine(panel, client, BS2_GSBL[client],
					Calc_BS2_GS(client), BS2_GSCoolTime[client]);
			}
			if (BS2_MALv[client] > 0)
			{
				DrawFmt(panel, "매직 앰플Lv:%d 제네시스 광선당 피해 +%d",
					BS2_MALv[client], BS2_MALv[client] * 10);
				DrawFmt(panel, "축복: 범위 내 아군 즉시 회복 및 2초간 지속 회복");
			}
		}
	}
}


// ---------------------------------------------------------
// RPG 사용자 정보
// ---------------------------------------------------------
public RPG_Info_SU_1(client)
{
	if (!rpgson)
		return;

	new String:Infotext[256];
	new String:jobName[32];
	new Handle:InfoPanel = CreatePanel();

	SelectJobname(client, jobName, sizeof(jobName));
	Format(Infotext, sizeof(Infotext),
		"캐릭터 정보\n-----------------ǂ\n%s |  Lv.%d  |  환생: %d\nEXP:%d/%d",
		jobName, Lv[client], reincarnation[client], EXP[client], LvUpExp[Lv[client]]);
	SetPanelTitle(InfoPanel, Infotext);

	if (JD2[client])
	{
		new String:jobName2[32];
		SelectJobname2(client, jobName2, sizeof(jobName2));
		Format(Infotext, sizeof(Infotext),
			"캐릭터 정보\n-----------------ǂ\n%s |  Lv.%d  |  환생: %d\nEXP:%d/%d",
			jobName2, Lv[client], reincarnation[client], EXP[client], LvUpExp[Lv[client]]);
		SetPanelTitle(InfoPanel, Infotext);
	}

	DrawBlank(InfoPanel);
	DrawFmt(InfoPanel, "힘: %d [공격력 보너스 %.1f%%]",
		Str[client], float(Str[client]) * 0.5);
	DrawBlank(InfoPanel);
	DrawFmt(InfoPanel, "민첩: %d [이동 속도 %.2f%%]", Agi[client], (Agi[client] * 0.001) * 50);
	DrawBlank(InfoPanel);
	DrawFmt(InfoPanel, "레벨/환생 추가 체력: +%d", RPG_CalculateMaxHealth(client) - 100);
	DrawBlank(InfoPanel);
	DrawFmt(InfoPanel, "인내: %d [피해 저항 %.2f%%]", Endurance[client], Endurance[client] * 0.15);

	// JD == 1 (전술가 1차)만 "공격력" 계수로 표기하고, 그 외 모든 직업은
	// 동일하게 "주문력" 계수로 표기한다.
	DrawBlank(InfoPanel);
	if (JD[client] == 1)
		DrawFmt(InfoPanel, "지능: %d [공격력 %.1f%%]",
			Intelligence[client], float(Intelligence[client]) * 0.5);
	else
		DrawFmt(InfoPanel, "지능: %d [주문력 %.1f%%]",
			Intelligence[client], float(Intelligence[client]) * 0.5);
	DrawBlank(InfoPanel);

	Format(Infotext, sizeof(Infotext), "뒤로");
	DrawPanelItem(InfoPanel, Infotext);

	SendPanelToClient(InfoPanel, client, RPG_Info_SU_1Handler, MENU_TIME_FOREVER);
	CloseHandle(InfoPanel);
}


// ---------------------------------------------------------
// 스킬 계수 정보
// ---------------------------------------------------------
public RPG_Info_SU_2(client)
{
	if (!rpgson)
		return;

	RS_SkillCalculation_Show(client);
}


// ---------------------------------------------------------
// 패널 핸들러
// ---------------------------------------------------------
public RPG_Info_SU_1Handler(Handle:menu, MenuAction:action, client, param2)
{
	if (action == MenuAction_Select && param2 == 1)
		FakeClientCommand(client, "rpg");
}

public RPG_Info_SU_2Handler(Handle:menu, MenuAction:action, client, param2)
{
	if (action == MenuAction_Select && param2 == 1)
		FakeClientCommand(client, "rpg");
}