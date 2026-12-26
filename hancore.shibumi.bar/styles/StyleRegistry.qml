import QtQml

QtObject {
  id: root

  property string requestedId: "shibumi"
  property string family: "v1"
  property string sideStyle: "light"
  readonly property var availableIds: ["shibumi", "light", "paper"]
  readonly property string resolvedId: family === "v3" ? sideStyle : "shibumi"
  readonly property url source: sourceFor(resolvedId)
  readonly property bool fallbackUsed: !hasStyle(requestedId)

  function normalizeId(value) {
    return String(value || "").trim().toLowerCase()
  }

  function hasStyle(value) {
    return availableIds.indexOf(normalizeId(value)) !== -1
  }

  function displayName(value) {
    switch (normalizeId(value)) {
    case "paper": return "Paper"
    case "light": return "Light"
    case "shibumi": return "Shibumi"
    default: return ""
    }
  }

  function sourceFor(value) {
    switch (normalizeId(value)) {
    case "paper":
    case "light": return Qt.resolvedUrl("light/Style.qml")
    case "shibumi": return Qt.resolvedUrl("shibumi/Style.qml")
    default: return ""
    }
  }
}
