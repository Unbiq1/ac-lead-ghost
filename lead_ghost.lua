-- LEAD GHOST / REPLAY - CSP online script (Step 1: record + sync start skeleton)
-- Target: CSP 0.3.0-preview342
-- Auto-loaded from server. No manual install for players.

local ghost = {
  active = false,
  playing = false,
  pos = vec3(0, 0, 0),
  dir = vec3(0, 0, 1),
}

local recording = false
local recorded = {}
local playIndex = 1
local playTimer = 0
local FRAME_DT = 1 / 30

local GhostFrame = ac.OnlineEvent({
  ac.StructItem.key('lg_frame'),
  posX = ac.StructItem.float(),
  posY = ac.StructItem.float(),
  posZ = ac.StructItem.float(),
  dirX = ac.StructItem.float(),
  dirY = ac.StructItem.float(),
  dirZ = ac.StructItem.float(),
  running = ac.StructItem.boolean(),
}, function(sender, data)
  if sender ~= nil then
    ghost.active = data.running
    ghost.pos = vec3(data.posX, data.posY, data.posZ)
    ghost.dir = vec3(data.dirX, data.dirY, data.dirZ)
  end
end)

local GhostControl = ac.OnlineEvent({
  ac.StructItem.key('lg_control'),
  command = ac.StructItem.string(16),
}, function(sender, data)
  if sender ~= nil then
    if data.command == 'start' then ghost.playing = true end
    if data.command == 'stop' then ghost.playing = false; ghost.active = false end
  end
end)

local function isAdmin()
  local ok, v = pcall(function() return ac.getSim().isAdmin end)
  if ok and v ~= nil then return v end
  return false
end

function script.update(dt)
  local me = ac.getCar(0)
  if me == nil then return end

  if recording then
    playTimer = playTimer + dt
    if playTimer >= FRAME_DT then
      playTimer = 0
      recorded[#recorded + 1] = {
        pos = vec3(me.position.x, me.position.y, me.position.z),
        dir = vec3(me.look.x, me.look.y, me.look.z),
      }
    end
  end

  if ghost.playing and #recorded > 0 and isAdmin() then
    playTimer = playTimer + dt
    if playTimer >= FRAME_DT then
      playTimer = 0
      playIndex = playIndex + 1
      if playIndex > #recorded then playIndex = 1 end
    end
    local f = recorded[playIndex]
    if f then
      GhostFrame{
        posX = f.pos.x, posY = f.pos.y, posZ = f.pos.z,
        dirX = f.dir.x, dirY = f.dir.y, dirZ = f.dir.z,
        running = true
      }
    end
  end
end

function script.draw3D()
  if not ghost.active then return end
  render.debugSphere(ghost.pos, 1.5, rgbm(0, 1, 1, 1))
  render.debugArrow(ghost.pos, ghost.pos + ghost.dir * 3, 0.3, rgbm(0, 1, 1, 1))
end

function script.drawUI()
  if not isAdmin() then
    if ghost.active then
      ui.text("LEAD GHOST active")
    end
    return
  end

  ui.text("== LEAD GHOST (ADMIN) ==")

  if not recording then
    if ui.button("Record START") then
      recorded = {}; recording = true; playTimer = 0
      GhostControl{command = 'rec_on'}
    end
  else
    if ui.button("Record STOP") then
      recording = false
    end
    ui.sameLine()
    ui.text("Recording: " .. #recorded)
  end

  ui.separator()

  if #recorded > 0 then
    if not ghost.playing then
      if ui.button("REPLAY START (everyone sees)") then
        ghost.playing = true; playIndex = 1; playTimer = 0
        GhostControl{command = 'start'}
      end
    else
      if ui.button("REPLAY STOP") then
        ghost.playing = false; ghost.active = false
        GhostControl{command = 'stop'}
        GhostFrame{posX = 0, posY = 0, posZ = 0, dirX = 0, dirY = 0, dirZ = 1, running = false}
      end
    end
    ui.text("Recorded frames: " .. #recorded)
  else
    ui.text("Record first.")
  end
end