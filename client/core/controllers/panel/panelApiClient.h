#ifndef PANELAPICLIENT_H
#define PANELAPICLIENT_H

#include <QByteArray>
#include <QJsonObject>
#include <QList>
#include <QMap>
#include <QObject>
#include <QStringList>
#include <functional>

class QNetworkAccessManager;
class SecureAppSettingsRepository;

struct PanelReply
{
    int httpStatus = 0;
    bool networkError = false;
    QString errorCode;
    QString errorMessage;
    QJsonObject body;
    QByteArray etag;

    bool isSuccess() const
    {
        return !networkError && httpStatus >= 200 && httpStatus < 300;
    }
    bool isNotModified() const
    {
        return httpStatus == 304;
    }
};

struct PanelFilePart
{
    QString field;
    QString fileName;
    QByteArray contentType;
    QByteArray data;
};

class PanelApiClient : public QObject
{
    Q_OBJECT

public:
    enum class Access {
        Public,
        Authorized
    };
    using Callback = std::function<void(const PanelReply &)>;

    explicit PanelApiClient(SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    void get(const QString &path, Access access, const Callback &done, const QByteArray &ifNoneMatch = {});
    void getOnFreshConnection(const QString &path, Access access, const Callback &done);
    void post(const QString &path, const QJsonObject &body, Access access, const Callback &done);
    void postForm(const QString &path, const QMap<QString, QString> &fields, const PanelFilePart &file, Access access,
                  const Callback &done);
    void del(const QString &path, Access access, const Callback &done);

    bool hasSession() const;
    void storeSession(const QJsonObject &tokenReply);
    void clearSession();
    QJsonObject sessionUser() const;

    void setEndpoints(const QStringList &endpoints);

signals:
    void sessionExpired();

private:
    struct Request
    {
        QByteArray method;
        QString path;
        QJsonObject body;
        Access access;
        QByteArray ifNoneMatch;
        Callback done;
        int endpointAttempts = 0;
        bool refreshed = false;
        bool freshConnection = false;
        bool isForm = false;
        QMap<QString, QString> formFields;
        PanelFilePart formFile;
    };

    void send(Request request);
    void handleReply(Request request, const PanelReply &reply);
    void refreshAndRetry(Request request);
    void finishPendingAfterRefresh(bool refreshed, const PanelReply &failure);

    QStringList endpoints() const;
    QString accessToken() const;
    QString refreshToken() const;

    QNetworkAccessManager *m_network;
    SecureAppSettingsRepository *m_appSettingsRepository;
    int m_endpointIndex = 0;
    bool m_refreshing = false;
    QList<Request> m_waitingForRefresh;
};

#endif // PANELAPICLIENT_H
