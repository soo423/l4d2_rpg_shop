stock void DamageEffect(int target, float damage)
{
	decl String:tName[20];
	Format(tName, 20, "target%d", target);
	new pointHurt = CreateEntityByName("point_hurt");
	DispatchKeyValue(target, "targetname", tName);
	DispatchKeyValueFloat(pointHurt, "Damage", damage);
	DispatchKeyValue(pointHurt, "DamageTarget", tName);
	DispatchKeyValue(pointHurt, "DamageType", "65536");
	DispatchSpawn(pointHurt);
	AcceptEntityInput(pointHurt, "Hurt");
	AcceptEntityInput(pointHurt, "Kill");

}

// 원래 렌더 색을 유지해 다른 시각 효과를 덮어쓰지 않는다.
stock bool:RS_Laser_IsTank(entity)
{
	return entity >= 1 && entity <= MaxClients && IsClientInGame(entity)
		&& GetClientTeam(entity) == 3
		&& GetEntProp(entity, Prop_Send, "m_zombieClass") == ZC_TANK;
}

public FreezePlayer(entity, Float:pos[3], Float:time)
{
	SetEntityMoveType(entity, MOVETYPE_NONE);
	if (!RS_Laser_IsTank(entity))
		SetEntityRenderColor(entity, 102, 204, 255, 195);
	ScreenFade(entity, 0, 128, 255, 192, 2000, 1);
	EmitAmbientSound(SOUND_FREEZE, pos, entity, SNDLEVEL_RAIDSIREN);
	TE_SetupGlowSprite(pos, g_GlowSprite, time, 0.5, 130);
	TE_SendToAll();
	if (entity >= 1 && entity <= MaxClients)
		CreateTimer(time, DefrostPlayer, GetClientUserId(entity));
}

public ScreenFade(target, red, green, blue, alpha, duration, type)
{
	new Handle:msg = StartMessageOne("Fade", target);
	BfWriteShort(msg, 500);
	BfWriteShort(msg, duration);
	if (type == 0)
	{
		BfWriteShort(msg, (0x0002 | 0x0008));
	}
	else
	{
		BfWriteShort(msg, (0x0001 | 0x0010));
	}
	BfWriteByte(msg, red);
	BfWriteByte(msg, green);
	BfWriteByte(msg, blue);
	BfWriteByte(msg, alpha);
	EndMessage();
}

public Action:DefrostPlayer(Handle:timer, any:userid)
{
	int entity = GetClientOfUserId(userid);
	if(entity >= 1 && entity <= MaxClients && IsClientInGame(entity) && IsValidEdict(entity) && IsValidEntity(entity))
	{
		decl Float:entPos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entPos);
		EmitAmbientSound(SOUND_DEFROST, entPos, entity, SNDLEVEL_RAIDSIREN);
		SetEntityMoveType(entity, MOVETYPE_WALK);
		if (!RS_Laser_IsTank(entity))
			SetEntityRenderColor(entity, 255, 255, 255, 255);
		ScreenFade(entity, 0, 0, 0, 0, 0, 1);
	}
}

public CreateLaserEffect(client, colRed, colGre, colBlu, alpha, Float:width, Float:duration, mode)
{
	decl color[4];
	color[0] = colRed;
	color[1] = colGre;
	color[2] = colBlu;
	color[3] = alpha;
	
	if(mode == 0)
	{
		decl Float:myPos[3];
		GetClientEyePosition(client, myPos);
		TE_SetupBeamPoints(myPos, trsPos[client], g_BeamSprite, 0, 0, 0, duration, width, width, 1, 0.0, color, 0);
		TE_SendToAll();
	}
	else if(mode == 1)
	{
		// 라이트링 볼트 같은 레이저
		decl Float:lchPos[3];
		
		for(new i = 0; i < 3; i++)
		{
			lchPos[i] = trsPos[client][i];
		}
		lchPos[2] += 500;
		TE_SetupBeamPoints(lchPos, trsPos[client], g_BeamSprite, 0, 0, 0, duration, width, width, 1, 2.0, color, 0);
		TE_SendToAll();
		TE_SetupGlowSprite(lchPos, g_GlowSprite, 1.5, 2.8, 230);
		TE_SendToAll();
	}
	else if(mode == 2)
	{
		// 반복 호출해 움직이는 대상을 따라가는 번개 빔
		decl Float:lchPos[3];

		for(new i = 0; i < 3; i++)
		{
			lchPos[i] = trsPos[client][i];
		}
		lchPos[2] += 500;
		TE_SetupBeamPoints(lchPos, trsPos[client], g_BeamSprite, 0, 0, 0, duration, width, width, 1, 2.0, color, 0);
		TE_SendToAll();
	}
}

public CreateRingEffect(client, colRed, colGre, colBlu, alpha, Float:width, Float:duration)
{
	decl color[4];
	color[0] = colRed;
	color[1] = colGre;
	color[2] = colBlu;
	color[3] = alpha;
	
	TE_SetupBeamRingPoint(trsPos[client], 500.0, 10.0, g_BeamSprite, g_HaloSprite, 0, 10, 1.2, 4.0, 0.5, {150, 150, 230, 230}, 80, 0);
	TE_SendToAll();
}


public bool:TraceEntityFilterPlayer(entity, contentsMask)
{
	return entity > MaxClients || !entity;
}


