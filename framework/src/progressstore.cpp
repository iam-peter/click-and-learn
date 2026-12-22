#include "progressstore.h"

#include <QSettings>

static QString keyFor(const QString &id)
{
    return QStringLiteral("progress/%1/best").arg(id);
}

ProgressStore::ProgressStore(QObject *parent)
    : QObject(parent)
{
}

int ProgressStore::bestLevel(const QString &activityId) const
{
    return QSettings().value(keyFor(activityId), 0).toInt();
}

void ProgressStore::completeLevel(const QString &activityId, int level)
{
    if (level <= bestLevel(activityId))
        return;
    QSettings().setValue(keyFor(activityId), level);
    ++m_revision;
    emit changed();
}

void ProgressStore::resetAll()
{
    QSettings().remove(QStringLiteral("progress"));
    ++m_revision;
    emit changed();
}
