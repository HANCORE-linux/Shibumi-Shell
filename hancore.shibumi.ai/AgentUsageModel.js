.pragma library

function finiteNumber(value, fallback) {
  var number = Number(value)
  return isFinite(number) ? number : fallback
}

function nonNegativeNumber(value) {
  return Math.max(0, finiteNumber(value, 0))
}

function boundedString(value, fallback) {
  var text = String(value === undefined || value === null
    ? fallback || "" : value)
  return text.length > 512 ? text.slice(0, 512) : text
}

function isPlainObject(value) {
  return value && typeof value === "object" && !Array.isArray(value)
}

function isNonNegativeRecordNumber(value) {
  return typeof value === "number" && isFinite(value) && value >= 0
    && Math.floor(value) === value && value <= 9007199254740991
}

function validOptionalString(record, key) {
  return record[key] === undefined || typeof record[key] === "string"
}

function validTimestamp(value) {
  if (typeof value !== "string") return false
  var match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d+)?(?:Z|[+-](\d{2}):(\d{2}))$/.exec(value)
  if (!match) return false
  var year = Number(match[1])
  var month = Number(match[2])
  var day = Number(match[3])
  var hour = Number(match[4])
  var minute = Number(match[5])
  var second = Number(match[6])
  var offsetHour = match[7] === undefined ? 0 : Number(match[7])
  var offsetMinute = match[8] === undefined ? 0 : Number(match[8])
  var daysInMonth = month >= 1 && month <= 12
    ? new Date(Date.UTC(year, month, 0)).getUTCDate() : 0
  return day >= 1 && day <= daysInMonth
    && hour <= 23 && minute <= 59 && second <= 59
    && offsetHour <= 23 && offsetMinute <= 59
    && isFinite(Date.parse(value))
}

function validRecordShape(record, expectedId) {
  if (!isPlainObject(record)
      || record.schemaVersion !== 1
      || typeof record.id !== "string"
      || record.id !== String(expectedId || "")
      || typeof record.name !== "string"
      || record.name.length === 0
      || typeof record.ready !== "boolean"
      || !validTimestamp(record.updatedAt)
      || !Array.isArray(record.limits)
      || (record.modelUsage !== undefined && !isPlainObject(record.modelUsage))
      || !validOptionalString(record, "tierLabel")
      || !validOptionalString(record, "usageStatusText")
      || !validOptionalString(record, "authHelpText")) return false
  var counters = ["todayPrompts", "todaySessions", "todayTotalTokens",
    "totalPrompts", "totalSessions", "activeDays"]
  for (var index = 0; index < counters.length; index++) {
    if (record[counters[index]] !== undefined
        && !isNonNegativeRecordNumber(record[counters[index]])) return false
  }
  return true
}

function hasDisplayData(record, limits) {
  // All-time counters establish that this fresh record represents an actually
  // used provider; all-time model rows do not imply current activity.
  return limits.length > 0
    || nonNegativeNumber(record.todayPrompts) > 0
    || nonNegativeNumber(record.todaySessions) > 0
    || nonNegativeNumber(record.totalPrompts) > 0
    || nonNegativeNumber(record.totalSessions) > 0
    || nonNegativeNumber(record.activeDays) > 0
    || (Array.isArray(record.accounts) && record.accounts.length > 0)
    || isPlainObject(record.balance)
    || (record.ready === true && boundedString(record.tierLabel, "") !== "")
}

function freshUpdatedAt(value, nowMs) {
  var updatedAt = boundedString(value, "")
  var updatedAtMs = Date.parse(updatedAt)
  if (updatedAt === "" || !validTimestamp(updatedAt)
      || !isFinite(updatedAtMs)) return ""
  var currentMs = finiteNumber(nowMs, Date.now())
  // Agent records are regenerated at least every few minutes. Keep a generous
  // full-day grace period for suspended systems, but never revive historical
  // files merely because they still contain all-time model totals.
  if (updatedAtMs < currentMs - 24 * 60 * 60 * 1000
      || updatedAtMs > currentMs) return ""
  return updatedAt
}

function limitSnapshot(limits, index) {
  var limit = index >= 0 && index < limits.length ? limits[index] : null
  if (!isPlainObject(limit)
      || typeof limit.label !== "string"
      || typeof limit.percent !== "number"
      || !isFinite(limit.percent) || limit.percent < 0 || limit.percent > 1
      || typeof limit.resetsAt !== "string"
      || (limit.resetsAt !== "" && !validTimestamp(limit.resetsAt)))
    return null
  return {
    label: boundedString(limit.label,
      index === 0 ? "Primary" : "Secondary"),
    percent: limit.percent,
    title: typeof limit.title === "string" ? boundedString(limit.title, "") : "",
    resetsAt: boundedString(limit.resetsAt, "")
  }
}

