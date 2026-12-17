#ifndef PANELSERVERSCONTROLLER_H
#define PANELSERVERSCONTROLLER_H

#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <functional>
#include <optional>

#include "core/controllers/panel/panelApiClient.h"

class ImportController;
class SecureServersRepository;

class PanelServersController : public QObject
{
    Q_OBJECT

public:
    struct ServiceRef
    {
        QString serverId;
        QString serviceId;
    };

    struct SyncReport
    {
        int totalServices = 0;
        int rejectedServices = 0;
        QStringList rejectedProtocols;
    };

    using SyncCallback = std::function<void(const PanelReply &reply, const SyncReport &report)>;

    explicit PanelServersController(PanelApiClient *apiClient, ImportController *importController,
                                    SecureServersRepository *serversRepository,
                                    SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    void sync(const SyncCallback &done);
    void removeAll();

    QJsonArray servers() const;
    std::optional<ServiceRef> serviceForLocalServer(const QString &localServerId) const;

    static QString localServerId(const QString &serviceId);
    static bool isPanelServer(const QString &localServerId);

signals:
    void serversChanged();

private:
    SyncReport applyServers(const QJsonArray &servers, const QByteArray &etag);
    QJsonObject cache() const;

    PanelApiClient *m_apiClient;
    ImportController *m_importController;
    SecureServersRepository *m_serversRepository;
    SecureAppSettingsRepository *m_appSettingsRepository;
};

#endif // PANELSERVERSCONTROLLER_H
