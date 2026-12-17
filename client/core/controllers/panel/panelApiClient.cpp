#include "panelApiClient.h"

#include <QHttpMultiPart>
#include <QJsonArray>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QUrl>
#include <utility>

#include "core/repositories/secureAppSettingsRepository.h"

#ifndef PANEL_API_ENDPOINTS
    #define PANEL_API_ENDPOINTS ""
#endif

namespace
{
    constexpr int requestTimeoutMsecs = 10000;
    constexpr int slowRequestTimeoutMsecs = 60000;

    int timeoutFor(const QString &path)
    {
        const bool isSlow = path == QLatin1String("/servers") || path == QLatin1String("/sessions/start")
                || path == QLatin1String("/renewal");
        return isSlow ? slowRequestTimeoutMsecs : requestTimeoutMsecs;
    }

    const QString sessionKey = QStringLiteral("session");
    const QString endpointsKey = QStringLiteral("endpoints");

    namespace key
    {
        constexpr QLatin1String accessToken("access_token");
        constexpr QLatin1String refreshToken("refresh_token");
        constexpr QLatin1String user("user");
        constexpr QLatin1String error("error");
        constexpr QLatin1String code("code");
        constexpr QLatin1String message("message");
    }

    QString normalizedEndpoint(QString endpoint)
    {
        endpoint = endpoint.trimmed();
        while (endpoint.endsWith(QLatin1Char('/'))) {
            endpoint.chop(1);
        }
        return endpoint;
    }

    QStringList normalizedEndpoints(const QStringList &endpoints)
    {
        QStringList result;
        for (const QString &endpoint : endpoints) {
            const QString normalized = normalizedEndpoint(endpoint);
            if (!normalized.isEmpty()) {
                result.append(normalized);
            }
        }
        return result;
    }

    PanelReply parseReply(QNetworkReply *reply)
    {
        PanelReply result;
        result.httpStatus = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (result.httpStatus == 0) {
            result.networkError = true;
            return result;
        }

        result.etag = reply->rawHeader("ETag");
        result.body = QJsonDocument::fromJson(reply->readAll()).object();
        if (!result.isSuccess() && !result.isNotModified()) {
            const QJsonObject error = result.body.value(key::error).toObject();
            result.errorCode = error.value(key::code).toString();
            result.errorMessage = error.value(key::message).toString();
        }
        return result;
    }
}

PanelApiClient::PanelApiClient(SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent), m_network(new QNetworkAccessManager(this)), m_appSettingsRepository(appSettingsRepository)
{
}

void PanelApiClient::get(const QString &path, Access access, const Callback &done, const QByteArray &ifNoneMatch)
{
    send({ "GET", path, {}, access, ifNoneMatch, done });
}

void PanelApiClient::getOnFreshConnection(const QString &path, Access access, const Callback &done)
{
    Request request { "GET", path, {}, access, {}, done };
    request.freshConnection = true;
    send(request);
}

void PanelApiClient::post(const QString &path, const QJsonObject &body, Access access, const Callback &done)
{
    send({ "POST", path, body, access, {}, done });
}

void PanelApiClient::postForm(const QString &path, const QMap<QString, QString> &fields, const PanelFilePart &file,
                              Access access, const Callback &done)
{
    Request request { "POST", path, {}, access, {}, done };
    request.isForm = true;
    request.formFields = fields;
    request.formFile = file;
    send(request);
}

void PanelApiClient::del(const QString &path, Access access, const Callback &done)
{
    send({ "DELETE", path, {}, access, {}, done });
}

bool PanelApiClient::hasSession() const
{
    return !refreshToken().isEmpty();
}

void PanelApiClient::storeSession(const QJsonObject &tokenReply)
{
    QJsonObject session;
    session[key::accessToken] = tokenReply.value(key::accessToken);
    session[key::refreshToken] = tokenReply.value(key::refreshToken);
    session[key::user] = tokenReply.value(key::user);
    m_appSettingsRepository->setPanelData(sessionKey, QJsonDocument(session).toJson(QJsonDocument::Compact));
}

void PanelApiClient::clearSession()
{
    m_appSettingsRepository->setPanelData(sessionKey, {});
}

QJsonObject PanelApiClient::sessionUser() const
{
    return QJsonDocument::fromJson(m_appSettingsRepository->panelData(sessionKey)).object().value(key::user).toObject();
}

void PanelApiClient::setEndpoints(const QStringList &endpoints)
{
    const QStringList normalized = normalizedEndpoints(endpoints);
    if (normalized.isEmpty() || normalized == this->endpoints()) {
        return;
    }
    m_appSettingsRepository->setPanelData(endpointsKey, QJsonDocument(QJsonArray::fromStringList(normalized)).toJson());
    m_endpointIndex = 0;
}

QStringList PanelApiClient::endpoints() const
{
    QStringList stored;
    const QJsonArray storedArray = QJsonDocument::fromJson(m_appSettingsRepository->panelData(endpointsKey)).array();
    for (const QJsonValue &value : storedArray) {
        stored.append(value.toString());
    }
    stored = normalizedEndpoints(stored);
    if (!stored.isEmpty()) {
        return stored;
    }
    return normalizedEndpoints(QString(PANEL_API_ENDPOINTS).split(QLatin1Char(','), Qt::SkipEmptyParts));
}

