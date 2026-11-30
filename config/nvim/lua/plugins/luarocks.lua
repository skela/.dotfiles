return {
	"vhyrro/luarocks.nvim",
	priority = 1001, -- this plugin needs to run before anything else
	opts = {
		rocks = { "magick" },
	},
	config = function(_, opts)
		-- LuaRocks >= 3.12 vendors dkjson under luarocks/vendor, which luarocks.nvim doesn't add to package.path
		local rocks_path = require("luarocks-nvim.paths").rocks
		package.path = package.path .. ";" .. rocks_path .. "/share/lua/5.1/luarocks/vendor/?.lua"
		require("luarocks-nvim").setup(opts)
	end,
}
