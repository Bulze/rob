local Workspace = game:GetService("Workspace")

local pack = Workspace:FindFirstChild("low polly pack 1")
if not pack then
    warn("[PACK] low polly pack 1 not found")
    return
end

local printed = 0
local function walk(parent, depth, path)
    if depth > 4 or printed >= 700 then return end
    for _, child in ipairs(parent:GetChildren()) do
        if printed >= 700 then break end
        local childPath = path .. "/" .. child.Name
        if child:IsA("Model") or child:IsA("Folder") or child:IsA("Tool") then
            printed += 1
            print(string.format("[PACK] %s | %s | children=%d", childPath, child.ClassName, #child:GetChildren()))
            walk(child, depth + 1, childPath)
        end
    end
end

print("[PACK] BEGIN " .. pack:GetFullName())
walk(pack, 1, pack.Name)
print("[PACK] END count=" .. printed)
