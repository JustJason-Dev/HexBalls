local preview=false
local activeSpell=nil
local activeMode=nil
local generation=0
local handles={}
local handFx=nil
local function loadAsset(spell)
 RequestNamedPtfxAsset(spell.Asset)
 local deadline=GetGameTimer()+2500
 while not HasNamedPtfxAssetLoaded(spell.Asset) and GetGameTimer()<deadline do Wait(25) end
 return HasNamedPtfxAssetLoaded(spell.Asset)
end
local function style(h,spell)
 if h and h~=0 then
  handles[h]=true
  if spell.Color then SetParticleFxLoopedColour(h,table.unpack(spell.Color)) end
  SetParticleFxLoopedAlpha(h,spell.Alpha)
  return h
 end
end
local function stop(h)
 if h and handles[h] then StopParticleFxLooped(h,false); handles[h]=nil end
end
local function effect(p,scale,spell)
 UseParticleFxAssetNextCall(spell.Asset)
 return style(StartParticleFxLoopedAtCoord(spell.Effect,p.x,p.y,p.z,0.0,0.0,0.0,scale,false,false,false,false),spell)
end
local function burst(p,spell,scale)
 UseParticleFxAssetNextCall(spell.Asset)
 StartParticleFxNonLoopedAtCoord(spell.Effect,p.x,p.y,p.z,0.0,0.0,0.0,scale or spell.Scale,false,false,false)
end
local function glow(p,size,spell,fade,hand)
 fade=fade or 1.0
 if spell.Void then
  DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,size,size,size,0,0,0,hand and spell.HandAlpha or 255,false,false,2,false,nil,nil,false)
  DrawLightWithRange(p.x,p.y,p.z,155,35,255,hand and spell.HandLightRange or spell.LightRange,(hand and spell.HandLightIntensity or spell.LightIntensity)*fade)
  if not hand then
   local t=GetGameTimer()/1000.0
   for i=1,5 do
    local a=t*8+i*math.pi*2/5
    local v=p+vector3(math.cos(a)*size*0.65,math.sin(a)*size*0.65,math.sin(a*2)*size*0.4)
    DrawMarker(28,v.x,v.y,v.z,0.0,0.0,0.0,0.0,0.0,0.0,0.07,0.07,0.07,175,45,255,180,false,false,2,false,nil,nil,false)
   end
  end
  return
 end
 DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,size,size,size,255,255,255,math.floor((hand and spell.HandAlpha or 240)*fade),false,false,2,false,nil,nil,false)
 DrawLightWithRange(p.x,p.y,p.z,255,255,255,hand and spell.HandLightRange or spell.LightRange,(hand and spell.HandLightIntensity or spell.LightIntensity)*fade)
end
local rocks={}
local function removeRock(obj)
 if obj and rocks[obj] then
  rocks[obj]=nil
  if DoesEntityExist(obj) and GetEntityType(obj)==3 then DeleteEntity(obj) end
 end
end
local function rockModel(spell,active)
 for _,name in ipairs(spell.Models) do
  local hash=GetHashKey(name)
  if IsModelInCdimage(hash) and IsModelValid(hash) then
   RequestModel(hash)
   local deadline=GetGameTimer()+1000
   while not HasModelLoaded(hash) and GetGameTimer()<deadline and (not active or active()) do Wait(0) end
   if HasModelLoaded(hash) and (not active or active()) then return hash end
   SetModelAsNoLongerNeeded(hash)
  end
  if active and not active() then return end
 end
end
local function disableRockPhysics(obj)
 SetEntityCollision(obj,false,false)
 SetEntityCompletelyDisableCollision(obj,true,false)
 SetEntityHasGravity(obj,false)
 FreezeEntityPosition(obj,true)
 SetEntityNoCollisionEntity(obj,PlayerPedId(),true)
end
local function makeRock(hash,p)
 -- Spawn away from the impact/caster before disabling all collision.
 local obj=CreateObjectNoOffset(hash,p.x,p.y,p.z+100.0,false,false,false)
 if obj==0 or not DoesEntityExist(obj) then return end
 rocks[obj]=true
 disableRockPhysics(obj)
 SetEntityInvincible(obj,true)
 SetEntityCoordsNoOffset(obj,p.x,p.y,p.z,false,false,false)
 disableRockPhysics(obj)
 return obj
