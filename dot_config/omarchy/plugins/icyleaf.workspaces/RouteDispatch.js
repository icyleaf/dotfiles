.pragma library

// Route dispatch script generation — the pure seam between a resolved binding
// (or a keybinding's slot) and the Lua Hyprland executes for it.
//
// Why this is its own module: the ordering of the dispatchers is load-bearing
// and was wrong. `hl.dsp.workspace.move` fails with "Workspace not found" when
// the target workspace does not exist yet, and a failing dispatch does not stop
// the statements after it. Moving the workspace first therefore left the
// following `window.move` to create the workspace on whichever monitor held
// focus, so a window bound to another display opened on the active one instead.
//
// Correct order: move the window first (which creates the workspace wherever it
// has to), then move the workspace to the binding's monitor. The workspace now
// exists, the move succeeds, and it carries its window along. When the
// workspace already exists on the target monitor the second step is a no-op.

function quote(value) {
  return "\"" + String(value)
    .replace(/\\/g, "\\\\")
    .replace(/"/g, "\\\"")
    .replace(/\n/g, "\\n")
    .replace(/\r/g, "\\r")
    + "\""
}

function followFlag(follow) {
  return follow === true ? "true" : "false"
}

// Lua window selector for a concrete Hyprland address.
function addressSelector(address) {
  return quote("address:" + String(address))
}

// Build the Lua body that moves the window selected by `windowExpr` (a ready Lua
// expression, e.g. addressSelector(...) or `"address:" .. w.address`) to
// `workspaceId`, pinning that workspace to `monitorName` when one is given.
//
// Window first, workspace second — see the header comment for why.
function buildMoveScript(workspaceId, monitorName, windowExpr, follow) {
  if (workspaceId === undefined || workspaceId === null || windowExpr === undefined) return ""

  var workspace = quote(String(workspaceId))
  var moveWindow = "hl.dispatch(hl.dsp.window.move({ workspace = " + workspace
    + ", window = " + windowExpr + ", follow = " + followFlag(follow) + " }))"

  var monitor = monitorName === undefined || monitorName === null ? "" : String(monitorName)
  if (monitor === "") return moveWindow

  return moveWindow + "; "
    + "hl.dispatch(hl.dsp.workspace.move({ workspace = " + workspace
    + ", monitor = " + quote(monitor) + " }))"
}

// Convenience wrapper for a routing result (BindingModel "apply") and a window
// address. Returns "" for anything that is not a usable target.
function buildRouteScript(result, address, follow) {
  if (!result || result.workspaceId === undefined || result.workspaceId === null) return ""
  return buildMoveScript(result.workspaceId, result.monitorName, addressSelector(address), follow)
}
