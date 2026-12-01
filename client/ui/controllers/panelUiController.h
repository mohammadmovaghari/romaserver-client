#ifndef PANELUICONTROLLER_H
#define PANELUICONTROLLER_H

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

#include "core/controllers/panel/panelApiClient.h"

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

public slots:
    void login(const QString &username, const QString &password);
    void loginWithCode(const QString &code);
    void loginReplacingDevice(const QString &deviceId);
    void cancelDeviceReplacement();
    void logout();
    void refresh();
    void refreshDevices();
    void removeDevice(const QString &deviceId);
    void selectService(const QString &serviceId);

signals:
    void loggedInChanged();
    void busyChanged();
    void accountChanged();
    void devicesChanged();
    void serversChanged();
    void selectedServiceChanged();
    void appConfigChanged();

    void loginFailed(const QString &message);
    void deviceLimitReached(const QVariantList &devices);
    void requestFailed(const QString &message);
    void subscriptionBlocked(const QString &message);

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
    void setBusy(bool busy);
    QString messageFor(const PanelReply &reply) const;

    PanelAccountController *m_accountController;
    PanelServersController *m_serversController;
    ServersController *m_appServersController;

    PendingLogin m_pendingLogin;
    QVariantMap m_account;
    QVariantList m_devices;
    int m_busyCount = 0;
};

#endif // PANELUICONTROLLER_H
