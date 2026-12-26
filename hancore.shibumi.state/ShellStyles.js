.pragma library
var families = {
  "v1": {"family":"v1", "axis":"horizontal", "connected":false, "styles":["shibumi"]},
  "v2": {"family":"v2", "axis":"horizontal", "connected":true, "styles":["full","fit","dock","notch"]},
  "v3": {"family":"v3", "axis":"side", "connected":false, "styles":["light","paper"]}
}
function lookup(style) {
  for (var key in families)
    if (families[key].styles.indexOf(style) >= 0) return families[key]
  return null
}
