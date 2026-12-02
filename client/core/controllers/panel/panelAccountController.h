#ifndef PANELACCOUNTCONTROLLER_H
#define PANELACCOUNTCONTROLLER_H

#include <QJsonObject>
#include <QObject>

#include "core/controllers/panel/panelApiClient.h"

class PanelAccountController : public QObject
{
    Q_OBJECT

public:
    using Callback = PanelApiClient::Callback;

    enum class UpdateState {
        None,
        Optional,
        Required
    };

    explicit PanelAccountController(PanelApiClient *apiClient, SecureAppSettingsRepository *appSettingsRepository,
                                    QObject *parent = nullptr);

    bool isLoggedIn() const;
    QString username() const;

    void login(const QString &username, const QString &password, const QString &replaceDeviceId, const Callback &done);
    void loginWithCode(const QString &code, const QString &replaceDeviceId, const Callback &done);
    void logout(const Callback &done);

    void fetchAppConfig(const Callback &done);
    void fetchAccount(const Callback &done);
    void fetchDevices(const Callback &done);
    void removeDevice(const QString &deviceId, const Callback &done);
    void fetchPublicIp(const Callback &done);
    void fetchRenewal(const Callback &done);
    void submitRenewal(const QString &planId, bool useWallet, const QString &receiptLocation,
                       const QString &description, const Callback &done);

    QJsonObject cachedAppConfig() const;
    UpdateState updateState() const;
    QString updateUrl() const;
    bool isMaintenance() const;

    static QString normalizedLoginCode(const QString &code);
    static bool isLoginQrPayload(const QString &payload);
    static int compareVersions(const QString &left, const QString &right);

signals:
    void loggedIn();
    void loggedOut();

private:
    void sendLogin(const QString &path, QJsonObject body, const QString &replaceDeviceId, const Callback &done);
    QJsonObject deviceInfo() const;

    PanelApiClient *m_apiClient;
    SecureAppSettingsRepository *m_appSettingsRepository;
};

#endif // PANELACCOUNTCONTROLLER_H