end
local function moveRock(obj,p,t,scale)
 if obj and DoesEntityExist(obj) then
  disableRockPhysics(obj)
  SetEntityCoordsNoOffset(obj,p.x,p.y,p.z,false,false,false)
  SetEntityRotation(obj,t*180,t*110,t*240,2,true)
  if scale and scale ~= 1.0 then
   local forward,right,up = GetEntityMatrix(obj)
   forward,right,up = forward*scale,right*scale,up*scale
   SetEntityMatrix(obj,forward.x,forward.y,forward.z,right.x,right.y,right.z,up.x,up.y,up.z,p.x,p.y,p.z)
  end
  disableRockPhysics(obj)
 end
end
local function cancel() generation=generation+1; preview=false; activeSpell=nil; activeMode=nil; stop(handFx); handFx=nil end
local function throat(ped) return GetPedBoneCoords(ped,Config.CastBone,0.0,0.0,0.0) end
local function direction()
 local r=GetGameplayCamRot(2); local z=math.rad(r.z); local x=math.rad(r.x)
 return vector3(-math.sin(z)*math.cos(x),math.cos(z)*math.cos(x),math.sin(x))
end
local function traceOnce(a,b,ped)
 local ray=StartShapeTestLosProbe(a.x,a.y,a.z,b.x,b.y,b.z,511,ped,7)
 for i=1,20 do
  local state,hit,pos,_,entity=GetShapeTestResult(ray)
  if state==2 then return hit==1 and pos or b,hit==1 and entity or 0 end
  if state==0 then break end
  Wait(0)
 end
 return nil,0
