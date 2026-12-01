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
