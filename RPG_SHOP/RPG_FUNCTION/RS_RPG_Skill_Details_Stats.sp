#if defined _RS_RPG_SKILL_DETAILS_STATS_INCLUDED
	#endinput
#endif
#define _RS_RPG_SKILL_DETAILS_STATS_INCLUDED

// ============================================================
// RS_RPG_Skill_Details_Stats.sp
//
// 스킬 메뉴(RS_RPG_Skill_Details.sp) 설명 아래에 "현재 피해"와
// "최종 재사용 대기시간"을 보여 준다.
//
// - 아래 RS_Calc_* 함수는 실제 스킬 코드도 그대로 호출하는 공용 공식이다.
//   (메인 파일, RS_Satellite_Canon.sp, RS_blessing.sp, RS_WA2_Skills.inc)
//   메뉴와 실제 시전이 같은 함수를 쓰므로 값이 어긋나지 않는다.
// - 이미 공용 함수가 있던 스킬(F-18, 감시 포탑, 썬더 볼트, 확산탄,
//   차지샷, 각성탄, 고성능 각성탄, 번개검, 피닉스 빔 쿨타임 등)은
//   그 함수를 그대로 호출한다.
// - 재사용 대기시간은 실제 코드와 같이 RS_Rebirth_ModifyCooldown()을
//   거친 값(시간 가속 -20%, 디버그 쿨타임 0 포함)을 보여 준다.
// - 이 파일은 모든 #define 뒤에 오도록 메인 파일 맨 끝에서 include 한다.
// ============================================================

// ---------------------------------------------------------
// 공용 공식 (실제 스킬 코드와 메뉴가 함께 사용)
// ---------------------------------------------------------

// 탄약 제작: 4 x 레벨
stock int RS_Calc_TC1_MA_Ammo(int client)
{
	return RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_MA_AMMO_PER_LEVEL) * TC1_MALv[client];
}

// 탄약 제작: 200 - 2 x 레벨 (최소 0초)
stock float RS_Calc_TC1_MA_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_TACTICIAN_TC1_MA_COOLDOWN_BASE)
		- (RS_Balance_Skill(RS_SK_TACTICIAN_TC1_MA_COOLDOWN_PER_LEVEL) * float(TC1_MALv[client]));
	if (cooldown < RS_Balance_Skill(RS_SK_TACTICIAN_TC1_MA_COOLDOWN_MIN))
		cooldown = RS_Balance_Skill(RS_SK_TACTICIAN_TC1_MA_COOLDOWN_MIN);
	return cooldown;
}

stock int RS_Calc_WA1_BS_Level(int client)
{
	int level = WA1_BSLv[client];
	if (level < RS_Balance_SkillInt(RS_SK_PALADIN_WA1_BS_LEVEL_MIN))
		level = RS_Balance_SkillInt(RS_SK_PALADIN_WA1_BS_LEVEL_MIN);
	if (level > RS_Balance_SkillInt(RS_SK_PALADIN_WA1_BS_LEVEL_MAX))
		level = RS_Balance_SkillInt(RS_SK_PALADIN_WA1_BS_LEVEL_MAX);
	return level;
}

// 용맹한 기운: duration_base + clamp(레벨)초
stock float RS_Calc_WA1_BS_Duration(int client)
{
	return RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_DURATION_BASE) + float(RS_Calc_WA1_BS_Level(client));
}

// 용맹한 기운: 200 - clamp(레벨, 1, 40) (최소 1초)
stock float RS_Calc_WA1_BS_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_COOLDOWN_BASE) - float(RS_Calc_WA1_BS_Level(client));
	if (cooldown < RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_COOLDOWN_MIN))
		cooldown = RS_Balance_Skill(RS_SK_PALADIN_WA1_BS_COOLDOWN_MIN);
	return cooldown;
}

// 흑월식: 100 - 0.25 x 레벨 (최소 0초)
stock float RS_Calc_AM1_BZ_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_COOLDOWN_BASE)
		- RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_COOLDOWN_PER_LEVEL) * float(AM1_BZLv[client]);
	if (cooldown < 0.0)
		cooldown = 0.0;
	return cooldown;
}

