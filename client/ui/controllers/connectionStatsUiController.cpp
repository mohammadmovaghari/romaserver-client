#include "connectionStatsUiController.h"

#include <QDateTime>
#include <QHostAddress>
#include <QJsonObject>

#include "core/controllers/connectionController.h"
#include "core/controllers/panel/panelAccountController.h"
#include "core/repositories/secureAppSettingsRepository.h"

#ifdef Q_OS_ANDROID
    #include "platforms/android/android_controller.h"
#endif

namespace
{
    constexpr int minSampleIntervalMsecs = 200;
    constexpr int idleResetMsecs = 3000;
    constexpr int ipRetryDelayMsecs = 2000;
    constexpr int ipAttempts = 3;
    constexpr int ipRecheckDelayMsecs = 6000;

    namespace ipStateName
    {
        const QString loading = QStringLiteral("loading");
        const QString ready = QStringLiteral("ready");
        const QString unknown = QStringLiteral("unknown");
    }

    constexpr QLatin1String ipKey("ip");
}

ConnectionStatsUiController::ConnectionStatsUiController(ConnectionController *connectionController,
                                                         PanelAccountController *accountController,
                                                         SecureAppSettingsRepository *appSettingsRepository,
                                                         QObject *parent)
    : QObject(parent),
      m_connectionController(connectionController),
      m_accountController(accountController),
      m_appSettingsRepository(appSettingsRepository)
{
    m_idleTimer.setSingleShot(true);
    m_idleTimer.setInterval(idleResetMsecs);
    connect(&m_idleTimer, &QTimer::timeout, this, [this]() {
        m_downloadSpeed = 0;
        m_uploadSpeed = 0;
        emit statsChanged();
    });

    connect(m_connectionController, &ConnectionController::connectionStateChanged, this,
            &ConnectionStatsUiController::onConnectionStateChanged);
    connect(m_connectionController, &ConnectionController::bytesChanged, this,
            &ConnectionStatsUiController::onBytesChanged);

#ifdef Q_OS_ANDROID
    connect(AndroidController::instance(), &AndroidController::handshakeUpdated, this,
            &ConnectionStatsUiController::onHandshakeUpdated);
#endif
}

qulonglong ConnectionStatsUiController::downloadSpeed() const
{
    return m_downloadSpeed;
}

qulonglong ConnectionStatsUiController::uploadSpeed() const
{
    return m_uploadSpeed;
}

qulonglong ConnectionStatsUiController::sessionDownloaded() const
{
    return m_sessionDownloaded;
}

qulonglong ConnectionStatsUiController::sessionUploaded() const
{
    return m_sessionUploaded;
}

qint64 ConnectionStatsUiController::connectedSinceMs() const
{
    return m_connectedSinceMs;
}

QString ConnectionStatsUiController::ipState() const
{
    return m_ipState;
}

QString ConnectionStatsUiController::publicIp() const
{
    return m_publicIp;
}

bool ConnectionStatsUiController::isHandshakeSupported() const
{
    return m_isHandshakeSupported;
}

qint64 ConnectionStatsUiController::lastHandshakeEpochSec() const
{
    return m_lastHandshakeEpochSec;
}

void ConnectionStatsUiController::onConnectionStateChanged(Vpn::ConnectionState state)
{
    switch (state) {
    case Vpn::ConnectionState::Connected: {
        const bool isResumedAfterReconnect = m_connectedSinceMs != 0;
        if (!isResumedAfterReconnect) {
            m_connectedSinceMs = QDateTime::currentMSecsSinceEpoch();
            emit statsChanged();
        }
        ++m_session;
        fetchPublicIp(ipAttempts);
        break;
    }
    case Vpn::ConnectionState::Reconnecting: break;
    default: resetSession(); break;
    }
}

void ConnectionStatsUiController::onBytesChanged(quint64 receivedBytes, quint64 sentBytes)
{
    if (m_connectedSinceMs == 0) {
        return;
    }

    if (!m_sinceLastBytes.isValid()) {
        m_sinceLastBytes.start();
        return;
    }

    const qint64 elapsed = qMax<qint64>(m_sinceLastBytes.restart(), minSampleIntervalMsecs);
    m_downloadSpeed = receivedBytes * 1000 / elapsed;
    m_uploadSpeed = sentBytes * 1000 / elapsed;
    m_sessionDownloaded += receivedBytes;
    m_sessionUploaded += sentBytes;
    m_idleTimer.start();
    emit statsChanged();
}

void ConnectionStatsUiController::onHandshakeUpdated(qint64 epochSec)
{
    const bool isSupported = epochSec >= 0;
    const qint64 lastHandshake = isSupported ? epochSec : 0;
    if (isSupported == m_isHandshakeSupported && lastHandshake == m_lastHandshakeEpochSec) {
        return;
    }
    m_isHandshakeSupported = isSupported;
    m_lastHandshakeEpochSec = lastHandshake;
    emit handshakeChanged();
}

void ConnectionStatsUiController::resetSession()
{
    ++m_session;
    m_idleTimer.stop();
    m_sinceLastBytes.invalidate();
    m_downloadSpeed = 0;
    m_uploadSpeed = 0;
    m_sessionDownloaded = 0;
    m_sessionUploaded = 0;
    m_connectedSinceMs = 0;
    emit statsChanged();

    setIp({}, {});

    if (m_isHandshakeSupported || m_lastHandshakeEpochSec != 0) {
        m_isHandshakeSupported = false;
        m_lastHandshakeEpochSec = 0;
        emit handshakeChanged();
    }
}

bool ConnectionStatsUiController::isTunnelBypassed() const
{
    return m_appSettingsRepository->isSitesSplitTunnelingEnabled()
            || m_appSettingsRepository->isAppsSplitTunnelingEnabled();
}

void ConnectionStatsUiController::fetchPublicIp(int attemptsLeft, bool isRecheck)
{
    if (isTunnelBypassed()) {
        setIp(ipStateName::unknown, {});
        return;
    }

    if (!isRecheck) {
        setIp(ipStateName::loading, {});
    }
    const quint64 session = m_session;
    m_accountController->fetchPublicIp([this, session, attemptsLeft, isRecheck](const PanelReply &reply) {
        if (session != m_session) {
            return;
        }

        const QString ip = reply.body.value(ipKey).toString();
        if (reply.isSuccess() && !QHostAddress(ip).isNull()) {
            setIp(ipStateName::ready, ip);
            if (!isRecheck) {
                QTimer::singleShot(ipRecheckDelayMsecs, this, [this, session]() {
                    if (session == m_session) {
                        fetchPublicIp(1, true);
                    }
                });
            }
            return;
        }

        if (isRecheck) {
            return;
        }

        if (attemptsLeft > 1) {
            QTimer::singleShot(ipRetryDelayMsecs, this, [this, session, attemptsLeft]() {
                if (session == m_session) {
                    fetchPublicIp(attemptsLeft - 1);
                }
            });
            return;
        }
        setIp(ipStateName::unknown, {});
    });
}

void ConnectionStatsUiController::setIp(const QString &state, const QString &ip)
{
    if (state == m_ipState && ip == m_publicIp) {
        return;
    }
    m_ipState = state;
    m_publicIp = ip;
    emit ipChanged();
}
