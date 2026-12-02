#ifndef PANELUICONTROLLER_H
#define PANELUICONTROLLER_H

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

#include "core/controllers/panel/panelApiClient.h"
#include "core/controllers/panel/panelServersController.h"

class PanelAccountController;
class PanelServersController;
class ServersController;

class PanelUiController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool isLoggedIn READ isLoggedIn NOTIFY loggedInChanged)
    Q_PROPERTY(bool isBusy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(QString username READ username NOTIFY loggedInChanged)
    Q_PROPERTY(QVariantMap account READ account NOTIFY accountChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QVariantList servers READ servers NOTIFY serversChanged)
    Q_PROPERTY(QString selectedServiceId READ selectedServiceId NOTIFY selectedServiceChanged)
    Q_PROPERTY(QVariantMap support READ support NOTIFY appConfigChanged)
    Q_PROPERTY(QVariantMap maintenance READ maintenance NOTIFY appConfigChanged)
    Q_PROPERTY(QVariantMap renewal READ renewal NOTIFY renewalChanged)
    Q_PROPERTY(bool isRenewalSubmitting READ isRenewalSubmitting NOTIFY renewalChanged)
    Q_PROPERTY(QString serversError READ serversError NOTIFY stateChanged)
    Q_PROPERTY(bool isOffline READ isOffline NOTIFY stateChanged)
    Q_PROPERTY(QString blockingState READ blockingState NOTIFY stateChanged)
    Q_PROPERTY(bool isUpdateAvailable READ isUpdateAvailable NOTIFY stateChanged)
    Q_PROPERTY(QString latestVersion READ latestVersion NOTIFY stateChanged)
    Q_PROPERTY(QString releaseNotes READ releaseNotes NOTIFY stateChanged)
    Q_PROPERTY(QString termsUrl READ termsUrl NOTIFY stateChanged)
    Q_PROPERTY(QString privacyUrl READ privacyUrl NOTIFY stateChanged)
    Q_PROPERTY(QString updateUrl READ updateUrl NOTIFY stateChanged)
    Q_PROPERTY(QString maintenanceMessage READ maintenanceMessage NOTIFY stateChanged)

public:
    explicit PanelUiController(PanelAccountController *accountController, PanelServersController *serversController,
                               ServersController *appServersController, QObject *parent = nullptr);

    bool isLoggedIn() const;
    bool isBusy() const;
    QString username() const;
    QVariantMap account() const;
    QVariantList devices() const;
    QVariantList servers() const;
    QString selectedServiceId() const;
    QVariantMap support() const;
    QVariantMap maintenance() const;
    QVariantMap renewal() const;
    bool isRenewalSubmitting() const;
    QString serversError() const;
    bool isOffline() const;
    QString blockingState() const;
    bool isUpdateAvailable() const;
    QString latestVersion() const;
    QString releaseNotes() const;
    QString termsUrl() const;
    QString privacyUrl() const;
    QString updateUrl() const;
    QString maintenanceMessage() const;

public slots:
    void login(const QString &username, const QString &password);
    void loginWithCode(const QString &code);
    void loginReplacingDevice(const QString &deviceId);
    void cancelDeviceReplacement();
    void logout();
    void refresh();
    void refreshDevices();
    void removeDevice(const QString &deviceId);
    void refreshRenewal();
    void submitRenewal(const QString &planId, bool useWallet, const QString &receiptLocation, const QString &description);
    void selectService(const QString &serviceId);
    void receiveLoginLink(const QString &link);
    QString takeLoginLink();

signals:
    void loggedInChanged();
    void busyChanged();
    void accountChanged();
    void devicesChanged();
    void serversChanged();
    void selectedServiceChanged();
    void appConfigChanged();
    void stateChanged();
    void renewalChanged();
    void renewalSubmitted(const QString &status);
    void renewalFailed(const QString &message);
    void loginLinkReceived();

    void loginFailed(const QString &message, const QString &code);
    void deviceLimitReached(const QVariantList &devices);
    void requestFailed(const QString &message);

private:
    struct PendingLogin
    {
        QString username;
        QString password;
        QString code;
    };

    void startLogin(const QString &replaceDeviceId);
    void handleLoginReply(const PanelReply &reply);
    void refreshAccountAndServers();
    void reportFailure(const PanelReply &reply);
    void updateServersError(const PanelReply &reply, const PanelServersController::SyncReport &report);
    void setBusy(bool busy);
    QString messageFor(const PanelReply &reply) const;
    QString renewalErrorMessage(const PanelReply &reply) const;

    PanelAccountController *m_accountController;
    PanelServersController *m_serversController;
    ServersController *m_appServersController;

    PendingLogin m_pendingLogin;
    QString m_pendingLoginLink;
    QVariantMap m_account;
    QVariantList m_devices;
    int m_busyCount = 0;
    bool m_isOffline = false;
    QString m_serversError;
    QVariantMap m_renewal;
    bool m_isRenewalSubmitting = false;
    QString m_blockedByError;
};

#endif // PANELUICONTROLLER_H
