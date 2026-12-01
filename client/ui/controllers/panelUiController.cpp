#include "panelUiController.h"

#include <QJsonArray>

#include "core/controllers/panel/panelAccountController.h"
#include "core/controllers/panel/panelServersController.h"
#include "core/controllers/serversController.h"

namespace
{
    namespace key
    {
        constexpr QLatin1String devices("devices");
        constexpr QLatin1String services("services");
        constexpr QLatin1String id("id");
        constexpr QLatin1String support("support");
        constexpr QLatin1String maintenance("maintenance");
    }

    namespace errorCode
    {
        constexpr QLatin1String deviceLimitReached("device_limit_reached");
        constexpr QLatin1String subscriptionExpired("subscription_expired");
        constexpr QLatin1String accountDisabled("account_disabled");
        constexpr QLatin1String trafficExhausted("traffic_exhausted");
    }
}

PanelUiController::PanelUiController(PanelAccountController *accountController, PanelServersController *serversController,
                                     ServersController *appServersController, QObject *parent)
    : QObject(parent),
      m_accountController(accountController),
      m_serversController(serversController),
      m_appServersController(appServersController)
{
    connect(m_accountController, &PanelAccountController::loggedOut, this, [this]() {
        m_serversController->removeAll();
        m_account.clear();
        m_devices.clear();
        emit accountChanged();
        emit devicesChanged();
        emit loggedInChanged();
    });
    connect(m_serversController, &PanelServersController::serversChanged, this, &PanelUiController::serversChanged);
    connect(m_serversController, &PanelServersController::serversChanged, this,
            &PanelUiController::selectedServiceChanged);
}

bool PanelUiController::isLoggedIn() const
{
    return m_accountController->isLoggedIn();
}

bool PanelUiController::isBusy() const
{
    return m_busyCount > 0;
}

QString PanelUiController::username() const
{
    return m_accountController->username();
}

QVariantMap PanelUiController::account() const
{
    return m_account;
}

QVariantList PanelUiController::devices() const
{
    return m_devices;
}

QVariantList PanelUiController::servers() const
{
    return m_serversController->servers().toVariantList();
}

QString PanelUiController::selectedServiceId() const
{
    const auto service = m_serversController->serviceForLocalServer(m_appServersController->getDefaultServerId());
    return service.has_value() ? service->serviceId : QString();
}

QVariantMap PanelUiController::support() const
{
    return m_accountController->cachedAppConfig().value(key::support).toObject().toVariantMap();
}

QVariantMap PanelUiController::maintenance() const
{
    return m_accountController->cachedAppConfig().value(key::maintenance).toObject().toVariantMap();
}

void PanelUiController::login(const QString &username, const QString &password)
{
    m_pendingLogin = { username, password, {} };
    startLogin({});
}

void PanelUiController::loginWithCode(const QString &code)
{
    m_pendingLogin = { {}, {}, code };
    startLogin({});
}

void PanelUiController::loginReplacingDevice(const QString &deviceId)
{
    startLogin(deviceId);
}

void PanelUiController::cancelDeviceReplacement()
{
    m_pendingLogin = {};
}

void PanelUiController::startLogin(const QString &replaceDeviceId)
{
    setBusy(true);
    const auto done = [this](const PanelReply &reply) { handleLoginReply(reply); };
    if (m_pendingLogin.code.isEmpty()) {
        m_accountController->login(m_pendingLogin.username, m_pendingLogin.password, replaceDeviceId, done);
    } else {
        m_accountController->loginWithCode(m_pendingLogin.code, replaceDeviceId, done);
    }
}

void PanelUiController::handleLoginReply(const PanelReply &reply)
{
    setBusy(false);
    if (reply.isSuccess()) {
        m_pendingLogin = {};
        emit loggedInChanged();
        refresh();
        return;
    }

    if (reply.errorCode == errorCode::deviceLimitReached) {
        emit deviceLimitReached(reply.body.value(key::devices).toArray().toVariantList());
        return;
    }

    m_pendingLogin = {};
    emit loginFailed(messageFor(reply));
}

void PanelUiController::logout()
{
    setBusy(true);
    m_accountController->logout([this](const PanelReply &) { setBusy(false); });
}

void PanelUiController::refresh()
{
    setBusy(true);
    m_accountController->fetchAppConfig([this](const PanelReply &reply) {
        setBusy(false);
        if (reply.isSuccess()) {
            emit appConfigChanged();
        }
        if (isLoggedIn()) {
            refreshAccountAndServers();
        }
    });
}

void PanelUiController::refreshAccountAndServers()
{
    setBusy(true);
    m_accountController->fetchAccount([this](const PanelReply &reply) {
        setBusy(false);
        if (reply.isSuccess()) {
            m_account = reply.body.toVariantMap();
            emit accountChanged();
        } else {
            reportFailure(reply);
        }
    });

    setBusy(true);
    m_serversController->sync([this](const PanelReply &reply) {
        setBusy(false);
        if (!reply.isSuccess() && !reply.isNotModified()) {
            reportFailure(reply);
        }
    });
}

void PanelUiController::refreshDevices()
{
    setBusy(true);
    m_accountController->fetchDevices([this](const PanelReply &reply) {
        setBusy(false);
        if (reply.isSuccess()) {
            m_devices = reply.body.value(key::devices).toArray().toVariantList();
            emit devicesChanged();
        } else {
            reportFailure(reply);
        }
    });
}

void PanelUiController::removeDevice(const QString &deviceId)
{
    setBusy(true);
    m_accountController->removeDevice(deviceId, [this](const PanelReply &reply) {
        setBusy(false);
        if (reply.isSuccess()) {
            refreshDevices();
        } else {
            reportFailure(reply);
        }
    });
}

void PanelUiController::selectService(const QString &serviceId)
{
    m_appServersController->setDefaultServer(PanelServersController::localServerId(serviceId));
    emit selectedServiceChanged();
}

void PanelUiController::reportFailure(const PanelReply &reply)
{
    if (reply.httpStatus == 401) {
        return;
    }
    if (reply.errorCode == errorCode::subscriptionExpired || reply.errorCode == errorCode::accountDisabled
        || reply.errorCode == errorCode::trafficExhausted) {
        emit subscriptionBlocked(messageFor(reply));
        return;
    }
    emit requestFailed(messageFor(reply));
}

void PanelUiController::setBusy(bool busy)
{
    const bool wasBusy = isBusy();
    m_busyCount = qMax(0, m_busyCount + (busy ? 1 : -1));
    if (wasBusy != isBusy()) {
        emit busyChanged();
    }
}

QString PanelUiController::messageFor(const PanelReply &reply) const
{
    if (reply.networkError) {
        return tr("Cannot reach the server. Check your internet connection and try again.");
    }
    if (!reply.errorMessage.isEmpty()) {
        return reply.errorMessage;
    }
    return tr("Something went wrong. Please try again.");
}