function accountsSnapshot(accounts) {
  var result = []
  if (!Array.isArray(accounts)) return result
  for (var i = 0; i < accounts.length; i++) {
    var account = accounts[i]
    if (!isPlainObject(account) || typeof account.active !== "boolean"
        || typeof account.label !== "string" || !Array.isArray(account.limits)
        || account.limits.length > 16) continue
    var limits = []
    for (var j = 0; j < account.limits.length; j++) {
      var limit = limitSnapshot(account.limits, j)
      if (!limit) break
      if (limits.length < 6) limits.push(limit)
    }
    if (j !== account.limits.length) continue
    // Never truncate an action target or accept a routing keyword as an id.
    var id = typeof account.id === "string" && /^[a-z0-9][a-z0-9-]{0,511}$/.test(account.id)
      && !/^(next|add|primary|claude|codex|grok)$/.test(account.id) ? account.id : ""
    result.push({id: id, active: account.active, label: boundedString(account.label, ""),
      plan: typeof account.plan === "string" ? boundedString(account.plan, "") : "",
      stale: account.stale === true, limits: limits})
  }
  return result
}

function parseRecord(raw, expectedId, nowMs, nonTabRecord) {
  var text = String(raw || "")
  if (text.length === 0 || text.length > 2 * 1024 * 1024) return null
  var record
  try {
    record = JSON.parse(text)
  } catch (_error) {
    return null
  }
  if (!validRecordShape(record, expectedId)) return null

  var updatedAt = freshUpdatedAt(record.updatedAt, nowMs)
  if (updatedAt === "") return null

  var rawLimits = record.limits
  if (rawLimits.length > 16) return null
  var limits = []
  for (var index = 0; index < rawLimits.length; index++) {
    var limit = limitSnapshot(rawLimits, index)
    if (!limit) return null
    if (limits.length < 6) limits.push(limit)
  }
  if (!hasDisplayData(record, limits)) {
    if (typeof nonTabRecord === "function") nonTabRecord(Date.parse(updatedAt))
    return null
  }
  if (!record.ready) limits = []

  var accounts = accountsSnapshot(record.accounts)
  // 4.6.1 omits accounts for a single login. Top-level limits/plan
  // describe the primary, not an addressable switch/remove target.
  if (record.accounts === undefined && (limits.length || (record.ready && record.tierLabel)))
    accounts.push({id: "", active: true, label: "Main", plan: boundedString(record.tierLabel, ""),
      stale: !record.ready, limits: limits})
  var primary = limits.length > 0 ? limits[0] : null
  var secondary = limits.length > 1 ? limits[1] : null
  return {
    providerId: boundedString(record.id, ""),
    providerName: boundedString(record.name, record.id),
    ready: record.ready === true,
    limits: limits,
    accounts: accounts,
    recentDays: (Array.isArray(record.recentDays) ? record.recentDays : [])
      .filter(day => isPlainObject(day) && typeof day.date === "string" && validTimestamp(day.date + "T00:00:00Z")
        && isNonNegativeRecordNumber(day.messageCount))
      .map(day => ({ date: day.date, messageCount: day.messageCount }))
      .sort((a, b) => a.date.localeCompare(b.date)).slice(-7),
    modelUsage: record.modelUsage || {},
    rateLimitPercent: primary ? primary.percent : -1,
    rateLimitLabel: primary ? primary.label : "",
    rateLimitResetAt: primary ? primary.resetsAt : "",
    secondaryRateLimitPercent: secondary ? secondary.percent : -1,
    secondaryRateLimitLabel: secondary ? secondary.label : "",
    secondaryRateLimitResetAt: secondary ? secondary.resetsAt : "",
    todayTotalTokens: nonNegativeNumber(record.todayTotalTokens),
    todayPrompts: nonNegativeNumber(record.todayPrompts),
    todaySessions: nonNegativeNumber(record.todaySessions),
    totalPrompts: nonNegativeNumber(record.totalPrompts),
    totalSessions: nonNegativeNumber(record.totalSessions),
    activeDays: nonNegativeNumber(record.activeDays),
    windowTokens: 0,
    hourlyTokens: 0,
    // The service formats modelUsage separately as all-time aggregates.
    models: [],
    tierLabel: boundedString(record.tierLabel, ""),
    usageStatusText: boundedString(record.usageStatusText, ""),
    authHelpText: boundedString(record.authHelpText, ""),
    latestModel: "",
    updatedAt: updatedAt,
    updatedAtMs: Date.parse(updatedAt),
    expiresAtMs: Date.parse(updatedAt) + 24 * 60 * 60 * 1000,
    refreshing: false,
    backend: "omarchy.agents"
  }
}