// 흑월식 1회 타격: 65 + 레벨 x 8 + 지능 x 1.5 + 환생 x 5 + 앰플 x 10
// 마지막(7번째) 타격은 x 2.25
stock float RS_Calc_AM1_BZ_Damage(int client, bool finalStrike)
{
	float level = float(AM1_BZLv[client]);
	float damage = RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_BASE)
		+ (level * RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_LEVEL))
		+ (float(Intelligence[client]) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_INT))
		+ (float(reincarnation[client]) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_REBIRTH))
		+ (float(AM2_MALv[client]) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_PER_AMP));

	if (finalStrike)
		damage *= RS_DARK_ECLIPSE_FINAL_MULTIPLIER;
	return damage;
}

// 파이어볼: 100 - 1.5 x 레벨 (최소 0초)
stock float RS_Calc_AM1_IN_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_COOLDOWN_BASE)
		- (RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_COOLDOWN_PER_LEVEL) * float(AM1_INLv[client]));
	if (cooldown < 0.0)
		cooldown = 0.0;
	return cooldown;
}

// 파이어볼: 300 + 레벨 x 10 + 지능 x 5 + 환생 x 50 + 앰플 x 30
stock float RS_Calc_AM1_IN_Damage(int client)
{
	return RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_BASE)
		+ (RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_LEVEL) * float(AM1_INLv[client]))
		+ (RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_INT) * float(Intelligence[client]))
		+ (RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_REBIRTH) * float(reincarnation[client]))
		+ (RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_AMP) * float(AM2_MALv[client]));
}

// 각성탄: 지속 30초, 재사용 대기시간 120초(고정)
stock float RS_Calc_MA1_PW_Duration()
{
	return RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_DURATION);
}

stock float RS_Calc_MA1_PW_Cooldown()
{
	return RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_COOLDOWN);
}

// 홀리심볼: 지속 30 + 레벨초
stock float RS_Calc_BS1_HS_Duration(int client)
{
	return RS_Balance_Skill(RS_SK_BISHOP_BS1_HS_DURATION_BASE)
		+ RS_Balance_Skill(RS_SK_BISHOP_BS1_HS_DURATION_PER_LEVEL) * float(BS1_HSLv[client]);
}

// 홀리심볼: 200 - 2 x 레벨 (최소 0초)
stock float RS_Calc_BS1_HS_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_BISHOP_BS1_HS_COOLDOWN_BASE)
		- RS_Balance_Skill(RS_SK_BISHOP_BS1_HS_COOLDOWN_PER_LEVEL) * float(BS1_HSLv[client]);
	if (cooldown < 0.0)
		cooldown = 0.0;
	return cooldown;
}

stock int RS_Calc_BS1_B_Level(int client)
{
	int level = BS1_HLv[client];
	if (level > RS_BLESSING_MAX_LEVEL)
		level = RS_BLESSING_MAX_LEVEL;
	return level;
}

// 축복: 200 - 축복Lv - 앰플Lv - (환생 10회당 2초) (최소 1초)
stock float RS_Calc_BS1_B_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_BISHOP_BS1_B_COOLDOWN_BASE)
		- float(RS_Calc_BS1_B_Level(client))
		- float(BS2_MALv[client])
		- float(reincarnation[client] / 10 * RS_Balance_SkillInt(RS_SK_BISHOP_BS1_B_REBIRTH_PER_TEN));
	if (cooldown < RS_Balance_Skill(RS_SK_BISHOP_BS1_B_COOLDOWN_MIN))
		cooldown = RS_Balance_Skill(RS_SK_BISHOP_BS1_B_COOLDOWN_MIN);
	return cooldown;
}

// 제네시스: 180 - 1.5 x 레벨 (최소 1초)
stock float RS_Calc_BS2_GS_Cooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_COOLDOWN_BASE)
		- (RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_COOLDOWN_PER_LEVEL) * float(BS2_GSLv[client]));
	if (cooldown < RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_COOLDOWN_MIN))
		cooldown = RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_COOLDOWN_MIN);
	return cooldown;
}

