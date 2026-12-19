-- Yazi init.lua: Full borders around panes (matching ranger's `draw_borders both`)
local old_build = Tab.build
Tab.build = function(self, ...)
	local c = self._chunks
	self._chunks = {
		c[1]:pad(ui.Pad.y(1)),
		c[2]:pad(ui.Pad.y(1)),
		c[3]:pad(ui.Pad.y(1)),
	}
	old_build(self, ...)
	self._base = {
		ui.Border(ui.Edge.ALL):area(self._area):type(ui.Border.ROUNDED):style(th.mgr.border_style),
	}
end
