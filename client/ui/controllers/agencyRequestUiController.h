#ifndef AGENCYREQUESTUICONTROLLER_H
#define AGENCYREQUESTUICONTROLLER_H

#include <QObject>

#include "core/controllers/agencyRequestController.h"

class AgencyRequestUiController : public QObject
{
    Q_OBJECT
public:
    explicit AgencyRequestUiController(AgencyRequestController *agencyRequestController, QObject *parent = nullptr);

public slots:
    void submit(const QString &fullName, const QString &mobile, const QString &email, const QString &telegramUsername,
                const QString &description);

signals:
    void submitted();
    void submitFailed(const QString &message);

private:
    AgencyRequestController *m_agencyRequestController;
};

#endif // AGENCYREQUESTUICONTROLLER_H
