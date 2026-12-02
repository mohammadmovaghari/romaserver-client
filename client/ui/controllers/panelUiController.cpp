#include "panelUiController.h"

#include <QJsonArray>

#include <utility>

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
        constexpr QLatin1String message("message");
        constexpr QLatin1String update("update");
        constexpr QLatin1String latestAppVersion("latest_app_version");
        constexpr QLatin1String releaseNotes("release_notes");
        constexpr QLatin1String status("status");
        constexpr QLatin1String termsUrl("terms_url");
        constexpr QLatin1String privacyUrl("privacy_url");
    }

    namespace state
    {
        constexpr QLatin1String maintenance("maintenance");
        constexpr QLatin1String updateRequired("update_required");
        constexpr QLatin1String subscriptionExpired("subscription_expired");
        constexpr QLatin1String trafficExhausted("traffic_exhausted");
        constexpr QLatin1String accountDisabled("account_disabled");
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
        m_renewal.clear();
        m_blockedByError.clear();
        emit accountChanged();
        emit devicesChanged();
        emit loggedInChanged();
    });
    connect(m_serversController, &PanelServersController::serversChanged, this, &PanelUiController::serversChanged);
    connect(this, &PanelUiController::accountChanged, this, &PanelUiController::stateChanged);
    connect(this, &PanelUiController::serversChanged, this, &PanelUiController::stateChanged);
    connect(this, &PanelUiController::appConfigChanged, this, &PanelUiController::stateChanged);
    connect(this, &PanelUiController::loggedInChanged, this, &PanelUiController::stateChanged);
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

QVariantMap PanelUiController::renewal() const
{
    return m_renewal;
}

bool PanelUiController::isRenewalSubmitting() const
{
    return m_isRenewalSubmitting;
}

QString PanelUiController::serversError() const
{
    return m_serversError;
}

bool PanelUiController::isOffline() const
{
    return m_isOffline;
}

QString PanelUiController::blockingState() const
{
    if (m_accountController->isMaintenance()) {
        return state::maintenance;
    }
    if (m_accountController->updateState() == PanelAccountController::UpdateState::Required) {
        return state::updateRequired;
    }
    if (!isLoggedIn()) {
        return {};
    }

    const QString status = m_account.value(key::status).toString();
    if (status == QLatin1String("expired")) {
        return state::subscriptionExpired;
    }
    if (status == QLatin1String("traffic_exhausted")) {
        return state::trafficExhausted;
    }
    if (status == QLatin1String("disabled")) {
        return state::accountDisabled;
    }
    if (!m_blockedByError.isEmpty()) {
        return m_blockedByError;
    }
    return {};
}

bool PanelUiController::isUpdateAvailable() const
{
    return m_accountController->updateState() == PanelAccountController::UpdateState::Optional;
}

QString PanelUiController::latestVersion() const
{
    return m_accountController->cachedAppConfig().value(key::latestAppVersion).toString();
}

QString PanelUiController::releaseNotes() const
{
    return m_accountController->cachedAppConfig().value(key::update).toObject().value(key::releaseNotes).toString();
}

QString PanelUiController::termsUrl() const
{
    return m_accountController->cachedAppConfig().value(key::termsUrl).toString();
}

QString PanelUiController::privacyUrl() const
{
    return m_accountController->cachedAppConfig().value(key::privacyUrl).toString();
}

QString PanelUiController::updateUrl() const
{
    return m_accountController->updateUrl();
}

QString PanelUiController::maintenanceMessage() const
{
    return m_accountController->cachedAppConfig().value(key::maintenance).toObject().value(key::message).toString();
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

void PanelUiController::receiveLoginLink(const QString &link)
{
    if (isLoggedIn()) {
        return;
    }
    m_pendingLoginLink = link;
    emit loginLinkReceived();
}

QString PanelUiController::takeLoginLink()
{
    return std::exchange(m_pendingLoginLink, QString());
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
    emit loginFailed(messageFor(reply), reply.errorCode);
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
            if (m_account.value(key::status).toString() == QLatin1String("active")) {
                m_blockedByError.clear();
            }
            emit accountChanged();
        } else {
            reportFailure(reply);
        }
    });

    setBusy(true);
    m_serversController->sync([this](const PanelReply &reply, const PanelServersController::SyncReport &report) {
        setBusy(false);
        const bool isFailure = !reply.isSuccess() && !reply.isNotModified();
        if (isFailure) {
            reportFailure(reply);
        }
        if (!isFailure || reply.httpStatus != 401) {
            updateServersError(reply, report);
            if (!isFailure) {
                m_isOffline = false;
            }
            emit stateChanged();
        }
    });
}