// 제네시스 광선 1발: (레벨 x 25 + 앰플 x 10 + 환생 x 10) x (1 + 지능/5 x 1%)
stock float RS_Calc_BS2_GS_Damage(int client)
{
	float damage = (RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_LEVEL) * float(BS2_GSLv[client]))
		+ (RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_AMP) * float(BS2_MALv[client]))
		+ (float(reincarnation[client]) * RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_DAMAGE_PER_REBIRTH));

	float intelligenceMultiplier = 1.0 + (float(Intelligence[client]) / RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_INT_STEP)) * RS_Balance_Skill(RS_SK_BISHOP_BS2_GS_INT_PERCENT);
	damage *= intelligenceMultiplier;
	return damage;
}

// 피닉스 빔: 50 + 레벨 x 5 + 힘 x 2 + 환생 x 7 + 태양의 검 x 10 (레벨은 최대 40)
stock float RS_Calc_WA2_PHM_Damage(int client)
{
	int skillLevel = WA2_PHMLv[client];
	if (skillLevel > WA2_PHM_MAX_LEVEL)
		skillLevel = WA2_PHM_MAX_LEVEL;
	int doeLevel = WA2_DOELv[client];
	if (doeLevel > WA2_PHM_MAX_LEVEL)
		doeLevel = WA2_PHM_MAX_LEVEL;

	return RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_BASE)
		+ float(skillLevel) * RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_LEVEL)
		+ float(Str[client]) * RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_STR)
		+ float(reincarnation[client]) * RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_REBIRTH)
		+ float(doeLevel) * RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_SUN_PER_LEVEL);
}

// ---------------------------------------------------------
// 메뉴 표시용 헬퍼
// ---------------------------------------------------------

// 환생 특성 '전투 분석'(환생 50회 이상): 공격자가 본인으로 기록되는
// 비근접 피해는 특수 감염자에게 x1.05 (RS_Difficulty_OnTakeDamage).
stock bool RS_SD_HasCombatAnalysis(int client)
{
	return reincarnation[client] >= RS_REBIRTH_COMBAT_MIN_REBIRTH
		&& RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_COMBAT_ANALYSIS);
}

stock void RS_SD_FormatSeconds(char[] buffer, int maxlen, float seconds)
{
	if (seconds < 0.0)
		seconds = 0.0;

	int whole = RoundToFloor(seconds);
	if (seconds < 1.0 && seconds > 0.0)
		FormatEx(buffer, maxlen, "%.2f초", seconds);
	else if (seconds - float(whole) < 0.05)
		FormatEx(buffer, maxlen, "%d초", whole);
	else
		FormatEx(buffer, maxlen, "%.1f초", seconds);
}

stock void RS_SD_FormatDamage(char[] buffer, int maxlen, float damage)
{
	int whole = RoundToFloor(damage);
	if (damage - float(whole) < 0.05)
		FormatEx(buffer, maxlen, "%d", whole);
	else
		FormatEx(buffer, maxlen, "%.1f", damage);
}

int g_iRS_SD_LineCount;

// 라디오 메뉴는 제목+본문 합계 512바이트까지만 보인다(넘치면 잘림).
// 아래쪽 "필요 스킬 포인트" 줄, 구분선, 레벨 업/뒤로/닫기 항목이 잘리지 않도록
// 그만큼(최대 약 131바이트)을 남겨 두고, 공간이 부족하면 뒤쪽 줄부터 생략한다.
#define RS_SD_FOOTER_RESERVE 140

// 첫 줄 앞에만 빈 줄을 넣어 설명과 현재 수치를 구분한다.
stock void RS_SD_Line(Handle panel, const char[] format, any ...)
{
	char line[256];
	VFormat(line, sizeof(line), format, 3);

	int needed = strlen(line) + 1 + ((g_iRS_SD_LineCount == 0) ? 2 : 0);
	int remaining = GetPanelTextRemaining(panel);
	if (remaining >= 0 && remaining - needed < RS_SD_FOOTER_RESERVE)
		return;

	if (g_iRS_SD_LineCount == 0)
		DrawPanelText(panel, " ");
	g_iRS_SD_LineCount++;
	DrawPanelText(panel, line);
}

