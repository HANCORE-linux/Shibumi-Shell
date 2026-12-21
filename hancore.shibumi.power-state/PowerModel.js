.pragma library

function clampPercent(value) {
  var number = Number(value)
  if (!isFinite(number)) return 0
  if (number >= 0 && number <= 1) number *= 100
  return Math.max(0, Math.min(100, Math.round(number)))
}

function parseKeyValue(raw) {
  var result = {}
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var tab = lines[i].indexOf("\t")
    if (tab <= 0) continue
    var key = lines[i].substring(0, tab).trim()
    if (!/^[a-z][a-z0-9-]*$/.test(key)) continue
    result[key] = lines[i].substring(tab + 1).trim()
  }
  return result
}

// Kernel pack quantities are micro-units, except temp (tenths °C) and the
// end threshold (%). Never combine charge and energy in the same estimate.
function packDetails(info, charging) {
  function positive(key) {
    var n = Number(info[key])
    return isFinite(n) && n > 0 ? n : NaN
  }
  function decimal(n) { return n > 0 && n < 0.05 ? "<0.1" : String(Number(n.toFixed(1))) }
  var now = positive("energy-now"), full = positive("energy-full")
  var volts = positive("voltage-now") / 1e6
  var current = Math.abs(Number(info["current-now"]))
  var amps = isFinite(current) && current ? current / 1e6 : NaN
  var power = positive("power-now") || volts * current
  var temp = Number(info.temp)
  var threshold = String(info.threshold || "")
  var helperEnd = Number(threshold.split("-").pop().replace("%", ""))
  var end = Number(info["charge-control-end-threshold"] ?? helperEnd)
  var limit = end > 0 && end < 100 ? end : 0
  var hours = (full * limit / 100 - now) / power
  if (!isFinite(hours))
    hours = (positive("charge-full") * limit / 100 - positive("charge-now")) / current
  return {
    limit: limit,
    threshold: !limit ? "" : helperEnd === limit ? threshold : limit + "%",
    eta: charging && limit && hours > 0 && isFinite(hours) ? duration(Math.ceil(hours * 60) * 60, true) : "",
    partial: !!now && !full,
    energy: now ? decimal(now / 1e6) + (full ? " / " + decimal(full / 1e6) : "") + " Wh" : "",
    size: full ? decimal(full / 1e6) + " Wh" : parseFloat(info.size) > 0 ? info.size : "",
    electrical: [volts ? decimal(volts) + " V" : "", amps ? decimal(amps) + " A" : ""].filter(Boolean).join(" · "),
    temperature: isFinite(temp) && temp !== 0 ? decimal(temp / 10) + " °C" : ""
  }
}

function parseProfiles(raw) {
  var profiles = []
  var activeProfile = ""
  var seen = {}
  var lines = String(raw || "").split("\n")
  for (var i = 0; i < lines.length; i++) {
    var parts = lines[i].trim().split("\t")
    var profile = String(parts[0] || "").trim()
    if (!/^[a-z0-9][a-z0-9-]{0,63}$/.test(profile) || seen[profile]) continue
    seen[profile] = true
    profiles.push(profile)
    if (parts.length > 1 && parts[1].trim() === "1") activeProfile = profile
  }
  return { profiles: profiles, activeProfile: activeProfile }
}

function profileLabel(profile) {
  var value = String(profile || "")
  if (value === "power-saver") return "Power Saver"
  if (value === "balanced") return "Balanced"
  if (value === "performance") return "Performance"
  return value.split("-").map(function(part) {
    return part ? part.charAt(0).toUpperCase() + part.slice(1) : ""
  }).join(" ")
}

function profileShortName(profile) {
  if (profile === "power-saver") return "SAV"
  if (profile === "performance") return "PRF"
  if (profile === "balanced") return "BAL"
  return String(profile || "---").substring(0, 3).toUpperCase()
}

function duration(seconds, expanded) {
  var total = Math.max(0, Math.round(Number(seconds) || 0))
  if (total <= 0) return ""
  var hours = Math.floor(total / 3600)
  var minutes = Math.floor((total % 3600) / 60)
  if (expanded) return (hours > 0 ? hours + " h " : "") + minutes + " min"
  return hours > 0 ? hours + "h " + minutes + "m" : minutes + "m"
}
