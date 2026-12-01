#include "panelServersController.h"

#include <QCryptographicHash>
#include <QDebug>
#include <QJsonDocument>
#include <QSet>

#include "core/controllers/selfhosted/importController.h"
#include "core/repositories/secureAppSettingsRepository.h"
#include "core/repositories/secureServersRepository.h"
#include "core/utils/constants/configKeys.h"
#include "core/utils/serverConfigUtils.h"

namespace
{
    const QString cacheKey = QStringLiteral("servers");
    const QString localServerIdPrefix = QStringLiteral("panel-");

    namespace key
    {
        constexpr QLatin1String etag("etag");
        constexpr QLatin1String servers("servers");
        constexpr QLatin1String services("services");
        constexpr QLatin1String id("id");
        constexpr QLatin1String name("name");
        constexpr QLatin1String title("title");
        constexpr QLatin1String config("config");
        constexpr QLatin1String configHash("config_hash");
        constexpr QLatin1String isDefault("is_default");
        constexpr QLatin1String protocol("protocol");
        constexpr QLatin1String auth("auth");
        constexpr QLatin1String username("username");
        constexpr QLatin1String password("password");
    }

    QString withInlineCredentials(const QString &config, const QJsonObject &auth)
    {
        const QString userName = auth.value(key::username).toString();
        if (userName.isEmpty()) {
            return config;
        }
        return config
                + QStringLiteral("\n<auth-user-pass>\n%1\n%2\n</auth-user-pass>\n")
                          .arg(userName, auth.value(key::password).toString());
    }

    QString configHash(const QString &config)
    {
        return QString::fromLatin1(QCryptographicHash::hash(config.toUtf8(), QCryptographicHash::Sha256).toHex());
    }

    QString cachedConfigHash(const QJsonObject &cache, const QString &serviceId)
    {
        const QJsonArray servers = cache.value(key::servers).toArray();
        for (const QJsonValue &server : servers) {
            const QJsonArray services = server.toObject().value(key::services).toArray();
            for (const QJsonValue &service : services) {
                if (service.toObject().value(key::id).toString() == serviceId) {
                    return service.toObject().value(key::configHash).toString();
                }
            }
        }
        return {};
    }
}

PanelServersController::PanelServersController(PanelApiClient *apiClient, ImportController *importController,
                                               SecureServersRepository *serversRepository,
                                               SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent),
      m_apiClient(apiClient),
      m_importController(importController),
      m_serversRepository(serversRepository),
      m_appSettingsRepository(appSettingsRepository)
{
}

void PanelServersController::sync(const SyncCallback &done)
{
    const QByteArray etag = cache().value(key::etag).toString().toUtf8();
    m_apiClient->get(
            QStringLiteral("/servers"), PanelApiClient::Access::Authorized,
            [this, done](const PanelReply &reply) {
                SyncReport report;
                if (reply.isSuccess()) {
                    report = applyServers(reply.body.value(key::servers).toArray(), reply.etag);
                }
                done(reply, report);
            },
            etag);
}

void PanelServersController::removeAll()
{
    const QVector<QString> ids = m_serversRepository->orderedServerIds();
    for (const QString &id : ids) {
        if (isPanelServer(id)) {
            m_serversRepository->removeServer(id);
        }
    }
    m_appSettingsRepository->setPanelData(cacheKey, {});
    emit serversChanged();
}

QJsonArray PanelServersController::servers() const
{
    return cache().value(key::servers).toArray();
}

std::optional<PanelServersController::ServiceRef>
PanelServersController::serviceForLocalServer(const QString &localServerId) const
{
    const QJsonArray cachedServers = servers();
    for (const QJsonValue &server : cachedServers) {
        const QJsonObject serverObject = server.toObject();
        const QJsonArray services = serverObject.value(key::services).toArray();
        for (const QJsonValue &service : services) {
            const QString serviceId = service.toObject().value(key::id).toString();
            if (PanelServersController::localServerId(serviceId) == localServerId) {
                return ServiceRef { serverObject.value(key::id).toString(), serviceId };
            }
        }
    }
    return std::nullopt;
}

QString PanelServersController::localServerId(const QString &serviceId)
{
    return localServerIdPrefix + serviceId;
}

bool PanelServersController::isPanelServer(const QString &localServerId)
{
    return localServerId.startsWith(localServerIdPrefix);
}

PanelServersController::SyncReport PanelServersController::applyServers(const QJsonArray &servers, const QByteArray &etag)
{
    SyncReport report;
    const QJsonObject previousCache = cache();
    QJsonArray cachedServers;
    QSet<QString> keptIds;
    QString preferredDefaultId;

    for (const QJsonValue &serverValue : servers) {
        QJsonObject server = serverValue.toObject();
        QJsonArray cachedServices;

        const QJsonArray services = server.value(key::services).toArray();
        for (const QJsonValue &serviceValue : services) {
            QJsonObject service = serviceValue.toObject();
            const QString serviceId = service.value(key::id).toString();
            const QString config =
                    withInlineCredentials(service.take(key::config).toString(), service.take(key::auth).toObject());
            const QString id = localServerId(serviceId);
            const QString hash = configHash(config);
            ++report.totalServices;

            const bool isUnchanged = hash == cachedConfigHash(previousCache, serviceId)
                    && m_serversRepository->serverJsonById(id).has_value();
            if (!isUnchanged) {
                ImportController::ImportResult imported = m_importController->extractConfigFromData(config);
                if (imported.errorCode != ErrorCode::NoError || imported.config.isEmpty()) {
                    qWarning() << "Panel service config rejected:" << serviceId << imported.errorCode;
                    ++report.rejectedServices;
                    report.rejectedProtocols.append(service.value(key::protocol).toString());
                    continue;
                }
                imported.config[configKey::description] = QStringLiteral("%1 · %2").arg(
                        server.value(key::name).toString(), service.value(key::title).toString());

                const auto kind = serverConfigUtils::configTypeFromJson(imported.config);
                if (m_serversRepository->serverJsonById(id).has_value()) {
                    m_serversRepository->editServer(id, imported.config, kind);
                } else {
                    m_serversRepository->addServer(id, imported.config, kind);
                }
            }

            keptIds.insert(id);
            if (preferredDefaultId.isEmpty() || (cachedServers.isEmpty() && service.value(key::isDefault).toBool())) {
                preferredDefaultId = id;
            }
            service[key::configHash] = hash;
            cachedServices.append(service);
        }

        if (cachedServices.isEmpty()) {
            continue;
        }
        server[key::services] = cachedServices;
        cachedServers.append(server);
    }

    const QVector<QString> ids = m_serversRepository->orderedServerIds();
    for (const QString &id : ids) {
        if (isPanelServer(id) && !keptIds.contains(id)) {
            m_serversRepository->removeServer(id);
        }
    }

    if (!keptIds.contains(m_serversRepository->defaultServerId()) && !preferredDefaultId.isEmpty()) {
        m_serversRepository->setDefaultServer(preferredDefaultId);
    }

    const bool areAllServicesRejected = report.totalServices > 0 && report.rejectedServices == report.totalServices;
    const QJsonObject newCache { { key::etag, areAllServicesRejected ? QString() : QString::fromUtf8(etag) },
                                 { key::servers, cachedServers } };
    m_appSettingsRepository->setPanelData(cacheKey, QJsonDocument(newCache).toJson(QJsonDocument::Compact));
    emit serversChanged();
    return report;
}

QJsonObject PanelServersController::cache() const
{
    return QJsonDocument::fromJson(m_appSettingsRepository->panelData(cacheKey)).object();
}
