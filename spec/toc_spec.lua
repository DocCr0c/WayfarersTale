-- TOC metadata that points at files: a wrong path fails silently in the client, so check it here.
describe("WayfarersTale.toc", function()
    local toc = assert(io.open("WayfarersTale/WayfarersTale.toc")):read("*a")

    it("points IconTexture at a texture shipped with the addon", function()
        local path = toc:match("## IconTexture: *([^\r\n]+)")
        assert.is_truthy(path)
        local file = path:gsub("^Interface\\AddOns\\", ""):gsub("\\", "/") .. ".tga"
        local handle = io.open(file, "rb")
        assert.is_truthy(handle, file .. " is missing")
        handle:close()
    end)
end)
