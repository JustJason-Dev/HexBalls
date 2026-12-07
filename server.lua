local last = {}
local serial=0
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<20000 end
local function valid(p) return type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) end
local function vec(p) return vector3(p.x,p.y,p.z) end
RegisterNetEvent('hex-balls:cast', function(a,b,key,targetNet)
 local src=source
 if type(key)~="string" or not Config.Spells[key] or Config.Spells[key].Enabled==false then return end
 if Config.RequireAce and not IsPlayerAceAllowed(src,'hex.balls') then return end
 if not valid(a) or not valid(b) then return end
 local ped=GetPlayerPed(src)
 if ped==0 or GetEntityHealth(ped)<=0 then return end
 local start,finish=vec(a),vec(b)
 if #(GetEntityCoords(ped)-start)>3.0 or #(finish-start)>Config.Range+1.0 then return end
 local spell=Config.Spells[key]
 if spell.AllowTargetingModeSwitch==false then
  local entityMode=spell.TargetingMode=="entity"
  if entityMode~=(targetNet~=nil) then return end
 end
 local target
 if targetNet~=nil then
  if type(targetNet)~='number' or targetNet%1~=0 or targetNet<=0 then return end
  target=NetworkGetEntityFromNetworkId(targetNet)
  if target==0 or target==ped or not DoesEntityExist(target) or GetEntityType(target)~=1 or GetEntityHealth(target)<=0 or GetEntityRoutingBucket(target)~=GetPlayerRoutingBucket(src) then return end
  finish=GetEntityCoords(target)
  if #(finish-start)>Config.Range+1.0 then return end
 end
 local now=GetGameTimer()
 if last[src] and now-last[src]<Config.Cooldown then return end
 last[src]=now
 local bucket=GetPlayerRoutingBucket(src)
 serial=serial+1
 local castId=serial
 local viewers={}
 for _,id in ipairs(GetPlayers()) do
  id=tonumber(id)
  local p=GetPlayerPed(id)
  if p~=0 and GetPlayerRoutingBucket(id)==bucket and #(GetEntityCoords(p)-start)<Config.RenderDistance+Config.Range then
   viewers[#viewers+1]=id
   TriggerClientEvent('hex-balls:visual',id,a,b,key,targetNet,castId)
  end
 end
 local function damageAtImpact()
  local spell=Config.Spells[key]
  local radius=(spell.DamageDiameter or Config.DamageDiameter)/2.0
  local seen = {}
  local entities = {}
  for _, pool in ipairs({GetAllPeds(), GetAllVehicles(), GetAllObjects()}) do
   for _, entity in ipairs(pool) do
    if not seen[entity] then seen[entity]=true; entities[#entities+1]=entity end
   end
  end
  for _,entity in ipairs(entities) do
   if (Config.SelfDamage or entity~=ped) and DoesEntityExist(entity) and GetEntityHealth(entity)>0 and GetEntityRoutingBucket(entity)==bucket then
    local pos=GetEntityCoords(entity)
    -- Horizontal footprint matches the preview; allow modest vertical tolerance for ped origins.
    local dx,dy=pos.x-finish.x,pos.y-finish.y
    if dx*dx+dy*dy<=radius*radius and math.abs(pos.z-finish.z)<=Config.VerticalTolerance then
     local owner=NetworkGetEntityOwner(entity)
     local net=NetworkGetNetworkIdFromEntity(entity)
     if owner and owner>0 and net and net>0 then
      TriggerClientEvent('hex-balls:damage',owner,net,key)
     end
    end
   end
  end
 end
 if not target then
  SetTimeout(math.floor(#(finish-start)/Config.Speed*1000),damageAtImpact)
 else
  CreateThread(function()
   local pos=start
   local began=GetGameTimer()
   local tick=began
   local hit=false
   while GetGameTimer()-began<Config.HomingTimeout do
    if not DoesEntityExist(target) or NetworkGetEntityFromNetworkId(targetNet)~=target or GetEntityHealth(target)<=0 or GetEntityRoutingBucket(target)~=bucket then break end
    local now=GetGameTimer()
    local dest=GetEntityCoords(target)
    local delta=dest-pos
    local step=Config.Speed*(now-tick)/1000.0
    tick=now
    if #delta<=step+0.25 then finish=dest; hit=true; break end
    if step>0 then pos=pos+delta*(step/#delta) end
    for _,id in ipairs(viewers) do
     if GetPlayerRoutingBucket(id)==bucket then TriggerClientEvent('hex-balls:homingUpdate',id,castId,{x=pos.x,y=pos.y,z=pos.z}) end
    end
    Wait(50)
   end
   for _,id in ipairs(viewers) do
    TriggerClientEvent('hex-balls:homingEnd',id,castId,hit,{x=finish.x,y=finish.y,z=finish.z})
   end
   if hit then damageAtImpact() end
  end)
 end
end)
AddEventHandler('playerDropped',function() last[source]=nil end)
