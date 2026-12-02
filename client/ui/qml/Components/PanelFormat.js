.pragma library

const bytesInGigabyte = 1073741824
const millisecondsInDay = 86400000

function gigabytes(bytes, locale) {
    return Number((bytes || 0) / bytesInGigabyte).toLocaleString(locale, 'f', 1) + " GB"
}

function usageFraction(traffic) {
    if (!traffic || !traffic.limit_bytes) {
        return 0
    }
    return Math.min(1, traffic.used_bytes / traffic.limit_bytes)
}

function daysLeft(isoDate) {
    if (!isoDate) {
        return -1
    }
    return Math.max(0, Math.ceil((Date.parse(isoDate) - Date.now()) / millisecondsInDay))
}

function platformIcon(platform) {
    return platform === "android" || platform === "ios" ? "qrc:/images/controls/smartphone.svg"
                                                         : "qrc:/images/controls/monitor.svg"
}

function findService(servers, serviceId) {
    for (let i = 0; i < (servers || []).length; ++i) {
        const services = servers[i].services || []
        for (let j = 0; j < services.length; ++j) {
            if (services[j].id === serviceId) {
                return { server: servers[i], service: services[j] }
            }
        }
    }
    return null
}

function protocolFamily(protocol) {
    switch (protocol) {
    case "wireguard":
    case "amneziawg": return "WireGuard"
    case "openvpn": return "OpenVPN"
    default: return "V2Ray"
    }
}

function flagCode(countryCode) {
    const code = (countryCode || "").toUpperCase()
    return code === "XX" ? "" : code
}

function platformName(platform) {
    switch (platform) {
    case "android": return "Android"
    case "ios": return "iOS"
    case "windows": return "Windows"
    case "macos": return "macOS"
    case "linux": return "Linux"
    default: return platform || ""
    }
}

function formatRate(bytesPerSecond) {
    const bits = (bytesPerSecond || 0) * 8
    if (bits >= 1e9) {
        return { value: (bits / 1e9).toFixed(1), unit: "Gb/s" }
    }
    if (bits >= 1e6) {
        return { value: (bits / 1e6).toFixed(1), unit: "Mb/s" }
    }
    return { value: Math.round(bits / 1e3).toString(), unit: "Kb/s" }
}

function formatBytes(bytes) {
    const value = bytes || 0
    if (value >= bytesInGigabyte) {
        return (value / bytesInGigabyte).toFixed(2) + " GB"
    }
    if (value >= 1048576) {
        return (value / 1048576).toFixed(1) + " MB"
    }
    if (value >= 1024) {
        return Math.round(value / 1024) + " KB"
    }
    return value + " B"
}

function formatDuration(milliseconds) {
    const totalSeconds = Math.max(0, Math.floor(milliseconds / 1000))
    const pad = n => (n < 10 ? "0" : "") + n
    return pad(Math.floor(totalSeconds / 3600)) + ":" + pad(Math.floor(totalSeconds % 3600 / 60)) + ":" + pad(totalSeconds % 60)
}

function handshakeAgeSeconds(epochSeconds, nowMilliseconds) {
    if (!epochSeconds) {
        return -1
    }
    return Math.max(0, Math.floor(nowMilliseconds / 1000 - epochSeconds))
}

function telegramHandle(url) {
    const match = /^(?:https?:\/\/)?(?:t|telegram)\.me\/([A-Za-z0-9_]{4,})\/?(?:[?#].*)?$/.exec((url || "").trim())
    return match ? "@" + match[1] : ""
}

function formatToman(amount) {
    const digits = Math.round(amount || 0).toString()
    let result = ""
    for (let i = 0; i < digits.length; ++i) {
        if (i > 0 && (digits.length - i) % 3 === 0) {
            result += ","
        }
        result += digits[i]
    }
    return result
}

function formatCardNumber(number) {
    return (number || "").replace(/\D/g, "").replace(/(.{4})(?=.)/g, "$1 ")
}
