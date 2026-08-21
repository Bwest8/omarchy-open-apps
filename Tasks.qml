import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "TasksModel.js" as TasksModel

BarWidget {
  id: root
  moduleName: "io.github.bwest8.open-apps"

  readonly property var appLibrary: bar && bar.shell ? bar.shell.appLibrary : null
  readonly property bool groupByApp: setting("groupByApp", true) !== false
  readonly property bool showDialogs: setting("showDialogs", false) === true
  readonly property var hiddenAppIds: settings && settings.hiddenAppIds instanceof Array ? settings.hiddenAppIds : []
  readonly property int iconExtent: Style.bar.iconSlot
  readonly property int iconCanvas: Style.bar.iconCanvas
  readonly property int previewHeight: Style.space(132)
  readonly property int menuWidth: Style.space(280)

  property var apps: []
  property bool menuOpen: false
  property var menuApp: null
  property var menuAnchor: null

  readonly property color foreground: bar ? bar.foreground : Color.foreground
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  function lookupEntry(appId) {
    var id = String(appId || "")
    if (!id) return null
    var entry = DesktopEntries.byId(id)
    if (entry) return entry
    entry = DesktopEntries.byId(id.toLowerCase())
    if (entry) return entry
    return DesktopEntries.heuristicLookup(id)
  }

  function appName(appId, entry) {
    if (entry && entry.name) return String(entry.name)
    return String(appId || "Application")
  }

  function iconSource(appId, entry) {
    var icon = (entry && entry.icon) ? String(entry.icon) : String(appId || "")
    if (root.appLibrary) return root.appLibrary.iconSource(icon)
    if (!icon) return Quickshell.iconPath("application-x-executable", true)
    var themed = Quickshell.iconPath(icon, true)
    return themed.length > 0 ? themed : Quickshell.iconPath("application-x-executable", true)
  }

  function rebuild() {
    var values = []
    try { values = ToplevelManager.toplevels.values } catch (e) { values = [] }
    var groups = TasksModel.collect(values, {
      groupByApp: root.groupByApp,
      showDialogs: root.showDialogs,
      hiddenAppIds: root.hiddenAppIds
    })
    var rows = []
    for (var i = 0; i < groups.length; i++) {
      var group = groups[i]
      var entry = root.lookupEntry(group.appId)
      rows.push({
        key: group.key,
        appId: group.appId,
        windows: group.windows,
        name: root.appName(group.appId, entry),
        icon: root.iconSource(group.appId, entry),
        activated: TasksModel.isActivated(group),
        count: group.windows.length
      })
    }
    root.apps = rows
    if (!root.menuOpen) return
    var next = TasksModel.findGroup(rows, root.menuApp ? root.menuApp.key : "")
    if (next) root.menuApp = next
    else root.close()
  }

  function openMenu(app, anchor) {
    if (!app) return
    if (root.bar && anchor) root.bar.hideTooltip(anchor)
    root.menuApp = app
    root.menuAnchor = anchor
    // Open after the right-click is finished. Starting HyprlandFocusGrab
    // during the press makes the same click dismiss the popup immediately.
    openMenuTimer.restart()
  }

  function close() {
    openMenuTimer.stop()
    root.menuOpen = false
  }

  Timer {
    id: openMenuTimer
    interval: 1
    repeat: false
    onTriggered: root.menuOpen = root.menuApp !== null
  }

  implicitWidth: visible ? (root.vertical ? root.barSize : list.implicitWidth) : 0
  implicitHeight: visible ? (root.vertical ? list.implicitHeight : root.barSize) : 0
  visible: apps.length > 0
  clip: false

  Connections {
    target: ToplevelManager.toplevels
    function onValuesChanged() { root.rebuild() }
  }

  Connections {
    target: ToplevelManager
    function onActiveToplevelChanged() { root.rebuild() }
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.rebuild() }
  }

  Connections {
    target: root.appLibrary
    function onAppsChanged() { root.rebuild() }
  }

  Component.onCompleted: {
    if (root.appLibrary) root.appLibrary.refreshIcons()
    root.rebuild()
  }

  Grid {
    id: list
    anchors.centerIn: parent
    columns: root.vertical ? 1 : Math.max(1, root.apps.length)
    rows: root.vertical ? Math.max(1, root.apps.length) : 1
    columnSpacing: 0
    rowSpacing: 0

    Repeater {
      model: root.apps

      Item {
        id: appItem
        required property var modelData
        required property int index

        readonly property bool activated: modelData.activated
        readonly property string tooltip: TasksModel.tooltip(modelData, modelData.name)

        implicitWidth: root.iconExtent
        implicitHeight: root.iconExtent

        Rectangle {
          anchors.fill: parent
          radius: Style.cornerRadius
          color: mouseArea.containsMouse
            ? Style.hoverFillFor(root.foreground, Color.accent)
            : "transparent"
        }

        Image {
          id: appIcon
          anchors.centerIn: parent
          width: root.iconCanvas
          height: root.iconCanvas
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          source: appItem.modelData.icon
          sourceSize.width: Math.round(Math.min(width, height) * Screen.devicePixelRatio)
          sourceSize.height: Math.round(Math.min(width, height) * Screen.devicePixelRatio)
          opacity: appItem.activated ? 1 : 0.82
        }

        Rectangle {
          visible: appItem.activated
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          anchors.bottomMargin: 2
          width: Math.max(8, root.iconCanvas - 4)
          height: 2
          radius: Style.cornerRadius
          color: root.bar ? root.bar.urgent : Color.urgent
        }

        MouseArea {
          id: mouseArea
          anchors.fill: parent
          hoverEnabled: true
          preventStealing: true
          acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
          cursorShape: Qt.PointingHandCursor
          onEntered: if (root.bar && !root.menuOpen) root.bar.showTooltip(appItem, appItem.tooltip)
          onExited: if (root.bar) root.bar.hideTooltip(appItem)
          onPressed: function(mouse) {
            if (mouse.button === Qt.RightButton) {
              root.openMenu(appItem.modelData, appItem)
              mouse.accepted = true
            }
          }
          onReleased: function(mouse) {
            if (mouse.button === Qt.RightButton) mouse.accepted = true
          }
          onClicked: function(mouse) {
            if (mouse.button === Qt.RightButton) {
              mouse.accepted = true
              return
            }
            if (mouse.button === Qt.MiddleButton) {
              TasksModel.closeFocused(appItem.modelData)
              return
            }
            root.close()
            TasksModel.focusWindow(appItem.modelData)
          }
        }
      }
    }
  }

  PopupCard {
    id: menuPopup
    anchorItem: root.menuAnchor || root
    owner: root
    bar: root.bar
    open: root.menuOpen
    padding: Style.spacing.popupPadding
    contentWidth: menuPopup.fittedContentWidth(root.menuWidth)
    contentHeight: menuPopup.fittedContentHeight(menuColumn.implicitHeight, Style.space(520))

    readonly property var menuApp: root.menuApp
    readonly property var menuWindows: menuApp && menuApp.windows ? menuApp.windows : []
    readonly property string menuName: menuApp && menuApp.name ? String(menuApp.name) : "Application"
    readonly property string menuIcon: menuApp && menuApp.icon ? String(menuApp.icon) : ""
    readonly property int windowCount: menuWindows.length

    Column {
      id: menuColumn
      width: parent.width
      spacing: Style.spacing.rowGap

      Item {
        width: menuColumn.width
        implicitHeight: Style.spacing.popupRowHeight

        Image {
          id: menuAppIcon
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          width: Style.space(16)
          height: Style.space(16)
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          source: menuPopup.menuIcon
          sourceSize.width: Math.round(width * Screen.devicePixelRatio)
          sourceSize.height: Math.round(height * Screen.devicePixelRatio)
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: menuAppIcon.right
          anchors.leftMargin: Style.spacing.controlGap
          anchors.right: parent.right
          text: menuPopup.menuName
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          font.bold: true
          elide: Text.ElideRight
        }
      }

      Repeater {
        model: menuPopup.menuWindows

        Column {
          id: windowCard
          required property var modelData
          required property int index

          readonly property string title: TasksModel.windowTitle(modelData, menuPopup.menuName)
          readonly property bool activated: !!(modelData && modelData.activated)

          width: menuColumn.width
          spacing: Style.spacing.labelGap

          Rectangle {
            id: previewFrame
            width: parent.width
            height: root.previewHeight
            color: Color.background
            radius: Style.cornerRadius
            border.width: 1
            border.color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.45)
            clip: true

            ScreencopyView {
              id: shot
              anchors.fill: parent
              anchors.margins: 1
              captureSource: root.menuOpen ? windowCard.modelData : null
              live: root.menuOpen
              paintCursor: false
              constraintSize: Qt.size(previewFrame.width - 2, previewFrame.height - 2)
            }

            Image {
              anchors.centerIn: parent
              width: Style.space(28)
              height: Style.space(28)
              visible: !shot.hasContent
              fillMode: Image.PreserveAspectFit
              asynchronous: true
              source: menuPopup.menuIcon
              opacity: 0.7
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                TasksModel.activateWindow(windowCard.modelData)
                root.close()
              }
            }
          }

          Item {
            width: parent.width
            implicitHeight: Style.spacing.popupRowHeight

            Rectangle {
              anchors.fill: parent
              radius: Style.cornerRadius
              color: titleMouse.containsMouse
                ? Style.hoverFillFor(root.foreground, Color.accent)
                : "transparent"
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              width: Style.space(22)
              horizontalAlignment: Text.AlignHCenter
              text: windowCard.activated ? "\uf00c" : ""
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.leftMargin: Style.space(28)
              anchors.right: windowCloseBtn.left
              anchors.rightMargin: Style.space(6)
              text: windowCard.title
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              elide: Text.ElideRight
            }

            Item {
              id: windowCloseBtn
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right
              width: Style.space(28)
              height: parent.height

              Rectangle {
                anchors.fill: parent
                anchors.margins: Style.space(4)
                radius: Style.cornerRadius
                color: closeMouse.containsMouse
                  ? Style.hoverFillFor(root.foreground, Color.accent)
                  : "transparent"
              }

              Text {
                anchors.centerIn: parent
                text: "\uf00d"
                color: root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                opacity: closeMouse.containsMouse ? 1 : 0.7
              }

              MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: TasksModel.closeWindow(windowCard.modelData)
              }
            }

            MouseArea {
              id: titleMouse
              anchors.fill: parent
              anchors.rightMargin: windowCloseBtn.width
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                TasksModel.activateWindow(windowCard.modelData)
                root.close()
              }
            }
          }
        }
      }

      Item {
        width: menuColumn.width
        implicitHeight: Style.spacing.popupRowHeight

        readonly property string label: menuPopup.windowCount > 1 ? "Close all windows" : "Close window"

        Rectangle {
          anchors.fill: parent
          radius: Style.cornerRadius
          color: closeActionMouse.containsMouse
            ? Style.hoverFillFor(root.foreground, Color.accent)
            : "transparent"
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.right: parent.right
          text: parent.label
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        MouseArea {
          id: closeActionMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (menuPopup.windowCount > 1) TasksModel.closeAll(menuPopup.menuApp)
            else TasksModel.closeFocused(menuPopup.menuApp)
            root.close()
          }
        }
      }
    }
  }
}
