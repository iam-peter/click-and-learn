#pragma once

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

// Persistent user preferences, shared by the app and every activity.
class Prefs : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool sound READ sound WRITE setSound NOTIFY soundChanged)
    Q_PROPERTY(QString theme READ theme WRITE setTheme NOTIFY themeChanged)
    Q_PROPERTY(bool fullscreen READ fullscreen WRITE setFullscreen NOTIFY fullscreenChanged)

public:
    explicit Prefs(QObject *parent = nullptr);

    bool sound() const { return m_sound; }
    QString theme() const { return m_theme; }
    bool fullscreen() const { return m_fullscreen; }

    void setSound(bool on);
    void setTheme(const QString &name);
    void setFullscreen(bool on);

signals:
    void soundChanged();
    void themeChanged();
    void fullscreenChanged();

private:
    bool m_sound;
    QString m_theme;
    bool m_fullscreen;
};
