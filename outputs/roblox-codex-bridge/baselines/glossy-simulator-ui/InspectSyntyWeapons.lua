local ServerStorage = game:GetService("ServerStorage")
local library = ServerStorage:FindFirstChild("CodexSyntyWeaponLibrary")
if not library then
    warn("[SYNTY] library missing")
    return
end

print("[SYNTY] BEGIN")
for _, descendant in ipairs(library:GetDescendants()) do
    local lowered = string.lower(descendant.Name)
    if descendant:IsA("Model") or descendant:IsA("MeshPart") then
        if string.find(lowered, "sword") or string.find(lowered, "blade") or string.find(lowered, "axe") or string.find(lowered, "dagger") or string.find(lowered, "weapon") then
            local size = descendant:IsA("BasePart") and descendant.Size or Vector3.zero
            print(string.format("[SYNTY] %s | %s | %.2f %.2f %.2f", descendant:GetFullName(), descendant.ClassName, size.X, size.Y, size.Z))
        end
    end
end
print("[SYNTY] END")
