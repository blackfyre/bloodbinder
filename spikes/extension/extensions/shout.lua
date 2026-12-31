-- A template function in Lua. It runs inside the generator, in a sandbox.
function shout(text)
  return string.upper(text) .. "!"
end
function spin()
  while true do end
end
function reach()
  return tostring(io) .. " " .. tostring(os) .. " " .. tostring(require) .. " " .. tostring(loadfile)
end
