#ifndef PANELSERVERSCONTROLLER_H
#define PANELSERVERSCONTROLLER_H

#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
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

    explicit PanelServersController(PanelApiClient *apiClient, ImportController *importController,
                                    SecureServersRepository *serversRepository,
                                    SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    void sync(const PanelApiClient::Callback &done);
    void removeAll();

    QJsonArray servers() const;
    std::optional<ServiceRef> serviceForLocalServer(const QString &localServerId) const;

    static QString localServerId(const QString &serviceId);
    static bool isPanelServer(const QString &localServerId);

signals:
    void serversChanged();

private:
    void applyServers(const QJsonArray &servers, const QByteArray &etag);
    QJsonObject cache() const;

    PanelApiClient *m_apiClient;
    ImportController *m_importController;
    SecureServersRepository *m_serversRepository;
    SecureAppSettingsRepository *m_appSettingsRepository;
};

#endif // PANELSERVERSCONTROLLER_H