QString PanelApiClient::accessToken() const
{
    return QJsonDocument::fromJson(m_appSettingsRepository->panelData(sessionKey)).object().value(key::accessToken).toString();
}

QString PanelApiClient::refreshToken() const
{
    return QJsonDocument::fromJson(m_appSettingsRepository->panelData(sessionKey)).object().value(key::refreshToken).toString();
}

void PanelApiClient::send(Request request)
{
    const QStringList bases = endpoints();
    if (bases.isEmpty()) {
        PanelReply reply;
        reply.networkError = true;
        request.done(reply);
        return;
    }

    QNetworkRequest networkRequest(QUrl(bases.at(m_endpointIndex % bases.size()) + request.path));
    networkRequest.setTransferTimeout(timeoutFor(request.path));
    if (!request.isForm) {
        networkRequest.setHeader(QNetworkRequest::ContentTypeHeader, QByteArrayLiteral("application/json"));
    }
    networkRequest.setRawHeader("Accept", "application/json");
    networkRequest.setRawHeader("Accept-Language", m_appSettingsRepository->getAppLanguage().bcp47Name().toUtf8());
    if (request.access == Access::Authorized) {
        networkRequest.setRawHeader("Authorization", "Bearer " + accessToken().toUtf8());
    }
    if (!request.ifNoneMatch.isEmpty()) {
        networkRequest.setRawHeader("If-None-Match", request.ifNoneMatch);
    }
    if (request.freshConnection) {
        // A socket opened before the tunnel came up keeps using the physical network
        m_network->clearConnectionCache();
        networkRequest.setRawHeader("Connection", "close");
        networkRequest.setAttribute(QNetworkRequest::Http2AllowedAttribute, false);
        networkRequest.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
        networkRequest.setAttribute(QNetworkRequest::CacheSaveControlAttribute, false);
    }

    QNetworkReply *networkReply = nullptr;
    if (request.isForm) {
        auto *multiPart = new QHttpMultiPart(QHttpMultiPart::FormDataType);
        for (auto field = request.formFields.cbegin(); field != request.formFields.cend(); ++field) {
            QHttpPart part;
            part.setHeader(QNetworkRequest::ContentDispositionHeader,
                           QStringLiteral("form-data; name=\"%1\"").arg(field.key()));
            part.setBody(field.value().toUtf8());
            multiPart->append(part);
        }
        if (!request.formFile.data.isEmpty()) {
            QHttpPart part;
            part.setHeader(QNetworkRequest::ContentDispositionHeader,
                           QStringLiteral("form-data; name=\"%1\"; filename=\"%2\"")
                                   .arg(request.formFile.field, request.formFile.fileName));
            part.setHeader(QNetworkRequest::ContentTypeHeader, request.formFile.contentType);
            part.setBody(request.formFile.data);
            multiPart->append(part);
        }
        networkReply = m_network->post(networkRequest, multiPart);
        multiPart->setParent(networkReply);
    } else {
        const QByteArray payload =
                request.method == "POST" ? QJsonDocument(request.body).toJson(QJsonDocument::Compact) : QByteArray();
        networkReply = m_network->sendCustomRequest(networkRequest, request.method, payload);
    }
    connect(networkReply, &QNetworkReply::finished, this, [this, networkReply, request]() {
        networkReply->deleteLater();
        handleReply(request, parseReply(networkReply));
    });
}

void PanelApiClient::handleReply(Request request, const PanelReply &reply)
{
    if (reply.networkError) {
        const int endpointCount = endpoints().size();
        if (request.endpointAttempts + 1 < endpointCount) {
            ++request.endpointAttempts;
            m_endpointIndex = (m_endpointIndex + 1) % endpointCount;
            send(request);
            return;
        }
    } else if (reply.httpStatus == 401 && request.access == Access::Authorized && !request.refreshed) {
        refreshAndRetry(request);
        return;
    }
    request.done(reply);
}

void PanelApiClient::refreshAndRetry(Request request)
{
    request.refreshed = true;
    request.endpointAttempts = 0;
    m_waitingForRefresh.append(request);
    if (m_refreshing) {
        return;
    }

    const QString token = refreshToken();
    if (token.isEmpty()) {
        PanelReply unauthorized;
        unauthorized.httpStatus = 401;
        finishPendingAfterRefresh(false, unauthorized);
        emit sessionExpired();
        return;
    }

    m_refreshing = true;
    post(QStringLiteral("/auth/refresh"), QJsonObject { { key::refreshToken, token } }, Access::Public,
         [this](const PanelReply &reply) {
             m_refreshing = false;
             if (reply.isSuccess()) {
                 storeSession(reply.body);
                 finishPendingAfterRefresh(true, reply);
                 return;
             }
             const bool isSessionInvalid = reply.httpStatus == 401;
             if (isSessionInvalid) {
                 clearSession();
             }
             finishPendingAfterRefresh(false, reply);
             if (isSessionInvalid) {
                 emit sessionExpired();
             }
         });
}

void PanelApiClient::finishPendingAfterRefresh(bool refreshed, const PanelReply &failure)
{
    const QList<Request> pending = std::exchange(m_waitingForRefresh, {});
    for (const Request &request : pending) {
        if (refreshed) {
            send(request);
        } else {
            request.done(failure);
        }
    }
}