// 실제 코드와 같은 RS_Rebirth_ModifyCooldown() 결과를 한 줄로 표시한다.
// 시간 가속(-20%)/디버그(0초) 표시와 지금 남은 시간도 같은 줄에 붙인다.
stock void RS_SD_DrawCooldown(Handle panel, int client, const char[] label, float baseCooldown, float remaining)
{
	char finalText[32], suffix[64], remainingText[32];
	float finalCooldown = RS_Rebirth_ModifyCooldown(client, baseCooldown);
	RS_SD_FormatSeconds(finalText, sizeof(finalText), finalCooldown);

	suffix[0] = '\0';
	if (g_bRS_DebugNoCooldown)
		strcopy(suffix, sizeof(suffix), " (디버그)");
	else if (baseCooldown > 0.0 && RS_Rebirth_HasPerk(client, RS_REBIRTH_PERK_TIME_ACCELERATION))
		strcopy(suffix, sizeof(suffix), " (가속 -20%)");

	if (remaining > 0.0)
	{
		RS_SD_FormatSeconds(remainingText, sizeof(remainingText), remaining);
		RS_SD_Line(panel, "%s: %s%s / 남은 %s", label, finalText, suffix, remainingText);
	}
	else
	{
		RS_SD_Line(panel, "%s: %s%s", label, finalText, suffix);
	}
}

stock void RS_SD_DrawCombatAnalysis(Handle panel, int client, float damage)
{
	if (!RS_SD_HasCombatAnalysis(client))
		return;

	char text[32];
	RS_SD_FormatDamage(text, sizeof(text), damage * 1.05);
	RS_SD_Line(panel, "전투 분석: 특수 감염자 %s (x1.05)", text);
}

