#include "agencyRequestUiController.h"

AgencyRequestUiController::AgencyRequestUiController(AgencyRequestController *agencyRequestController, QObject *parent)
    : QObject(parent), m_agencyRequestController(agencyRequestController)
{
    connect(m_agencyRequestController, &AgencyRequestController::submitted, this, &AgencyRequestUiController::submitted);
    connect(m_agencyRequestController, &AgencyRequestController::submitFailed, this, &AgencyRequestUiController::submitFailed);
}

void AgencyRequestUiController::submit(const QString &fullName, const QString &mobile, const QString &email,
                                       const QString &telegramUsername, const QString &description)
{
    m_agencyRequestController->submit({ fullName, mobile, email, telegramUsername, description });
}
