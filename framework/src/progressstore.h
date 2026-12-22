#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

// Remembers the highest level finished per activity.
// Bind to `revision` to re-evaluate when anything changes:
//   text: Progress.revision, Progress.bestLevel("bubbles")
class ProgressStore : public QObject
{
    Q_OBJECT
    QML_NAMED_ELEMENT(Progress)
    QML_SINGLETON
    Q_PROPERTY(int revision READ revision NOTIFY changed)

public:
    explicit ProgressStore(QObject *parent = nullptr);

    int revision() const { return m_revision; }

    Q_INVOKABLE int bestLevel(const QString &activityId) const;
    Q_INVOKABLE void completeLevel(const QString &activityId, int level);
    Q_INVOKABLE void resetAll();

signals:
    void changed();

private:
    int m_revision = 0;
};