// ---------------------------------------------------------
// 스킬별 현재 수치 (중요한 줄부터: 피해 → 재사용 대기시간 → 부가 정보)
// ---------------------------------------------------------
stock void RS_RPG_SkillDetails_DrawStats(Handle panel, int client, int menuId, int selection)
{
	if (client < 1 || client > MaxClients)
		return;

	char a[32], b[32], c[32];
	g_iRS_SD_LineCount = 0;

	switch (menuId)
	{
		case RS_RPG_SKILL_DETAILS_TC1:
		{
			if (selection == 1)
			{
				RS_SD_Line(panel, "현재 제작량: %d발", RS_Calc_TC1_MA_Ammo(client));
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_TC1_MA_Cooldown(client), GetSkillCooldownRemaining(TC1_MACoolTime[client]));
				if (RS_Tactician_CanCraftSpecialAmmo(client))
				{
					RS_SD_Line(panel, "특수탄 제작: %d발", RS_SpecialAmmo_Count(client));
					RS_SD_DrawCooldown(panel, client, "특수탄 대기시간",
						RS_SPECIAL_AMMO_COOLDOWN, GetSkillCooldownRemaining(TC1_SACoolTime[client]));
				}
			}
			else if (selection == 2)
			{
				RS_SD_Line(panel, "현재 추가 피해: 명중당 +%d", RS_TacticalMagnum_GetDamage(client));
			}
		}
		case RS_RPG_SKILL_DETAILS_RG1:
		{
			if (selection == 1)
				RS_SD_Line(panel, "현재 추가 피해: 명중당 +%d", RS_Focus_GetDamage(client));
		}
		case RS_RPG_SKILL_DETAILS_WA1:
		{
			if (selection == 1)
			{
				int maxHealth = (IsClientInGame(client) && HasEntProp(client, Prop_Data, "m_iMaxHealth"))
					? GetEntProp(client, Prop_Data, "m_iMaxHealth") : 0;
				RS_SD_FormatSeconds(a, sizeof(a), RS_Calc_WA1_BS_Duration(client));
				RS_SD_Line(panel, "현재 효과: %s간 1초마다 %d 회복", a,
					RoundToNearest(float(maxHealth) * 0.1));
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_WA1_BS_Cooldown(client), GetSkillCooldownRemaining(WA1_BSCoolTime[client]));
			}
			else if (selection == 2)
			{
				if (WA1_FALv[client] >= 30)
					RS_SD_Line(panel, "현재 피해: 2초마다 35");
				else
					RS_SD_Line(panel, "현재 피해: 없음 (레벨 30부터)");
			}
		}
		case RS_RPG_SKILL_DETAILS_AM1:
		{
			if (selection == 1)
			{
				float normal = RS_Calc_AM1_BZ_Damage(client, false);
				float finalHit = RS_Calc_AM1_BZ_Damage(client, true);
				RS_SD_FormatDamage(a, sizeof(a), normal);
				RS_SD_FormatDamage(b, sizeof(b), finalHit);
				RS_SD_Line(panel, "현재 피해: 1~6타 %s / 7타 %s", a, b);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_AM1_BZ_Cooldown(client), GetSkillCooldownRemaining(AM1_BZCoolTime[client]));
				RS_SD_FormatDamage(c, sizeof(c), normal * 6.0 + finalHit);
				RS_SD_Line(panel, "같은 대상 최대 합산: %s", c);
			}
			else if (selection == 2)
			{
				RS_SD_FormatDamage(a, sizeof(a), RS_Calc_AM1_IN_Damage(client));
				RS_SD_Line(panel, "현재 피해: %s", a);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_AM1_IN_Cooldown(client), GetSkillCooldownRemaining(AM1_INCoolTime[client]));
			}
		}
		case RS_RPG_SKILL_DETAILS_MA1:
		{
			if (selection == 2)
			{
				int tier = GetAmmoEffectTier(GetMerchantAmmoLevel(client));
				RS_SD_Line(panel, "현재 탄약 피해: +%.1f%%", GetAmmoDamageMul(tier) * 100.0);
				if (MA1_PWLv[client] >= 40)
				{
					RS_SD_DrawCooldown(panel, client, "각성탄 대기시간",
						RS_Calc_MA1_PW_Cooldown(), GetSkillCooldownRemaining(MA1_PWCoolTime[client]));
					RS_SD_Line(panel, "각성탄 조준 피해: %d", RS_MA1_FragmentDamage(client));
				}
				else
				{
					RS_SD_FormatSeconds(a, sizeof(a), RS_Rebirth_ModifyCooldown(client, RS_Calc_MA1_PW_Cooldown()));
					RS_SD_Line(panel, "각성탄: Lv.40부터 / 대기 %s", a);
				}
			}
		}
		case RS_RPG_SKILL_DETAILS_BS1:
		{
			if (selection == 1)
			{
				int hsLevel = BS1_HSLv[client];
				if (hsLevel < 0) hsLevel = 0;
				if (hsLevel > 30) hsLevel = 30;
				int ampLevel = BS2_MALv[client];
				if (ampLevel < 0) ampLevel = 0;
				if (ampLevel > 30) ampLevel = 30;
				RS_SD_FormatSeconds(a, sizeof(a), RS_Calc_BS1_HS_Duration(client));
				RS_SD_Line(panel, "현재 효과: 경험치 +%d%% / %s", (hsLevel * 4) + ampLevel, a);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_BS1_HS_Cooldown(client), GetSkillCooldownRemaining(BS1_HSCoolTime[client]));
			}
			else if (selection == 2)
			{
				int level = RS_Calc_BS1_B_Level(client);
				bool maxAmplification = BS2_MALv[client] >= RS_BLESSING_MAX_AMPLIFICATION;
				float healDuration = maxAmplification ? RS_BLESSING_MAX_HEAL_DURATION : RS_BLESSING_HEAL_DURATION;
				int overTimePercent = maxAmplification ? RS_BLESSING_MAX_OVER_TIME_PERCENT : RS_BLESSING_OVER_TIME_PERCENT;
				int maxHealth = IsClientInGame(client) ? RPG_CalculateMaxHealth(client) : 0;
				int instantHeal = RoundToNearest(float(maxHealth) * float(level) / 100.0);
				if (instantHeal < 1)
					instantHeal = 1;
				int overTimeHeal = RoundToNearest(float(maxHealth) * float(overTimePercent) / 100.0);
				if (overTimeHeal < 1)
					overTimeHeal = 1;
				RS_SD_FormatSeconds(a, sizeof(a), healDuration);
				RS_SD_Line(panel, "현재 회복: 즉시 %d%% + %s간 %d%%", level, a, overTimePercent);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_BS1_B_Cooldown(client), GetSkillCooldownRemaining(BS1_BCoolTime[client]));
				RS_SD_Line(panel, "내 체력 기준: %d + %d", instantHeal, overTimeHeal);
			}
		}
		case RS_RPG_SKILL_DETAILS_TC2:
		{
			if (selection == 1)
			{
				float missile = RS_F18_GetDamage(client);
				RS_SD_FormatDamage(a, sizeof(a), missile);
				RS_SD_FormatDamage(b, sizeof(b), RS_F18_GetGunDamage(client));
				RS_SD_Line(panel, "현재 피해: 미사일 %s / 기총 %s", a, b);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_F18_GetCooldown(client), GetSkillCooldownRemaining(TC2_F18CoolTime[client]));
				RS_SD_Line(panel, "미사일 반경 %.0f (멀수록 감소)", RS_F18_GetRadius(client));
				RS_SD_DrawCombatAnalysis(panel, client, missile);
			}
			else if (selection == 2)
			{
				float shot = RSMG_GetDamage(client);
				RS_SD_FormatDamage(a, sizeof(a), shot);
				RS_SD_FormatDamage(b, sizeof(b), RSMG_GetDps(client));
				RS_SD_Line(panel, "현재 피해: 한 발 %s (DPS %s)", a, b);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RSMG_GetCooldown(client), GetSkillCooldownRemaining(TC2_SMCoolTime[client]));
				RS_SD_DrawCombatAnalysis(panel, client, shot);
			}
		}
		case RS_RPG_SKILL_DETAILS_RG2:
		{
			if (selection == 1)
			{
				int direct = RSCS_GetDirectDamage(client);
				RS_SD_Line(panel, "현재 피해: 직격 %d / 범위 %d", direct, RG2_CHARGESHOT_AOE_DAMAGE);
				RS_SD_FormatSeconds(a, sizeof(a), RG2_CHARGESHOT_CHARGE_TIME);
				RS_SD_Line(panel, "재사용 대기시간: 없음 (충전 %s)", a);
				int exposeLevel = RS_Expose_GetLevel(client);
				if (exposeLevel >= RS_RANGER_EXPOSE_MARK_LEVEL)
					RS_SD_Line(panel, "윤곽선 대상 직격: %d",
						direct + exposeLevel * RS_RANGER_EXPOSE_CHARGE_PER_LEVEL);
				RS_SD_DrawCombatAnalysis(panel, client, float(direct));
			}
			else if (selection == 2)
			{
				RS_SD_Line(panel, "현재 추가 피해: 명중당 +%d", RS_Expose_GetDamage(client));
			}
		}
		case RS_RPG_SKILL_DETAILS_WA2:
		{
			if (selection == 1)
			{
				RS_SD_FormatDamage(a, sizeof(a), RS_Calc_WA2_PHM_Damage(client));
				RS_SD_Line(panel, "현재 피해: %s (충전 %d/%d)", a,
					RS_WA2_GetCharges(client), WA2_PHM_MAX_CHARGES);
				RS_SD_DrawCooldown(panel, client, "1회 재충전",
					RS_WA2_PHMCooldown(client), GetSkillCooldownRemaining(WA2_PHMCoolTime[client]));
			}
			else if (selection == 2)
			{
				int doeLevel = WA2_DOELv[client];
				if (doeLevel > WA2_PHM_MAX_LEVEL)
					doeLevel = WA2_PHM_MAX_LEVEL;
				RS_SD_Line(panel, "피닉스 빔 피해 +%d", doeLevel * 10);
			}
		}
		case RS_RPG_SKILL_DETAILS_AM2:
		{
			if (selection == 1)
			{
				float damage = AM2_TB_GetDamage(client);
				RS_SD_FormatDamage(a, sizeof(a), damage);
				RS_SD_FormatDamage(b, sizeof(b), damage * float(RS_AM2_TB_HIT_COUNT));
				RS_SD_Line(panel, "현재 피해: %s x %d회 (합산 %s)", a, RS_AM2_TB_HIT_COUNT, b);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					AM2_TB_GetCooldown(client), GetSkillCooldownRemaining(AM2_LFCoolTime[client]));
				RS_SD_DrawCombatAnalysis(panel, client, damage);
			}
			else if (selection == 2)
			{
				int amp = AM2_MALv[client];
				RS_SD_Line(panel, "흑월식 +%d / 파이어볼 +%d", amp * 10, amp * 30);
				RS_SD_Line(panel, "썬더 볼트 +%d / 대기 -%d초", amp * 5, amp);
			}
		}
		case RS_RPG_SKILL_DETAILS_SM2:
		{
			if (selection == 1)
			{
				int level = SM2_LSLv[client];
				if (level > RS_SM2_LS_MAX_LEVEL)
					level = RS_SM2_LS_MAX_LEVEL;
				int chains = RS_SwordMaster_GetMaxTargets(level) - 1;
				if (chains < 0)
					chains = 0;
				RS_SD_FormatDamage(a, sizeof(a), RS_SwordMaster_GetBaseDamage(client, level));
				RS_SD_Line(panel, "현재 피해: %s (연쇄 %d회, 60%%씩)", a, chains);
				RS_SD_DrawCooldown(panel, client, "발동 간격",
					RS_SwordMaster_GetCooldown(level), 0.0);
			}
		}
		case RS_RPG_SKILL_DETAILS_MA2:
		{
			if (selection == 1)
			{
				int level = RS_MA2_CB_ClampLevel(MA2_LSWLv[client]);
				float damage = Calc_MA2_CB_Damage(client);
				RS_SD_FormatDamage(a, sizeof(a), damage * RS_MA2_CB_CORE_MULTIPLIER);
				RS_SD_FormatDamage(b, sizeof(b), damage * RS_MA2_CB_EDGE_MULTIPLIER);
				RS_SD_Line(panel, "현재 피해: 자탄 %s~%s", b, a);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_MA2_CB_COOLDOWN - float(level), RS_MA2_CB_GetCooldownRemaining(client));
				RS_SD_FormatDamage(c, sizeof(c), RS_MA2_CB_MaxTotalDamage(client, damage));
				RS_SD_Line(panel, "같은 대상 최대 합산: %s", c);
				RS_SD_DrawCombatAnalysis(panel, client, damage);
			}
			else if (selection == 2)
			{
				RS_SD_Line(panel, "현재 피해: 작약 %d (0.5초마다)", RS_MA2_ChargeDamage(client));
			}
		}
		case RS_RPG_SKILL_DETAILS_BS2:
		{
			if (selection == 1)
			{
				float damage = RS_Calc_BS2_GS_Damage(client);
				RS_SD_FormatDamage(a, sizeof(a), damage);
				RS_SD_FormatDamage(b, sizeof(b), damage * 7.0);
				RS_SD_Line(panel, "현재 피해: 광선당 %s (7발 %s)", a, b);
				RS_SD_DrawCooldown(panel, client, "재사용 대기시간",
					RS_Calc_BS2_GS_Cooldown(client), GetSkillCooldownRemaining(BS2_GSCoolTime[client]));
			}
			else if (selection == 2)
			{
				int amp = BS2_MALv[client];
				RS_SD_Line(panel, "제네시스 +%d / 경험치 +%d%%", amp * 10, (amp > 30) ? 30 : amp);
				RS_SD_Line(panel, "축복 대기 -%d초", amp);
			}
		}
	}
}
