#include "panelAccountController.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QSysInfo>
#include <QUrl>
#include <QUrlQuery>
#include <QVersionNumber>

#include "core/repositories/secureAppSettingsRepository.h"
#include "version.h"

namespace
{
    const QString appConfigKey = QStringLiteral("appConfig");
    const QString loginQrScheme = QStringLiteral("romavpn");
    const QString loginQrHost = QStringLiteral("login");

    namespace key
    {
        constexpr QLatin1String username("username");
        constexpr QLatin1String password("password");
        constexpr QLatin1String code("code");
        constexpr QLatin1String device("device");
        constexpr QLatin1String replaceDeviceId("replace_device_id");
        constexpr QLatin1String id("id");
        constexpr QLatin1String name("name");
        constexpr QLatin1String platform("platform");
        constexpr QLatin1String osVersion("os_version");
        constexpr QLatin1String appVersion("app_version");
        constexpr QLatin1String apiEndpoints("api_endpoints");
        constexpr QLatin1String minAppVersion("min_app_version");
        constexpr QLatin1String latestAppVersion("latest_app_version");
        constexpr QLatin1String update("update");
        constexpr QLatin1String maintenance("maintenance");
        constexpr QLatin1String enabled("enabled");
    }

    QString platformName()
    {
#if defined(Q_OS_ANDROID)
        return QStringLiteral("android");
#elif defined(Q_OS_IOS)
        return QStringLiteral("ios");
#elif defined(Q_OS_WIN)
        return QStringLiteral("windows");
#elif defined(Q_OS_MACOS)
        return QStringLiteral("macos");
#else
        return QStringLiteral("linux");
#endif
    }

    QString deviceName()
    {
        const QString hostName = QSysInfo::machineHostName();
        if (!hostName.isEmpty() && hostName != QLatin1String("localhost")) {
            return hostName;
        }
        return QSysInfo::prettyProductName();
    }
}

PanelAccountController::PanelAccountController(PanelApiClient *apiClient,
                                               SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent), m_apiClient(apiClient), m_appSettingsRepository(appSettingsRepository)
{
    connect(m_apiClient, &PanelApiClient::sessionExpired, this, &PanelAccountController::loggedOut);
}

bool PanelAccountController::isLoggedIn() const
{
    return m_apiClient->hasSession();
}

QString PanelAccountController::username() const
{
    return m_apiClient->sessionUser().value(key::username).toString();
}

void PanelAccountController::login(const QString &username, const QString &password, const QString &replaceDeviceId,
                                   const Callback &done)
{
    sendLogin(QStringLiteral("/auth/login"), { { key::username, username.trimmed() }, { key::password, password } },
              replaceDeviceId, done);
}

void PanelAccountController::loginWithCode(const QString &code, const QString &replaceDeviceId, const Callback &done)
{
    sendLogin(QStringLiteral("/auth/qr"), { { key::code, normalizedLoginCode(code) } }, replaceDeviceId, done);
}

void PanelAccountController::sendLogin(const QString &path, QJsonObject body, const QString &replaceDeviceId,
                                       const Callback &done)
{
    body[key::device] = deviceInfo();
    if (!replaceDeviceId.isEmpty()) {
        body[key::replaceDeviceId] = replaceDeviceId;
    }

    m_apiClient->post(path, body, PanelApiClient::Access::Public, [this, done](const PanelReply &reply) {
        if (reply.isSuccess()) {
            m_apiClient->storeSession(reply.body);
            emit loggedIn();
        }
        done(reply);
    });
}

void PanelAccountController::logout(const Callback &done)
{
    m_apiClient->post(QStringLiteral("/auth/logout"), {}, PanelApiClient::Access::Authorized,
                      [this, done](const PanelReply &reply) {
                          m_apiClient->clearSession();
                          emit loggedOut();
                          done(reply);
                      });
}

