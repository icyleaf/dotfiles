import QtQuick 2.15
import QtTest 1.3
import "../RouteDispatch.js" as RouteDispatch

TestCase {
  id: root
  name: "RouteDispatch"

  function result(extra) {
    var base = { status: "apply", workspaceId: 7, follow: false, monitorName: "eDP-1" }
    if (extra) for (var key in extra) base[key] = extra[key]
    return base
  }

  // The regression that matters: the workspace move must come AFTER the window
  // move. Moving a not-yet-existing workspace first fails ("Workspace not
  // found"), and because a failed dispatch does not abort the script, the window
  // then lands on the focused monitor instead of the binding's.
  function test_windowMovesBeforeWorkspace() {
    var script = RouteDispatch.buildRouteScript(result(), "0xabc", false)
    var windowAt = script.indexOf("window.move")
    var workspaceAt = script.indexOf("workspace.move")
    verify(windowAt !== -1, "window move must be present")
    verify(workspaceAt !== -1, "workspace move must be present")
    verify(windowAt < workspaceAt, "window must move before the workspace is relocated")
  }

  function test_workspaceIsPinnedToBindingMonitor() {
    var script = RouteDispatch.buildRouteScript(result({ monitorName: "DP-1" }), "0xabc", false)
    verify(script.indexOf('monitor = "DP-1"') !== -1)
  }

  function test_noMonitorMeansWindowMoveOnly() {
    var script = RouteDispatch.buildRouteScript(result({ monitorName: "" }), "0xabc", false)
    compare(script.indexOf("workspace.move"), -1)
    verify(script.indexOf("window.move") !== -1)
  }

  function test_missingMonitorNameDegradesLikeEmpty() {
    var script = RouteDispatch.buildRouteScript(result({ monitorName: undefined }), "0xabc", false)
    compare(script.indexOf("workspace.move"), -1)
  }

  function test_followOverrideIsHonoured() {
    verify(RouteDispatch.buildRouteScript(result(), "0xabc", true).indexOf("follow = true") !== -1)
    verify(RouteDispatch.buildRouteScript(result(), "0xabc", false).indexOf("follow = false") !== -1)
    verify(RouteDispatch.buildRouteScript(result(), "0xabc", undefined).indexOf("follow = false") !== -1)
  }

  function test_addressIsPrefixedAndQuoted() {
    var script = RouteDispatch.buildRouteScript(result(), "0xdeadbeef", false)
    verify(script.indexOf('window = "address:0xdeadbeef"') !== -1)
  }

  function test_quotesAreEscaped() {
    var script = RouteDispatch.buildRouteScript(result({ monitorName: 'we"ird' }), "0xabc", false)
    verify(script.indexOf('we\\"ird') !== -1)
  }

  function test_emptyResultYieldsEmptyScript() {
    compare(RouteDispatch.buildRouteScript(null, "0xabc", false), "")
    compare(RouteDispatch.buildRouteScript({}, "0xabc", false), "")
  }

  // A negative id means the window is on a scratchpad; the script must still
  // pull it out to the binding's target rather than bailing out.
  function test_specialWorkspaceSourceIsIrrelevant() {
    var script = RouteDispatch.buildRouteScript(result(), "0xabc", false)
    verify(script.indexOf('workspace = "7"') !== -1)
  }

  // ------------------------------------------- shared keybinding move path
  //
  // The Super+Shift+<n> bindings build the same script, so they inherit the fix.

  function test_buildMoveScriptAlsoOrdersWindowBeforeWorkspace() {
    var script = RouteDispatch.buildMoveScript(13, "DP-1", '"address:" .. w.address', false)
    verify(script.indexOf("window.move") < script.indexOf("workspace.move"))
  }

  function test_buildMoveScriptAcceptsLuaWindowExpression() {
    var script = RouteDispatch.buildMoveScript(13, "DP-1", '"address:" .. w.address', false)
    verify(script.indexOf('window = "address:" .. w.address') !== -1)
  }

  function test_buildMoveScriptWithoutMonitorSkipsWorkspaceMove() {
    var script = RouteDispatch.buildMoveScript(13, "", '"address:" .. w.address', false)
    compare(script.indexOf("workspace.move"), -1)
  }

  function test_buildMoveScriptRejectsMissingWorkspace() {
    compare(RouteDispatch.buildMoveScript(null, "DP-1", '"address:" .. w.address', false), "")
    compare(RouteDispatch.buildMoveScript(undefined, "DP-1", '"address:" .. w.address', false), "")
  }
}
