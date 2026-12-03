--[[
	State
	The latest copy of this player's progress, sent by the server. UI code
	reads State.data and listens to State.Changed.
]]

local State = {}

State.data = nil

local changed = Instance.new("BindableEvent")
State.Changed = changed.Event

function State.Set(data)
	State.data = data
	changed:Fire()
end

return State
