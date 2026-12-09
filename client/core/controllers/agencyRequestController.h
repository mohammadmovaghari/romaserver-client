#ifndef AGENCYREQUESTCONTROLLER_H
#define AGENCYREQUESTCONTROLLER_H

#include <QObject>
#include <QString>

class AgencyRequestController : public QObject
{
    Q_OBJECT
public:
    struct Request
    {
        QString fullName;
        QString mobile;
        QString email;
        QString telegramUsername;
        QString description;
    };

    explicit AgencyRequestController(QObject *parent = nullptr);

    void submit(Request request);

signals:
    void submitted();
    void submitFailed(const QString &message);

private:
    QString validate(Request &request) const;
};

#endif // AGENCYREQUESTCONTROLLER_H
