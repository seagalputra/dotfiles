-- Register every layout action.

local modules = {
  "layouts.agent_workspace",
}

for _, module in ipairs(modules) do
  require(module)
end
