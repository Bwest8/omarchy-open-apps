function collect(values, options) {
  var groupByApp = !options || options.groupByApp !== false
  var showDialogs = options && options.showDialogs === true
  var hidden = {}
  var hiddenList = options && options.hiddenAppIds
  if (Array.isArray(hiddenList)) {
    for (var h = 0; h < hiddenList.length; h++) hidden[String(hiddenList[h] || "").toLowerCase()] = true
  }

  var groups = []
  var indexByKey = {}

  for (var i = 0; i < values.length; i++) {
    var toplevel = values[i]
    if (!toplevel) continue
    if (!showDialogs && toplevel.parent) continue

    var appId = String(toplevel.appId || "").trim()
    if (!appId) continue
    if (hidden[appId.toLowerCase()]) continue

    var key = groupByApp ? appId.toLowerCase() : appId.toLowerCase() + "#" + i
    var group = indexByKey[key]
    if (!group) {
      group = { key: key, appId: appId, windows: [] }
      indexByKey[key] = group
      groups.push(group)
    }
    group.windows.push(toplevel)
  }

  return groups
}

function isActivated(group) {
  if (!group || !group.windows) return false
  for (var i = 0; i < group.windows.length; i++) {
    if (group.windows[i] && group.windows[i].activated) return true
  }
  return false
}

function focusWindow(group) {
  if (!group || !group.windows || group.windows.length === 0) return
  var windows = group.windows
  var active = -1
  for (var i = 0; i < windows.length; i++) {
    if (windows[i] && windows[i].activated) {
      active = i
      break
    }
  }
  if (active >= 0 && windows.length > 1) {
    var next = windows[(active + 1) % windows.length]
    if (next) next.activate()
    return
  }
  if (windows[0]) windows[0].activate()
}

function closeFocused(group) {
  if (!group || !group.windows) return
  for (var i = 0; i < group.windows.length; i++) {
    if (group.windows[i] && group.windows[i].activated) {
      group.windows[i].close()
      return
    }
  }
  if (group.windows[0]) group.windows[0].close()
}

function closeAll(group) {
  if (!group || !group.windows) return
  var windows = group.windows.slice()
  for (var i = 0; i < windows.length; i++) {
    if (windows[i]) windows[i].close()
  }
}

function closeWindow(toplevel) {
  if (toplevel) toplevel.close()
}

function activateWindow(toplevel) {
  if (toplevel) toplevel.activate()
}

function windowTitle(toplevel, fallback) {
  var title = toplevel ? String(toplevel.title || "").trim() : ""
  return title || fallback || "Untitled"
}

function findGroup(apps, key) {
  var want = String(key || "")
  if (!want || !apps) return null
  for (var i = 0; i < apps.length; i++) {
    if (apps[i] && apps[i].key === want) return apps[i]
  }
  return null
}

function tooltip(group, name) {
  var label = String(name || (group && group.appId) || "Application")
  if (!group || !group.windows) return label

  var titles = []
  for (var i = 0; i < group.windows.length; i++) {
    var toplevel = group.windows[i]
    var title = toplevel ? String(toplevel.title || "").trim() : ""
    if (title) titles.push(title)
  }

  if (titles.length === 1) return label + "\n" + titles[0]
  if (titles.length > 1) return label + " (" + titles.length + ")\n" + titles.join("\n")
  return label
}

if (typeof module !== "undefined") {
  module.exports = {
    collect: collect,
    isActivated: isActivated,
    focusWindow: focusWindow,
    closeFocused: closeFocused,
    closeAll: closeAll,
    closeWindow: closeWindow,
    activateWindow: activateWindow,
    windowTitle: windowTitle,
    findGroup: findGroup,
    tooltip: tooltip
  }
}
