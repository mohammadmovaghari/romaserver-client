#ifndef CONNECTIONSTATSUICONTROLLER_H
#define CONNECTIONSTATSUICONTROLLER_H

#include <QElapsedTimer>
#include <QObject>
#include <QString>
#include <QTimer>

#include "core/protocols/vpnProtocol.h"

class ConnectionController;
class PanelAccountController;
class SecureAppSettingsRepository;

class ConnectionStatsUiController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(qulonglong downloadSpeed READ downloadSpeed NOTIFY statsChanged)
    Q_PROPERTY(qulonglong uploadSpeed READ uploadSpeed NOTIFY statsChanged)
    Q_PROPERTY(qulonglong sessionDownloaded READ sessionDownloaded NOTIFY statsChanged)
    Q_PROPERTY(qulonglong sessionUploaded READ sessionUploaded NOTIFY statsChanged)
    Q_PROPERTY(qint64 connectedSinceMs READ connectedSinceMs NOTIFY statsChanged)
    Q_PROPERTY(QString ipState READ ipState NOTIFY ipChanged)
    Q_PROPERTY(QString publicIp READ publicIp NOTIFY ipChanged)
    Q_PROPERTY(bool isHandshakeSupported READ isHandshakeSupported NOTIFY handshakeChanged)
    Q_PROPERTY(qint64 lastHandshakeEpochSec READ lastHandshakeEpochSec NOTIFY handshakeChanged)

public:
    explicit ConnectionStatsUiController(ConnectionController *connectionController,
                                         PanelAccountController *accountController,
                                         SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    qulonglong downloadSpeed() const;
    qulonglong uploadSpeed() const;
    qulonglong sessionDownloaded() const;
    qulonglong sessionUploaded() const;
    qint64 connectedSinceMs() const;
    QString ipState() const;
    QString publicIp() const;
    bool isHandshakeSupported() const;
    qint64 lastHandshakeEpochSec() const;

signals:
    void statsChanged();
    void ipChanged();
    void handshakeChanged();

private:
    void onConnectionStateChanged(Vpn::ConnectionState state);
    void onBytesChanged(quint64 receivedBytes, quint64 sentBytes);
    void onHandshakeUpdated(qint64 epochSec);
    void resetSession();
    void fetchPublicIp(int attemptsLeft, bool isRecheck = false);
    void setIp(const QString &state, const QString &ip);
    bool isTunnelBypassed() const;

    ConnectionController *m_connectionController;
    PanelAccountController *m_accountController;
    SecureAppSettingsRepository *m_appSettingsRepository;

    QElapsedTimer m_sinceLastBytes;
    QTimer m_idleTimer;
    qulonglong m_downloadSpeed = 0;
    qulonglong m_uploadSpeed = 0;
    qulonglong m_sessionDownloaded = 0;
    qulonglong m_sessionUploaded = 0;
    qint64 m_connectedSinceMs = 0;
    QString m_ipState;
    QString m_publicIp;
    bool m_isHandshakeSupported = false;
    qint64 m_lastHandshakeEpochSec = 0;
    quint64 m_session = 0;
};

#endif // CONNECTIONSTATSUICONTROLLER_H