void PanelAccountController::fetchAppConfig(const Callback &done)
{
    m_apiClient->get(QStringLiteral("/app/config"), PanelApiClient::Access::Public, [this, done](const PanelReply &reply) {
        if (reply.isSuccess()) {
            m_appSettingsRepository->setPanelData(appConfigKey, QJsonDocument(reply.body).toJson(QJsonDocument::Compact));
            QStringList endpoints;
            const QJsonArray endpointArray = reply.body.value(key::apiEndpoints).toArray();
            for (const QJsonValue &endpoint : endpointArray) {
                endpoints.append(endpoint.toString());
            }
            m_apiClient->setEndpoints(endpoints);
        }
        done(reply);
    });
}

void PanelAccountController::fetchAccount(const Callback &done)
{
    m_apiClient->get(QStringLiteral("/account"), PanelApiClient::Access::Authorized, done);
}

void PanelAccountController::fetchDevices(const Callback &done)
{
    m_apiClient->get(QStringLiteral("/devices"), PanelApiClient::Access::Authorized, done);
}

void PanelAccountController::removeDevice(const QString &deviceId, const Callback &done)
{
    m_apiClient->del(QStringLiteral("/devices/") + QString::fromUtf8(QUrl::toPercentEncoding(deviceId)),
                     PanelApiClient::Access::Authorized, done);
}

void PanelAccountController::fetchPublicIp(const Callback &done)
{
    m_apiClient->get(QStringLiteral("/ip"), PanelApiClient::Access::Public, done);
}

QJsonObject PanelAccountController::cachedAppConfig() const
{
    return QJsonDocument::fromJson(m_appSettingsRepository->panelData(appConfigKey)).object();
}

PanelAccountController::UpdateState PanelAccountController::updateState() const
{
    const QJsonObject config = cachedAppConfig();
    const QString currentVersion = QStringLiteral(APP_VERSION);
    if (compareVersions(currentVersion, config.value(key::minAppVersion).toString()) < 0) {
        return UpdateState::Required;
    }
    if (compareVersions(currentVersion, config.value(key::latestAppVersion).toString()) < 0) {
        return UpdateState::Optional;
    }
    return UpdateState::None;
}

QString PanelAccountController::updateUrl() const
{
    return cachedAppConfig().value(key::update).toObject().value(platformName() + QStringLiteral("_url")).toString();
}

bool PanelAccountController::isMaintenance() const
{
    return cachedAppConfig().value(key::maintenance).toObject().value(key::enabled).toBool();
}

int PanelAccountController::compareVersions(const QString &left, const QString &right)
{
    const QVersionNumber leftVersion = QVersionNumber::fromString(left.trimmed());
    const QVersionNumber rightVersion = QVersionNumber::fromString(right.trimmed());
    if (leftVersion.isNull() || rightVersion.isNull()) {
        return 0;
    }
    return QVersionNumber::compare(leftVersion, rightVersion);
}

QString PanelAccountController::normalizedLoginCode(const QString &code)
{
    QString raw = code.trimmed();
    const QUrl url(raw);
    if (url.isValid() && !url.scheme().isEmpty()) {
        const QString fromQuery = QUrlQuery(url).queryItemValue(key::code);
        if (!fromQuery.isEmpty()) {
            raw = fromQuery;
        }
    }

    QString normalized;
    for (const QChar character : raw) {
        if (character.isLetterOrNumber()) {
            normalized.append(character.toUpper());
        }
    }
    return normalized;
}

bool PanelAccountController::isLoginQrPayload(const QString &payload)
{
    const QUrl url(payload.trimmed());
    return url.scheme() == loginQrScheme && url.host() == loginQrHost && QUrlQuery(url).hasQueryItem(key::code);
}

QJsonObject PanelAccountController::deviceInfo() const
{
    return {
        { key::id, m_appSettingsRepository->getInstallationUuid(true) },
        { key::name, deviceName() },
        { key::platform, platformName() },
        { key::osVersion, QSysInfo::productVersion() },
        { key::appVersion, QStringLiteral(APP_VERSION) },
    };
}
