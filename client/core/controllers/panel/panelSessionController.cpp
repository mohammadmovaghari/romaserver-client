#include "panelSessionController.h"

#include <QUrl>

#include "core/controllers/panel/panelAccountController.h"
#include "core/controllers/panel/panelServersController.h"

namespace
{
    constexpr int defaultHeartbeatIntervalSec = 60;

    namespace key
    {
        constexpr QLatin1String serverId("server_id");
        constexpr QLatin1String serviceId("service_id");
        constexpr QLatin1String sessionId("session_id");
        constexpr QLatin1String heartbeatIntervalSec("heartbeat_interval_sec");
        constexpr QLatin1String sessions("sessions");
        constexpr QLatin1String allowConnectWhenApiUnreachable("allow_connect_when_api_unreachable");
    }

    QString sessionPath(const QString &sessionId, const QString &action)
    {
        return QStringLiteral("/sessions/%1/%2").arg(QString::fromUtf8(QUrl::toPercentEncoding(sessionId)), action);
    }
}

PanelSessionController::PanelSessionController(PanelApiClient *apiClient, PanelAccountController *accountController,
                                               PanelServersController *serversController, QObject *parent)
    : QObject(parent),
      m_apiClient(apiClient),
      m_accountController(accountController),
      m_serversController(serversController)
{
    connect(&m_heartbeatTimer, &QTimer::timeout, this, &PanelSessionController::sendHeartbeat);
}

void PanelSessionController::start(const QString &localServerId, const StartCallback &done)
{
    stop();
    m_localServerId = localServerId;
    requestSession(localServerId, done);
}

void PanelSessionController::requestSession(const QString &localServerId, const StartCallback &done)
{
    const auto service = m_serversController->serviceForLocalServer(localServerId);
    if (!service.has_value()) {
        done(true, {});
        return;
    }

    const QJsonObject body { { key::serverId, service->serverId }, { key::serviceId, service->serviceId } };
    m_apiClient->post(QStringLiteral("/sessions/start"), body, PanelApiClient::Access::Authorized,
                      [this, done](const PanelReply &reply) {
                          if (reply.isSuccess()) {
                              m_sessionId = reply.body.value(key::sessionId).toString();
                              const int intervalSec =
                                      reply.body.value(key::heartbeatIntervalSec).toInt(defaultHeartbeatIntervalSec);
                              m_heartbeatTimer.start(qMax(10, intervalSec) * 1000);
                              done(true, reply);
                              return;
                          }
                          done(reply.networkError && allowsConnectWhenUnreachable(), reply);
                      });
}

void PanelSessionController::stop()
{
    m_heartbeatTimer.stop();
    if (!m_sessionId.isEmpty()) {
        m_apiClient->post(sessionPath(m_sessionId, QStringLiteral("stop")), {}, PanelApiClient::Access::Authorized,
                          [](const PanelReply &) {});
    }
    m_sessionId.clear();
}

void PanelSessionController::sendHeartbeat()
{
    if (m_sessionId.isEmpty()) {
        return;
    }

    m_apiClient->post(sessionPath(m_sessionId, QStringLiteral("heartbeat")), {}, PanelApiClient::Access::Authorized,
                      [this](const PanelReply &reply) {
                          if (reply.isSuccess() || reply.networkError) {
                              return;
                          }
                          if (reply.httpStatus == 404) {
                              m_sessionId.clear();
                              requestSession(m_localServerId, [this](bool allowed, const PanelReply &restartReply) {
                                  if (!allowed && !restartReply.networkError) {
                                      m_heartbeatTimer.stop();
                                      emit sessionLost(restartReply);
                                  }
                              });
                              return;
                          }
                          m_heartbeatTimer.stop();
                          m_sessionId.clear();
                          emit sessionLost(reply);
                      });
}

bool PanelSessionController::allowsConnectWhenUnreachable() const
{
    return m_accountController->cachedAppConfig()
            .value(key::sessions)
            .toObject()
            .value(key::allowConnectWhenApiUnreachable)
            .toBool(true);
}
