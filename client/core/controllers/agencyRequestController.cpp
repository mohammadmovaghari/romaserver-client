#include "agencyRequestController.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QUrl>

#include "amneziaApplication.h"
#include "logger.h"

namespace
{
    Logger logger("AgencyRequestController");

    constexpr int fullNameMinLength = 3;
    constexpr int fullNameMaxLength = 255;
    constexpr int telegramUsernameMaxLength = 64;
    constexpr int descriptionMaxLength = 2000;
    constexpr int transferTimeoutMs = 30000;
    constexpr int httpOk = 200;
    constexpr int httpBadRequest = 400;
    constexpr int httpTooManyRequests = 429;

    const QRegularExpression mobilePattern("^09\\d{9}$");
    const QRegularExpression emailPattern("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");

    QString toLatinDigits(QString text)
    {
        for (QChar &ch : text) {
            if (ch >= QChar(0x06F0) && ch <= QChar(0x06F9)) {
                ch = QChar('0' + (ch.unicode() - 0x06F0));
            } else if (ch >= QChar(0x0660) && ch <= QChar(0x0669)) {
                ch = QChar('0' + (ch.unicode() - 0x0660));
            }
        }
        return text;
    }
}

AgencyRequestController::AgencyRequestController(QObject *parent) : QObject(parent)
{
}

QString AgencyRequestController::validate(Request &request) const
{
    request.fullName = request.fullName.trimmed();
    request.mobile = toLatinDigits(request.mobile.trimmed());
    request.email = request.email.trimmed();
    request.telegramUsername = request.telegramUsername.trimmed();
    request.description = request.description.trimmed();

    if (request.fullName.length() < fullNameMinLength || request.fullName.length() > fullNameMaxLength) {
        return tr("Full name must be between %1 and %2 characters").arg(fullNameMinLength).arg(fullNameMaxLength);
    }
    if (!mobilePattern.match(request.mobile).hasMatch()) {
        return tr("Enter a valid mobile number, for example 09123456789");
    }
    if (!request.email.isEmpty() && !emailPattern.match(request.email).hasMatch()) {
        return tr("Enter a valid email address");
    }
    if (request.telegramUsername.length() > telegramUsernameMaxLength) {
        return tr("Telegram username must be at most %1 characters").arg(telegramUsernameMaxLength);
    }
    if (request.description.length() > descriptionMaxLength) {
        return tr("Description must be at most %1 characters").arg(descriptionMaxLength);
    }
    return {};
}

void AgencyRequestController::submit(Request request)
{
    const QString validationError = validate(request);
    if (!validationError.isEmpty()) {
        emit submitFailed(validationError);
        return;
    }

    QJsonObject body;
    body.insert("full_name", request.fullName);
    body.insert("mobile", request.mobile);
    if (!request.email.isEmpty()) {
        body.insert("email", request.email);
    }
    if (!request.telegramUsername.isEmpty()) {
        body.insert("telegram_username", request.telegramUsername);
    }
    if (!request.description.isEmpty()) {
        body.insert("description", request.description);
    }

    QNetworkRequest networkRequest(QUrl(QString(PANEL_BASE_URL_STR) + "/api/app/v1/agency-request"));
    networkRequest.setHeader(QNetworkRequest::ContentTypeHeader, "application/json");
    networkRequest.setTransferTimeout(transferTimeoutMs);

    QNetworkReply *reply = amnApp->networkManager()->post(networkRequest, QJsonDocument(body).toJson(QJsonDocument::Compact));

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();

        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (status == httpOk) {
            emit submitted();
            return;
        }

        logger.error() << "Agency request failed, HTTP status:" << status << "network error:" << static_cast<int>(reply->error());

        if (status == httpBadRequest) {
            emit submitFailed(tr("The request contains invalid data. Check the fields and try again"));
        } else if (status == httpTooManyRequests) {
            emit submitFailed(tr("Too many requests. Please try again in a minute"));
        } else {
            emit submitFailed(tr("Could not send the request. Check your connection and try again"));
        }
    });
}
