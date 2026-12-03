local Util = {}

-- 83.456 -> "1:23.46"
function Util.FormatTime(seconds)
	seconds = math.max(0, seconds)
	local minutes = math.floor(seconds / 60)
	return string.format("%d:%05.2f", minutes, seconds - minutes * 60)
end

-- 3725 -> "1h 02m"
function Util.FormatCountdown(seconds)
	seconds = math.max(0, math.floor(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return string.format("%dh %02dm", hours, minutes)
	end
	return string.format("%dm %02ds", minutes, seconds % 60)
end

-- Days since 1 Jan 1970 (UTC). Daily rewards reset when this ticks over.
function Util.DayNumber(unixTime)
	return math.floor(unixTime / 86400)
end

return Util
