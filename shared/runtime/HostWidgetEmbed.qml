import QtQuick
import QtQml.Models
import Qt.labs.folderlistmodel
import Quickshell.Io

// Local host handles stay untyped until Loader's setter. Metadata-only host
// registrations resolve their manifest entry point without placing a widget.
QtObject {
  id: root
  property var bar: null
  property var shell: null
  property var registry: null
  property bool registryOnly: false
  property bool shuttingDown: false
  property var loads: []
  property var widgetIds: []
  property Component manifestReader: Component { FileView { preload: false; blockLoading: true; printErrors: false } }
  readonly property var lazyRegistry: registry || (bar && "barWidgetRegistry" in bar ? bar.barWidgetRegistry : null)
  readonly property string lazyIdsKey: JSON.stringify(widgetIds.filter(id => {
    const entry = lazyRegistry && lazyRegistry.widgets ? lazyRegistry.widgets[id] : null
    return entry && !componentHandle(entry.component) && entry.metadata
      && entry.metadata.pluginId === id && String(entry.metadata.sourceDir || "").startsWith("/")
  }))
  property Instantiator lazySources: Instantiator {
    model: JSON.parse(root.lazyIdsKey)
    delegate: FolderListModel {
      required property string modelData
      property string source: ""
      readonly property var entry: root.lazyRegistry && root.lazyRegistry.widgets ? root.lazyRegistry.widgets[modelData] : null
      readonly property var metadata: entry && !root.componentHandle(entry.component)
        && entry.metadata && entry.metadata.pluginId === modelData ? entry.metadata : null
      readonly property string sourceDirectory: metadata ? String(metadata.sourceDir || "").replace(/\/+/g, "/").replace(/\/$/, "") : ""
      folder: sourceDirectory ? root.fileUrl(sourceDirectory) : ""
      nameFilters: ["manifest.json", "*.manifest.json"]
      showDirs: false
      function refresh() {
        if (!metadata || status !== FolderListModel.Ready || !String(folder)) { source = ""; return }
        const matches = [], directory = sourceDirectory
        for (let i = 0; i < count; i++) {
          const path = get(i, "filePath")
          if (path.slice(0, path.lastIndexOf("/")) !== directory) { source = ""; return }
          const file = root.manifestReader.createObject(null, { path: path })
          try {
            const manifest = JSON.parse(file.text())
            if (manifest.id === modelData && Array.isArray(manifest.kinds)
                && manifest.kinds.indexOf("bar-widget") >= 0) matches.push(manifest.entryPoints.barWidget)
          } catch (error) {} finally { file.destroy() }
        }
        const ep = matches.length === 1 ? matches[0] : null
        if (typeof ep !== "string" || !ep || ep.startsWith("/") || /\.\./.test(ep) || /[\\\x00-\x1f]/.test(ep)) {
          source = ""
          console.warn("Shibumi could not resolve embedded widget " + modelData + ": missing, ambiguous or invalid manifest entry point")
          return
        }
        source = root.fileUrl(sourceDirectory + "/" + ep)
      }
      onSourceDirectoryChanged: refresh()
      onStatusChanged: refresh()
      onCountChanged: refresh()
    }
  }
  function fileUrl(path) { return "file://" + String(path).split("/").map(encodeURIComponent).join("/") }
  function lazySource(id) {
    for (let i = 0; i < lazySources.count; i++) {
      const item = lazySources.objectAt(i)
      if (item && item.modelData === id && item.metadata) return item.source
    }
    return ""
  }

  function componentHandle(value) {
    try { return value && value instanceof Component ? value : null }
    catch (error) { return null }
  }

  function registryComponent(view, id) {
    if (view) void(view.revision)
    const entry = view && view.widgets ? view.widgets[String(id || "")] : null
    return componentHandle(entry ? entry.component : null)
  }

  function resolveComponent(owner, id) {
    // An explicitly injected service snapshot precedes legacy Bar lookups.
    const injected = registryComponent(registry, id)
    if (injected || registryOnly) return injected
    if (bar) {
      if (owner && typeof bar.registeredEmbeddedWidgetComponent === "function")
        return componentHandle(bar.registeredEmbeddedWidgetComponent(owner, id))
      if (typeof bar.registeredWidgetComponent === "function")
        return componentHandle(bar.registeredWidgetComponent(id))
    }
    return registryComponent(bar && "barWidgetRegistry" in bar ? bar.barWidgetRegistry : null, id)
  }

  function resolveSource(id) {
    if (registryOnly) return lazySource(id)
    if (bar && typeof bar.registeredWidgetSource === "function")
      return bar.registeredWidgetSource(id) || lazySource(id)
    const host = shell || (bar && "shell" in bar ? bar.shell : null)
    const view = host && "pluginRegistry" in host ? host.pluginRegistry : null
    const manifest = view && view.installedPlugins ? view.installedPlugins[String(id || "")] : null
    return (view && typeof view.entryPointUrl === "function" ? view.entryPointUrl(manifest, "barWidget") : "") || lazySource(id)
  }

  function clearLoader(loader) {
    loader.sourceComponent = null
    loader.source = ""
  }

  function releaseLoader(loader) { loads = loads.filter(record => record.loader !== loader) }

  function revoke() {
    const previous = loads
    loads = []
    for (const record of previous) clearLoader(record.loader)
  }

  function shutdown() {
    shuttingDown = true
    // Destroy children while their injected host facade is still valid.
    for (const record of loads)
      if (record.loader.item !== null) record.loader.active = false
    revoke()
  }

  function syncLoader(loader, handle, source, args, owner) {
    if (shuttingDown || !loader) return false
    const component = componentHandle(handle)
    const url = component ? "" : String(source || "")
    let record = loads.find(value => value.loader === loader)
    if (!record || record.owner !== owner || record.component !== component || record.url !== url) {
      loads = loads.filter(value => value.loader !== loader)
      clearLoader(loader)
      record = {loader: loader, owner: owner, component: component, url: url, attempts: 0}
      loads = loads.concat([record])
    }
    if (!owner || (!component && !url)) return false
    if (loader.item !== null) return true
    // Reuse only existing consumer wakeups. Exhaustion cannot create a loop;
    // a new owner or source begins a new bounded submission sequence.
    if (loader.status === Loader.Loading || record.attempts >= 10) return false
    record.attempts++
    clearLoader(loader)
    if (shuttingDown || loads.indexOf(record) < 0) return false
    if (component) loader.sourceComponent = component
    else loader.setSource(url, args)
    return loader.item !== null
  }

}