void PanelUiController::updateServersError(const PanelReply &reply, const PanelServersController::SyncReport &report)
{
    m_serversError.clear();
    if (reply.networkError) {
        m_serversError = tr("Could not load servers: the panel did not respond.");
    } else if (!reply.isSuccess() && !reply.isNotModified()) {
        m_serversError = reply.errorMessage.isEmpty()
                ? tr("Could not load servers (code %1).").arg(reply.httpStatus)
                : tr("Could not load servers (code %1): %2").arg(reply.httpStatus).arg(reply.errorMessage);
    } else if (report.rejectedServices > 0 && m_serversController->servers().isEmpty()) {
        QStringList protocols = report.rejectedProtocols;
        protocols.removeDuplicates();
        m_serversError = tr("%1 of %2 services were rejected: %3.")
                                 .arg(report.rejectedServices)
                                 .arg(report.totalServices)
                                 .arg(protocols.join(QStringLiteral(", ")));
    } else if (m_serversController->servers().isEmpty()) {
        m_serversError = tr("The panel returned no services for your account.");
    }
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

void PanelUiController::refreshRenewal()
{
    setBusy(true);
    m_accountController->fetchRenewal([this](const PanelReply &reply) {
        setBusy(false);
        if (reply.isSuccess()) {
            m_renewal = reply.body.toVariantMap();
            emit renewalChanged();
        } else {
            reportFailure(reply);
        }
    });
}

void PanelUiController::submitRenewal(const QString &planId, bool useWallet, const QString &receiptLocation,
                                      const QString &description)
{
    m_isRenewalSubmitting = true;
    emit renewalChanged();
    m_accountController->submitRenewal(planId, useWallet, receiptLocation, description, [this](const PanelReply &reply) {
        m_isRenewalSubmitting = false;
        emit renewalChanged();
        if (!reply.isSuccess()) {
            emit renewalFailed(renewalErrorMessage(reply));
            return;
        }

        const QString status = reply.body.value(QLatin1String("status")).toString();
        if (status == QLatin1String("extended")) {
            refresh();
        }
        refreshRenewal();
        emit renewalSubmitted(status);
    });
}

QString PanelUiController::renewalErrorMessage(const PanelReply &reply) const
{
    if (reply.networkError) {
        return messageFor(reply);
    }

    const QString &code = reply.errorCode;
    if (code == QLatin1String("receipt_required")) {
        return tr("Attach a photo of the payment receipt.");
    }
    if (code == QLatin1String("receipt_invalid") || code == QLatin1String("receipt_unreadable")) {
        return tr("The receipt must be a JPG, PNG or WebP image.");
    }
    if (code == QLatin1String("receipt_too_large")) {
        return tr("The receipt image must be up to 5 MB.");
    }
    if (code == QLatin1String("plan_not_available")) {
        return tr("This plan is not available any more. Refresh the list and choose again.");
    }
    if (code == QLatin1String("renewal_pending")) {
        return tr("Your previous request is still waiting for approval.");
    }
    if (code == QLatin1String("renewal_unavailable")) {
        return tr("Renewal from the app is not available. Contact support.");
    }
    if (code == QLatin1String("renewal_failed")) {
        return tr("Renewal failed. Please try again later.");
    }
    return messageFor(reply);
}

void PanelUiController::selectService(const QString &serviceId)
{
    m_appServersController->setDefaultServer(PanelServersController::localServerId(serviceId));
    emit selectedServiceChanged();
}

void PanelUiController::reportFailure(const PanelReply &reply)
{
    if (reply.networkError != m_isOffline) {
        m_isOffline = reply.networkError;
        emit stateChanged();
    }

    if (reply.httpStatus == 401) {
        return;
    }
    if (reply.errorCode == errorCode::subscriptionExpired || reply.errorCode == errorCode::accountDisabled
        || reply.errorCode == errorCode::trafficExhausted) {
        m_blockedByError =
                reply.errorCode == errorCode::accountDisabled ? QString(state::accountDisabled) : reply.errorCode;
        emit stateChanged();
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
