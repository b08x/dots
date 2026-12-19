-- ffplay-preview.yazi: Audio metadata previewer using ffprobe (paired with ffplay in [opener].play)
local M = {}

local function format_duration(secs)
	local s = tonumber(secs)
	if not s then
		return "-"
	end
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	local rem = s % 60
	if h > 0 then
		return string.format("%d:%02d:%05.2f", h, m, rem)
	end
	return string.format("%d:%05.2f", m, rem)
end

local function format_bitrate(bps)
	local b = tonumber(bps)
	if not b then
		return "-"
	end
	return string.format("%.0f kbps", b / 1000)
end

function M:peek(job)
	local path = tostring(job.file.path)
	local output, err = Command("ffprobe")
		:arg({
			"-v", "quiet",
			"-print_format", "json",
			"-show_format",
			"-show_streams",
			path,
		})
		:output()

	if not output or not output.status.success then
		local msg = err and tostring(err) or (output and output.stderr or "ffprobe failed")
		return ya.preview_widget(job, ui.Text("Audio Preview Error:\n" .. msg):area(job.area):wrap(ui.Wrap.YES))
	end

	local data = ya.json_decode(output.stdout)
	if not data then
		return ya.preview_widget(job, ui.Text("Failed to parse ffprobe JSON"):area(job.area):wrap(ui.Wrap.YES))
	end

	local lines = { "----- Audio Info (ffprobe / ffplay) -----", "" }
	local fmt = data.format or {}
	local tags = fmt.tags or {}

	local function add(label, val)
		if val and tostring(val) ~= "" then
			lines[#lines + 1] = string.format("%-14s %s", label .. ":", tostring(val))
		end
	end

	add("Format", fmt.format_long_name or fmt.format_name)
	add("Duration", format_duration(fmt.duration))
	add("Bitrate", format_bitrate(fmt.bit_rate))
	add("Size", fmt.size and string.format("%.2f MB", tonumber(fmt.size) / (1024 * 1024)) or nil)

	if data.streams then
		for _, s in ipairs(data.streams) do
			if s.codec_type == "audio" then
				lines[#lines + 1] = ""
				lines[#lines + 1] = "--- Audio Stream ---"
				add("Codec", s.codec_long_name or s.codec_name)
				add("Sample Rate", s.sample_rate and (s.sample_rate .. " Hz") or nil)
				add("Channels", s.channels and (tostring(s.channels) .. (s.channel_layout and (" (" .. s.channel_layout .. ")") or "")) or nil)
				add("Bit Depth", s.bits_per_sample and tonumber(s.bits_per_sample) > 0 and (s.bits_per_sample .. " bit") or s.sample_fmt)
				break
			end
		end
	end

	local tag_keys = { "title", "artist", "album", "album_artist", "date", "track", "genre", "comment" }
	local has_tags = false
	for _, k in ipairs(tag_keys) do
		local v = tags[k] or tags[string.upper(k)]
		if v and tostring(v) ~= "" then
			if not has_tags then
				lines[#lines + 1] = ""
				lines[#lines + 1] = "--- Tags ---"
				has_tags = true
			end
			add(k:gsub("^%l", string.upper), v)
		end
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "Tip: Press <Enter> or 'o' to play with mpv / ffplay."

	ya.preview_widget(job, ui.Text(table.concat(lines, "\n")):area(job.area):wrap(ui.Wrap.YES))
end

function M:seek(job)
	local h = cx.tab.current.hovered
	if h and h.url == job.file.url then
		ya.emit("peek", {
			math.max(0, cx.tab.preview.skip + job.units),
			only_if = job.file.url,
			scope = job.scope,
		})
	end
end

return M
