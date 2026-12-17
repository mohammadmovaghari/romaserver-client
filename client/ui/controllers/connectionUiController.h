#ifndef CONNECTIONUICONTROLLER_H
#define CONNECTIONUICONTROLLER_H

#include <QObject>

#include "core/controllers/connectionController.h"
#include "core/controllers/serversController.h"
#include "core/protocols/vpnProtocol.h"
#include "core/utils/commonStructs.h"
#include "core/utils/errorCodes.h"
#include "core/utils/routeModes.h"

class PanelSessionController;
struct PanelReply;

class ConnectionUiController : public QObject
{
    Q_OBJECT

public:
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStateChanged)
    Q_PROPERTY(bool isConnectionInProgress READ isConnectionInProgress NOTIFY connectionStateChanged)
    Q_PROPERTY(QString connectionStateText READ connectionStateText NOTIFY connectionStateChanged)
    Q_PROPERTY(QString connectionErrorDetails READ connectionErrorDetails NOTIFY connectionErrorDetailsChanged)

    explicit ConnectionUiController(ConnectionController *connectionController, ServersController *serversController,
                                    PanelSessionController *panelSessionController, QObject *parent = nullptr);

    ~ConnectionUiController() = default;

    bool isConnected() const;
    bool isConnectionInProgress() const;
    QString connectionStateText() const;
    QString connectionErrorDetails() const;

public slots:
    void toggleConnection();

    void openConnection();
    void closeConnection();

    bool isRevokeBlockedDuringActiveConnection(const QString &serverId, int containerIndex, const QString &clientId) const;

    ErrorCode getLastConnectionError();
    void onConnectionStateChanged(Vpn::ConnectionState state);

    void onTranslationsUpdated();

signals:
    void connectionStateChanged();
    void connectionErrorDetailsChanged();

    void connectionErrorOccurred(ErrorCode errorCode);

    void connectButtonClicked();
    void preparingConfig();
    void prepareConfig();
    void unsupportedConnectDrawerRequested();
    void noInstalledContainers();
    void panelConnectionRefused(const QString &message, const QVariantList &activeSessions);

private:
    Vpn::ConnectionState getCurrentConnectionState();
    void notifyConnectionBlocked(ErrorCode errorCode);
    void openServerConnection(const QString &serverId);
    void notifyPanelRefusal(const PanelReply &reply);

    ConnectionController *m_connectionController;
    ServersController *m_serversController;
    PanelSessionController *m_panelSessionController;

    bool m_isConnected = false;
    bool m_isConnectionInProgress = false;
    QString m_connectionStateText = tr("Connect");
    QString m_connectionErrorDetails;

    Vpn::ConnectionState m_state;
};

#endif