public GetTracePosition(client)
{
	decl Float:vOrigin[3], Float:vAngles[3], Float:tmpPos[3], Float:entPos[3];
	
	GetClientEyePosition(client, vOrigin);
	GetClientEyeAngles(client, vAngles);
	new Handle:trace = TR_TraceRayFilterEx(vOrigin, vAngles, CONTENTS_SOLID|CONTENTS_MOVEABLE, RayType_Infinite, TraceEntityFilterPlayer, client);
	if (TR_DidHit(trace))
	{
		new tEntity = TR_GetEntityIndex(trace);
		GetEntPropVector(tEntity, Prop_Send, "m_vecOrigin", entPos);
		TR_GetEndPosition(tmpPos, trace);
	}
	else
	{
		// No hit: compute a far point along the eye direction
		decl Float:vecForward[3], Float:vecRight[3], Float:vecUp[3];
		GetAngleVectors(vAngles, vecForward, vecRight, vecUp);
		tmpPos[0] = vOrigin[0] + vecForward[0] * 8192.0;
		tmpPos[1] = vOrigin[1] + vecForward[1] * 8192.0;
		tmpPos[2] = vOrigin[2] + vecForward[2] * 8192.0;
	}
	CloseHandle(trace);

	for (new i = 0; i < 3; i++)
	{
		trsPos[client][i] = tmpPos[i];
	}
}

public CreateSparkEffect(client, size, length)
{
	decl Float:spkVec[3];
	spkVec[0]=GetRandomFloat(-1.0, 1.0);
	spkVec[1]=GetRandomFloat(-1.0, 1.0);
	spkVec[2]=GetRandomFloat(-1.0, 1.0);
	
	TE_SetupSparks(trsPos[client], spkVec, size, length);
	TE_SendToAll();
}

public bool:Create_Particle(String:ParticleName[], Float:Position[3], Float:Duration)
{
	new Particle;
	new Float:Angles[3];
	
	Particle = CreateEntityByName("info_particle_system");
	
	if (!IsValidEdict(Particle)) return false;
	
	DispatchKeyValue(Particle, "targetname", "Info_Particle_System");
	
	DispatchKeyValue(Particle, "effect_name", ParticleName);
	Angles[1] = GetRandomFloat(-30.0, -60.0);
	Angles[0] = GetRandomFloat(-180.0, 180.0);
	Angles[2] = 0.0;
	
	TeleportEntity(Particle, Position, Angles, NULL_VECTOR);
	DispatchSpawn(Particle);
	
	ActivateEntity(Particle);
	AcceptEntityInput(Particle, "start");

	CreateTimer(Duration, DeleteEntity, EntIndexToEntRef(Particle));
	
	return true;
}

public Action:DeleteEntity(Handle:Timer, any:ref)
{
	int entity = EntRefToEntIndex(ref);
	if(entity != INVALID_ENT_REFERENCE && IsValidEntity(entity))
	{
		RemoveEdict(entity);
	}
}

public PrecacheParticle(String:particlename[])
{
	new particle = CreateEntityByName("info_particle_system");
	if (IsValidEdict(particle))
	{
		DispatchKeyValue(particle, "effect_name", particlename);
		DispatchKeyValue(particle, "targetname", "particle");
		DispatchSpawn(particle);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		RS_ScheduleDeleteParticle(particle, 0.01);
	}
}

public ShowParticle(Float:pos[3], String:particlename[], Float:time)
{
	/* Show particle effect you like */
	new particle = CreateEntityByName("info_particle_system");
	if (IsValidEdict(particle))
	{
		DispatchKeyValue(particle, "effect_name", particlename);
		DispatchKeyValue(particle, "targetname", "particle");
		DispatchSpawn(particle);
		TeleportEntity(particle, pos, NULL_VECTOR, NULL_VECTOR);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		RS_ScheduleDeleteParticle(particle, time);
	}  
}

public Action:DeleteParticles(Handle:timer, any:ref)
{
	int particle = EntRefToEntIndex(ref);
	/* Delete particle */
    if (particle != INVALID_ENT_REFERENCE && IsValidEntity(particle))
	{
		new String:classname[64];
		GetEdictClassname(particle, classname, sizeof(classname));
		if (StrEqual(classname, "info_particle_system", false)) RemoveEdict(particle);
	}
}

//플레이어의 화면 흔들기
public Shake_Screen(client, Float:Amplitude, Float:Duration, Float:Frequency)
{
	new Handle:Bfw;
	
	Bfw = StartMessageOne("Shake", client, 1);
	BfWriteByte(Bfw, 0);
	BfWriteFloat(Bfw, Amplitude);
	BfWriteFloat(Bfw, Duration);
	BfWriteFloat(Bfw, Frequency);

	EndMessage();
}

//플레이어의 화면 색깔 변화시키기
public Fade_Screen(client, Duration, Type, Red, Green, Blue, Alpha)
{
	new Handle:msg;
	
	msg = StartMessageOne("Fade", client);
	BfWriteShort(msg, 1500);
	BfWriteShort(msg, Duration);
	BfWriteShort(msg, Type);
	BfWriteByte(msg, Red);
	BfWriteByte(msg, Green);
	BfWriteByte(msg, Blue);
	BfWriteByte(msg, Alpha);
	
	EndMessage();
}