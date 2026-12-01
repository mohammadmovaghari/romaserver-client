#ifndef PANELSESSIONCONTROLLER_H
#define PANELSESSIONCONTROLLER_H

#include <QObject>
#include <QTimer>
#include <functional>

#include "core/controllers/panel/panelApiClient.h"

class PanelAccountController;
class PanelServersController;

class PanelSessionController : public QObject
{
    Q_OBJECT

public:
    using StartCallback = std::function<void(bool allowed, const PanelReply &reply)>;

    explicit PanelSessionController(PanelApiClient *apiClient, PanelAccountController *accountController,
                                    PanelServersController *serversController, QObject *parent = nullptr);

    void start(const QString &localServerId, const StartCallback &done);
    void stop();

signals:
    void sessionLost(const PanelReply &reply);

private:
    void requestSession(const QString &localServerId, const StartCallback &done);
    void sendHeartbeat();
    bool allowsConnectWhenUnreachable() const;

    PanelApiClient *m_apiClient;
    PanelAccountController *m_accountController;
    PanelServersController *m_serversController;
    QTimer m_heartbeatTimer;
    QString m_sessionId;
    QString m_localServerId;
};

#endif // PANELSESSIONCONTROLLER_H