end
-- Skip cosmetic props and near-origin self hits without losing camera aim.
local function trace(a,b,ped)
 local delta=b-a
 local length=#delta
 if length<0.001 then return b,0 end
 local dir=delta/length
 local start=a
 for i=1,8 do
  local pos,entity=traceOnce(start,b,ped)
  if not pos then return nil,0 end
  if entity~=ped and not rocks[entity] then return pos,entity end
  local advance=math.max(0.15,#(pos-start)+0.15)
  start=start+dir*advance
  if #(start-a)>=length then return b,0 end
 end
 return b,0
end
local function pack(p) return {x=p.x,y=p.y,z=p.z} end
-- Only scan while entity targeting is active; keep the selected handle stable.
local function visibleTarget(ped, entity)
 if entity==ped or not DoesEntityExist(entity) or IsEntityDead(entity) then return false end
 local pos=GetEntityCoords(entity)
 if #(pos-throat(ped))>Config.Range then return false end
 if not IsEntityOnScreen(entity) or not IsEntityVisible(entity) then return false end
 return HasEntityClearLosToEntity(ped,entity,17)
end
local function beginCast(key,mode)
 local spell=Config.Spells[key]
 if not spell or spell.Enabled==false then return end
 if spell.AllowTargetingModeSwitch==false then mode=nil end
 if preview then
  local same=activeSpell==key and (mode==nil or mode==activeMode)
  cancel()
  if same then return end
 end
 local ped=PlayerPedId()
 if IsEntityDead(ped) then return end
 preview=true
 activeSpell=key
 activeMode=mode or spell.TargetingMode or "free"
 local locked=activeMode=="entity"
 local candidates,selected={},nil
 local nextScan=0
 local modeRevision=0
 generation=generation+1
 local token=generation
 local target=throat(ped)+direction()*math.min(5.0,Config.Range)
 if locked then target=nil end
 local shown=target
 local confirmed=false
 local function active() return preview and generation==token end
 local previewSpell=Config.Spells[spell.PreviewSpell] or spell
 CreateThread(function()
  if previewSpell.Rock then
   local hash=rockModel(previewSpell,active)
   if not hash then return end
   local o=previewSpell.HandOffset
   local function hand() return GetPedBoneCoords(ped,previewSpell.HandBone,o[1],o[2],o[3]) end
   -- Create away from the caster so the initial model cannot overlap the ped.
   local p=hand()
   local obj=makeRock(hash,vector3(p.x,p.y,p.z+50.0))
   SetModelAsNoLongerNeeded(hash)
   if obj then
    SetEntityCompletelyDisableCollision(obj,true,false)
    SetEntityCollision(obj,false,false)
    SetEntityNoCollisionEntity(obj,ped,false)
   end
   while obj and active() and DoesEntityExist(ped) and DoesEntityExist(obj) do
    SetEntityNoCollisionEntity(obj,ped,true)
    SetEntityCollision(obj,false,false)
    moveRock(obj,hand(),GetGameTimer()/1000.0,previewSpell.HandScale)
    SetEntityCompletelyDisableCollision(obj,true,false)
    Wait(0)
   end
   removeRock(obj)
   return
  end
  if previewSpell.Leaf then
   if not loadAsset(previewSpell) or not active() then return end
   while active() and DoesEntityExist(ped) do
    burst(GetPedBoneCoords(ped,previewSpell.HandBone,0.025,0.0,0.0),previewSpell,previewSpell.PreviewScale)
    Wait(previewSpell.PreviewInterval or previewSpell.Interval)
   end
   return
  end
  if previewSpell.Glow then return end
  if loadAsset(previewSpell) and active() then
   if previewSpell.Burst and not previewSpell.PreviewEffect then
    while active() and DoesEntityExist(ped) do
     burst(GetPedBoneCoords(ped,Config.PreviewBone,0.0,0.0,0.0),previewSpell,previewSpell.PreviewScale)
     Wait(previewSpell.PreviewInterval or previewSpell.Interval)
    end
    return
   end
   -- Render smoke at the hand in world space, without attaching an effect to the ped.
   local p=GetPedBoneCoords(ped,Config.PreviewBone,0.0,0.0,0.0)
   UseParticleFxAssetNextCall(previewSpell.Asset)
   local h=style(StartParticleFxLoopedAtCoord(previewSpell.PreviewEffect or previewSpell.Effect,p.x,p.y,p.z,0.0,0.0,0.0,previewSpell.PreviewScale or Config.PreviewScale,false,false,false,false),previewSpell)
   handFx=h
   if h and previewSpell.PreviewAlpha then SetParticleFxLoopedAlpha(h,previewSpell.PreviewAlpha) end
   while h and active() and DoesEntityExist(ped) do
    p=GetPedBoneCoords(ped,Config.PreviewBone,0.0,0.0,0.0)
    SetParticleFxLoopedOffsets(h,p.x,p.y,p.z,0.0,0.0,0.0)
    Wait(0)
   end
   stop(h)
   if handFx==h then handFx=nil end
  end
 end)
 -- Collision queries may yield; never run them in the render loop.
 CreateThread(function()
  while active() do
   if not locked then
   local revision=modeRevision
   local a=throat(ped); local cam=GetGameplayCamCoord()
   local aim=trace(cam,cam+direction()*Config.Range,ped)
   if aim and active() and not locked and revision==modeRevision then
    local delta=aim-a; local length=#delta
    if length>0.01 then
     -- Camera ray owns the preview; throat ray is checked only when casting.
     target=a+delta/length*math.min(length,Config.Range)
     confirmed=true
    end
   end
   end
   Wait(0)
  end
 end)
 CreateThread(function()
  while active() do
   if IsEntityDead(ped) or PlayerPedId()~=ped then cancel(); break end
   DisablePlayerFiring(PlayerId(),true)
   DisableControlAction(0,140,true) -- INPUT_MELEE_ATTACK_LIGHT (R)
   DisableControlAction(0,141,true) -- INPUT_MELEE_ATTACK_HEAVY
   DisableControlAction(0,142,true) -- INPUT_MELEE_ATTACK_ALTERNATE
   DisableControlAction(0,263,true) -- INPUT_MELEE_ATTACK1
   DisableControlAction(0,264,true) -- INPUT_MELEE_ATTACK2
   DisableControlAction(0,38,true)
   -- Backspace (INPUT_CELLPHONE_CANCEL) cancels before casting.
   DisableControlAction(0,177,true)
   if IsDisabledControlJustPressed(0,177) then
    cancel()
    break
   end
   local canSwitch=spell.AllowTargetingModeSwitch~=false
   if canSwitch then DisableControlAction(0,20,true) end -- INPUT_MULTIPLAYER_INFO (Z)
   if canSwitch and IsDisabledControlJustPressed(0,20) then
    locked=not locked
    activeMode=locked and 'entity' or 'free'
    modeRevision=modeRevision+1
    candidates,selected={},nil
    nextScan=0
    target,shown=nil,nil
    confirmed=false
   end
   local switchHint=canSwitch and ' | Z: Entity Lock' or ''
   local help=('~INPUT_CONTEXT~ Cast %s%s | Backspace cancel'):format(spell.Command,switchHint)
   if locked then
    DisableControlAction(0,174,true); DisableControlAction(0,175,true)
    DisableControlAction(0,172,true); DisableControlAction(0,173,true)
    DisableControlAction(0,45,true) -- INPUT_RELOAD (R): next entity target
    local step=0
    if IsDisabledControlJustPressed(0,174) or IsDisabledControlJustPressed(0,172) then step=-1 end
    if IsDisabledControlJustPressed(0,175) or IsDisabledControlJustPressed(0,173) or IsDisabledControlJustPressed(0,45) then step=1 end
    local now=GetGameTimer()
    if now>=nextScan or step~=0 then
     nextScan=now+250
     candidates={}
     local origin=throat(ped)
     for _,entity in ipairs(GetGamePool('CPed')) do
      if visibleTarget(ped,entity) then
       candidates[#candidates+1]={entity=entity,distance=#(GetEntityCoords(entity)-origin)}
      end
     end
     table.sort(candidates,function(a,b) if a.distance==b.distance then return a.entity<b.entity end return a.distance<b.distance end)
     local index=nil
     for i,item in ipairs(candidates) do if item.entity==selected then index=i; break end end
     if #candidates>0 then
      if index then index=((index-1+step)%#candidates)+1 else index=step<0 and #candidates or 1 end
      selected=candidates[index].entity
     else selected=nil end
    end
    confirmed=selected~=nil and visibleTarget(ped,selected)
    target=confirmed and GetEntityCoords(selected) or nil
    shown=target
    switchHint=canSwitch and ' | Z: Free Aim' or ''
    help=confirmed and ('Arrows/R: cycle (%d targets)%s | E cast | Backspace cancel'):format(#candidates,switchHint) or ('No visible targets%s | Backspace cancel'):format(switchHint)
   end
   BeginTextCommandDisplayHelp('STRING'); AddTextComponentSubstringPlayerName(help); EndTextCommandDisplayHelp(0,false,false,-1)
   if spell.Leaf then
    local p=GetPedBoneCoords(ped,spell.HandBone,0.025,0.0,0.0)
    DrawLightWithRange(p.x,p.y,p.z,55,200,75,0.6,0.3)
   end
   if spell.Glow then glow(GetPedBoneCoords(ped,spell.HandBone or Config.PreviewBone,spell.HandOffsetX or 0.0,spell.HandOffsetY or 0.0,spell.HandOffsetZ or 0.0),spell.HandSize,spell,1.0,true) end
   if spell.HandOrbSize and spell.HandOrbColor then
    local p=GetPedBoneCoords(ped,spell.HandBone or Config.PreviewBone,spell.HandOffsetX or 0.0,spell.HandOffsetY or 0.0,spell.HandOffsetZ or 0.0)
    local d,c=spell.HandOrbSize,spell.HandOrbColor
    DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,d,d,d,c[1],c[2],c[3],c[4],false,false,2,false,nil,nil,false)
   end
   if not locked then DrawRect(0.5,0.5,0.003,0.005,200,180,255,220) end
   if target then
    local blend=1.0-math.exp(-25.0*GetFrameTime())
    shown=shown and (shown+(target-shown)*blend) or target
    local a=throat(ped); local delta=shown-a
    if #delta>Config.Range then shown=a+delta/#delta*Config.Range end
    local c=spell.TargetColor
    local d=locked and 1.0 or (spell.DamageDiameter or Config.DamageDiameter)
    -- Native marker 28: render every frame, without waiting for raycasts.
    DrawMarker(28,shown.x,shown.y,shown.z,0.0,0.0,0.0,0.0,0.0,0.0,d,d,d,c[1],c[2],c[3],c[4],false,false,2,false,nil,nil,false)
    if confirmed and IsDisabledControlJustPressed(0,38) then
     local destination=shown
     local chosen=selected
     cancel()
     -- Recheck the displayed destination so smoothing cannot bypass obstacles.
     CreateThread(function()
      if locked then
       if not visibleTarget(ped,chosen) then return end
       destination=GetEntityCoords(chosen)
       local hit,entity=trace(a,destination,ped)
       if hit and (entity==chosen or #(hit-destination)<0.15) then
        if NetworkGetEntityIsNetworked(chosen) then
         TriggerServerEvent('hex-balls:cast',pack(a),pack(destination),key,NetworkGetNetworkIdFromEntity(chosen))
        end
       end
      else
       local hit=trace(a,destination,ped)
       if hit then TriggerServerEvent('hex-balls:cast',pack(a),pack(hit),key) end
      end
     end)
     break
    end
   end
   Wait(0)
  end
 end)
end
for key,spell in pairs(Config.Spells) do
 local spellKey=key
 if spell.Enabled~=false then
  RegisterCommand(spell.Command,function(_,args)
   local mode=args[1] and args[1]:lower() or nil
   if mode and mode~='free' and mode~='entity' then return end
   beginCast(spellKey,mode)
  end,false)
 end
end
local homing={}
RegisterNetEvent('hex-balls:homingUpdate',function(id,p)
 if source~=65535 then return end
 local h=homing[id]; if h then h.goal=vector3(p.x,p.y,p.z) end
end)
RegisterNetEvent('hex-balls:homingEnd',function(id,hit,p)
 if source~=65535 then return end
 local h=homing[id]; if h then h.done=true; h.hit=hit; h.goal=vector3(p.x,p.y,p.z) end
end)
RegisterNetEvent('hex-balls:visual',function(a,b,key,targetNet,castId)
 if source~=65535 then return end
 local spell=Config.Spells[key]
 if not spell or spell.Enabled==false then return end
 local start,finish=vector3(a.x,a.y,a.z),vector3(b.x,b.y,b.z)
 if #(GetEntityCoords(PlayerPedId())-start)>Config.RenderDistance+Config.Range then return end
 local tracking
 if targetNet then
  tracking={goal=start,pos=start,last=GetGameTimer()}
  homing[castId]=tracking
  SetTimeout(Config.HomingTimeout+5000,function() homing[castId]=nil end)
 end
 local function flying(began,duration)
  if not tracking then return GetGameTimer()-began<duration end
  if tracking.done or GetGameTimer()-tracking.last>Config.HomingTimeout+3000 then
   finish=tracking.goal
   homing[castId]=nil
   return false
  end
  return true
 end
 local function flightPos(began,duration)
  if not tracking then return start+(finish-start)*math.min(1,(GetGameTimer()-began)/duration) end
  local delta=tracking.goal-tracking.pos
  local step=Config.Speed*GetFrameTime()*1.5
  if #delta<=step then tracking.pos=tracking.goal else tracking.pos=tracking.pos+delta*(step/#delta) end
  return tracking.pos
 end
 local function missed() return tracking and not tracking.hit end
 if spell.Rock then
  local hash=rockModel(spell)
  local obj=hash and makeRock(hash,start)
  local duration=math.max(1,#(finish-start)/Config.Speed*1000)
  local began=GetGameTimer()
  while flying(began,duration) do
   local elapsed=GetGameTimer()-began
   moveRock(obj,flightPos(began,duration),elapsed/1000.0,spell.ProjectileScale)
   Wait(0)
  end
  removeRock(obj)
  if missed() then if hash then SetModelAsNoLongerNeeded(hash) end; return end
  -- Optional native dust/debris burst; props remain independent of particle availability.
  if HasNamedPtfxAssetLoaded(spell.Asset) then burst(finish,spell,spell.ImpactScale) else
   CreateThread(function() if loadAsset(spell) then burst(finish,spell,spell.ImpactScale) end end)
  end
  local fragments={}
  if hash then
   for i=1,spell.FragmentCount do fragments[i]=makeRock(hash,finish) or false end
   SetModelAsNoLongerNeeded(hash)
  end
  began=GetGameTimer()
  while GetGameTimer()-began<spell.FragmentDuration do
   local t=(GetGameTimer()-began)/spell.FragmentDuration
   for i,obj in ipairs(fragments) do
    local angle=i*math.pi*2/spell.FragmentCount
    local p=finish+vector3(math.cos(angle)*t*spell.FragmentRadius,math.sin(angle)*t*spell.FragmentRadius,0.6*math.sin(math.pi*t))
    moveRock(obj,p,t*2)
   end
   Wait(0)
  end
  for _,obj in ipairs(fragments) do removeRock(obj) end
  return
 end
 if spell.Leaf then
  if not loadAsset(spell) then return end
  local duration=math.max(1,#(finish-start)/Config.Speed*1000)
  local began=GetGameTimer()
  local nextBurst=0
  while flying(began,duration) do
   local now=GetGameTimer()
   local p=flightPos(began,duration)
   if now>=nextBurst then burst(p,spell,spell.Scale); nextBurst=now+spell.Interval end
   DrawLightWithRange(p.x,p.y,p.z,55,200,75,spell.LightRange,spell.LightIntensity)
   Wait(0)
  end
  if missed() then return end
  burst(finish,spell,spell.ImpactScale)
  local impactSpell={Asset=spell.Asset,Effect=spell.ImpactEffect,Alpha=1.0}
  local h=effect(finish,spell.SwirlScale,impactSpell)
  began=GetGameTimer()
  nextBurst=began+spell.ImpactInterval
  while GetGameTimer()-began<spell.LeafDuration do
   local now=GetGameTimer()
   local t=(now-began)/1000.0
   if now>=nextBurst then
    local p=finish+vector3(math.cos(t*5)*spell.ImpactRadius,math.sin(t*5)*spell.ImpactRadius,0.3+0.25*math.sin(t*3))
    burst(p,spell,spell.Scale)
    nextBurst=now+spell.ImpactInterval
   end
   DrawLightWithRange(finish.x,finish.y,finish.z,55,200,75,spell.LightRange,spell.LightIntensity*(1-(now-began)/spell.LeafDuration))
   Wait(0)
  end
  stop(h)
  return
 end
 if spell.Void then
  local loaded=loadAsset(spell)
  local h=loaded and effect(start,spell.ProjectileSmokeScale,spell) or nil
  local duration=math.max(1,#(finish-start)/Config.Speed*1000)
  local began=GetGameTimer()
  while flying(began,duration) do
   local p=flightPos(began,duration)
   glow(p,spell.ProjectileSize,spell)
   if h then SetParticleFxLoopedOffsets(h,p.x,p.y,p.z,0.0,0.0,0.0) end
   Wait(0)
  end
  stop(h)
  if missed() then return end
  local impact=loaded and effect(finish,spell.ImpactScale,spell) or nil
  began=GetGameTimer()
  while GetGameTimer()-began<math.max(spell.VoidImpactDuration,spell.FlashDuration) do
   local elapsed=GetGameTimer()-began
   if elapsed<spell.FlashDuration then
    local fade=1.0-elapsed/spell.FlashDuration
    DrawLightWithRange(finish.x,finish.y,finish.z,165,35,255,spell.FlashRange,spell.FlashIntensity*fade*fade)
   end
   if elapsed>=spell.VoidImpactDuration then stop(impact); impact=nil end
   Wait(0)
  end
  stop(impact)
  return
 end
 if spell.Glow then
  local duration=math.max(1,#(finish-start)/Config.Speed*1000)
  local began=GetGameTimer()
  while flying(began,duration) do
   glow(flightPos(began,duration),spell.ProjectileSize,spell)
   Wait(0)
  end
  if missed() then return end
  began=GetGameTimer()
  while GetGameTimer()-began<Config.ImpactDuration do
   local t=(GetGameTimer()-began)/Config.ImpactDuration
   glow(finish,spell.ProjectileSize+(spell.ImpactSize-spell.ProjectileSize)*t,spell,1.0-t)
   local elapsed=GetGameTimer()-began
   if spell.FlashDuration and elapsed<spell.FlashDuration then
    local fade=1.0-elapsed/spell.FlashDuration
    DrawLightWithRange(finish.x,finish.y,finish.z,255,255,255,spell.FlashRange,spell.FlashIntensity*fade*fade)
   end
   Wait(0)
  end
  return
 end
 if not loadAsset(spell) then return end
 local h=not spell.Burst and effect(start,spell.ProjectileScale or Config.ProjectileScale,spell) or nil
 local nextBurst=0
 local duration=math.max(1,#(finish-start)/Config.Speed*1000)
 local began=GetGameTimer()
 while flying(began,duration) do
  local p=flightPos(began,duration)
  if spell.ProjectileOrbSize and spell.ProjectileOrbColor then
   local d,c=spell.ProjectileOrbSize,spell.ProjectileOrbColor
   DrawMarker(28,p.x,p.y,p.z,0.0,0.0,0.0,0.0,0.0,0.0,d,d,d,c[1],c[2],c[3],c[4],false,false,2,false,nil,nil,false)
  end
  if spell.Burst and GetGameTimer()>=nextBurst then
   burst(p,spell); nextBurst=GetGameTimer()+spell.Interval
  end
  if h then SetParticleFxLoopedOffsets(h,p.x,p.y,p.z,0.0,0.0,0.0) end
  Wait(0)
 end
 stop(h)
 if missed() then return end
 if spell.Burst then
  burst(finish,spell,spell.ImpactScale)
  if spell.ImpactOrbSize and spell.ProjectileOrbColor then
   local began=GetGameTimer()
   local duration=math.max(1,spell.ImpactOrbDuration or 450)
   local c=spell.ProjectileOrbColor
   while GetGameTimer()-began<duration do
    local t=(GetGameTimer()-began)/duration
    local d=spell.ProjectileOrbSize+(spell.ImpactOrbSize-spell.ProjectileOrbSize)*(1.0-(1.0-t)^2)
    DrawMarker(28,finish.x,finish.y,finish.z,0.0,0.0,0.0,0.0,0.0,0.0,d,d,d,c[1],c[2],c[3],math.floor(c[4]*(1.0-t)),false,false,2,false,nil,nil,false)
    Wait(0)
   end
  end
  return
 end
 local impact=effect(finish,spell.ImpactScale or Config.ImpactScale,spell)
 Wait(Config.ImpactDuration); stop(impact)
end)
RegisterNetEvent('hex-balls:damage',function(net,key)
 if source~=65535 or not NetworkDoesNetworkIdExist(net) then return end
 local spell=Config.Spells[key]
 if not spell or spell.Enabled==false then return end
 local damage=spell.Damage or Config.Damage
 local entity=NetworkGetEntityFromNetworkId(net)
 if entity==0 or not DoesEntityExist(entity) or not NetworkHasControlOfEntity(entity) then return end
 local kind=GetEntityType(entity)
 if kind==1 then
  if not IsEntityDead(entity) then
   if IsPedAPlayer(entity) then
    SetEntityHealth(entity,math.max(0,GetEntityHealth(entity)-damage))
   else
    -- Use the native ped damage path so GTA handles injury and death normally.
    ApplyDamageToPed(entity,math.floor(damage),false)
   end
  end
 elseif kind==2 then
  SetVehicleBodyHealth(entity,math.max(0.0,GetVehicleBodyHealth(entity)-damage))
 elseif kind==3 and GetEntityCanBeDamaged(entity) then
  SetEntityHealth(entity,math.max(0,GetEntityHealth(entity)-damage))
 end
end)
AddEventHandler('onResourceStop',function(name)
 if name~=GetCurrentResourceName() then return end
 for obj in pairs(rocks) do removeRock(obj) end
 for h in pairs(handles) do StopParticleFxLooped(h,false) end
 for _,spell in pairs(Config.Spells) do if spell.Asset then RemoveNamedPtfxAsset(spell.Asset) end end
end)
